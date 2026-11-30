"""The Duke's man-at-arms (docs/image_examples/Dukes Men/menatarms.jpg), as three worn pieces:

  kettle_coif       head   a kettle hat down to the brow over a mail coif: one hood from the crown
                           down the neck into the tabard's neckline, the face an opening cut in it
  mail_tabard_duke  body   a mail shirt in one piece with its sleeves to the elbow, the Duke's parted tabard
                           with his lion laid over it (cloth on the mail: chest, back, shoulder
                           straps, a folded skirt to the knee), a buckled belt with its pouch, a sword belt and scabbard,
                           leather gauntlets
  hose_boots        legs   loose striped trousers gathered into leather boots

Each garment has a shape of its own: rings drawn round the trunk, an arm or a leg with that
garment's ease (lib/cloth.py), not the skin's shape. Only what fits like a skin is a shell of it
(the gauntlets, the boots, the seat of the trousers).

Run: blender --background --python forge/kit_man_at_arms.py -- <folder for the .glb files>
Stop the game first: it holds the .glb files open.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import bpy
import numpy as np
from mathutils import Matrix, Vector

import body as body_forge
from lib import cloth, textures

TRUNK = (0.0, cloth.BODY_Y)
RED = (0.36, 0.065, 0.055)
GOLD = (0.6, 0.4, 0.1)
BLACK = (0.03, 0.03, 0.03)
TABARD_TOP = 1.5   # its neck: the coif runs down inside it
SHOULDER = 1.445   # where its yoke meets the points of the shoulders
HANG = 0.04   # the share of a skirt's weight that hangs from the hips; the rest follows the legs under it
AHEAD, HIS_RIGHT, BEHIND, HIS_LEFT = 36, 24, 12, 0   # directions round the trunk, of 48 (cloth.envelope)


def legs_piece(man, game):
    stripe, stripe_n, stripe_m = textures.striped_photo("trousers", "caban", (0.42, 0.29, 0.16), (0.19, 0.13, 0.09), stripes=2, metres=0.16)
    hide, hide_n, hide_m = textures.leather_photo("boot_leather", (0.2, 0.13, 0.08))
    wool = cloth.material("trousers_open", stripe, stripe_n, roughness=0.95)
    seat = cloth.shell(man, game, "trouser_seat", lambda region, c: region == "hips", 0.016, smooth=2)
    cloth.wrap_uv(seat, stripe_m)
    cloth.dress(seat, wool)
    parts = [seat]
    for sign in (1.0, -1.0):
        leg = cloth.points_of(man, game, ("thighs", "calves"))
        leg = leg[leg[:, 0] * sign > 0.0]
        rings = [cloth.ring_at(leg, z, (sign * cloth.LEG_X, cloth.BODY_Y), _trouser_ease(z), count=24) for z in _steps(0.88, 0.3, 0.04)]
        tube = cloth.loft("trouser_leg", rings, closed=True, straight=True)
        cloth.weights_from_body(tube, man)
        cloth.scale_uv(tube, stripe_m)
        cloth.dress(tube, wool)
        parts.append(tube)
    boots = cloth.shell(man, game, "boots", lambda region, c: region == "feet" or (region == "calves" and c.z < 0.34),
                        lambda p: 0.014 + 0.012 * min(1.0, max(0.0, (p.z - 0.2) / 0.14)), smooth=2)   # the top stands off the leg
    cloth.shoe(boots, 0.1)
    cloth.wrap_uv(boots, hide_m)
    cloth.dress(boots, cloth.material("boots_open", hide, hide_n, roughness=0.7))
    return cloth.joined(parts + [boots], "hose_boots")


def _trouser_ease(z):
    """How far a trouser leg stands off the leg at a height: close on the thigh, where the mail and the
    tabard hang over it, full at the knee and below, gathered into the boot."""
    return float(np.interp(z, [0.3, 0.36, 0.45, 0.56, 0.66, 0.88], [0.012, 0.032, 0.04, 0.034, 0.016, 0.014]))


def body_piece(man, game):
    rings, rings_n, rings_m = textures.mail_photo()
    hide, hide_n, hide_m = textures.leather_photo("glove_leather", (0.27, 0.17, 0.1))
    strap, strap_n, strap_m = textures.leather_photo("belt_leather", (0.15, 0.09, 0.055))
    plate, plate_n, _ = textures.steel("buckle_steel")
    arms, arms_n = textures.arms_charged("duke_arms", "rough_linen", RED, GOLD, BLACK, textures.lion(), (0.34, 0.6, 0.66, 0.93))
    mail = cloth.material("mail_open", rings, rings_n, metallic=0.55, roughness=0.55)
    leather = cloth.material("belt", strap, strap_n, roughness=0.6)
    trunk = cloth.points_of(man, game, ("neck", "torso", "hips", "thighs", "calves"))
    trunk = trunk[np.abs(trunk[:, 0]) < 0.24]

    # the mail shirt: one garment. Over the chest, the shoulders and the arms to the elbow it is one
    # unbroken surface, loose on the arm and widening to the sleeve's mouth; from the waist it hangs
    # as a skirt to mid-thigh (the join is under the belt)
    def mail_stand_off(p):
        along = abs(p.x)
        return 0.012 if along < 0.2 else 0.014 + 0.022 * min(1.0, (along - 0.2) / 0.26)

    shirt = cloth.shell(man, game, "mail_shirt", lambda region, c: region in ("torso", "upper_arms"), mail_stand_off, smooth=3)
    cloth.wrap_uv(shirt, rings_m)
    cloth.dress(shirt, mail)
    skirt_rows = [cloth.ring_at(trunk, z, TRUNK, _mail_ease(z)) for z in _steps(1.1, 0.62, 0.035)]
    mail_skirt = cloth.loft("mail_skirt", skirt_rows, closed=True)
    cloth.weights_from_body(mail_skirt, man, hang=HANG, hang_below=0.93, mid_blend=0.035)
    cloth.scale_uv(mail_skirt, rings_m)
    cloth.dress(mail_skirt, mail)
    parts = [shirt, mail_skirt]

    # the tabard: cloth laid on the mail. Above the belt it is the mail's own shape a little
    # further out, so it lies on it everywhere and moves with it: over the chest and back, over the
    # shoulders as two straps, open from the armpit up so the mail sleeve comes through. Below the
    # belt it hangs free as a skirt in folds to the knee. It has the thickness of cloth.
    linen = cloth.material("tabard_open", arms, arms_n, roughness=0.95)
    upper = cloth.shell(man, game, "tabard_upper",
                        lambda region, c: (region == "torso" and not (abs(c.x) > 0.165 and c.z > 1.33)) or (region == "neck" and c.z < TABARD_TOP),
                        0.021, smooth=4)
    cloth.flat_uv(upper)
    skirt = [cloth.ring_at(trunk, z, TRUNK, lambda a, z=z: _tabard_stand_off(z) + _fold(a, z), count=96) for z in _steps(1.075, 0.5, 0.025)]
    lower = cloth.loft("tabard_skirt", skirt, closed=True)
    cloth.weights_from_body(lower, man, hang=HANG, hang_below=0.93, mid_blend=0.035)
    for part in (upper, lower):
        cloth.thicken(part, 0.005)
        cloth.panel_uv(part, 0.34, -0.34, 0.5, TABARD_TOP)
        cloth.dress(part, linen)
        parts.append(part)

    parts += _belts(man, trunk, leather, cloth.material("buckle", plate, plate_n, metallic=0.9, roughness=0.4))

    gloves = cloth.shell(man, game, "gauntlets", lambda region, c: region in ("hands", "forearms"),
                         lambda p: 0.004 + 0.014 * min(1.0, max(0.0, (0.66 - abs(p.x)) / 0.16)))   # the cuff flares up the forearm
    cloth.wrap_uv(gloves, hide_m)
    cloth.dress(gloves, cloth.material("gauntlets_open", hide, hide_n, roughness=0.65))
    return cloth.joined(parts + [gloves], "mail_tabard_duke")


def _belts(man, trunk, leather, steel):
    """The waist belt with its buckle, hanging end and pouch; the sword belt slung low to the left
    hip, and the scabbard on it."""
    belt = cloth.loft("belt", [cloth.ring_at(trunk, z, TRUNK, extra) for z, extra in ((1.088, 0.03), (1.082, 0.037), (1.022, 0.037), (1.016, 0.03))], closed=True)
    waist = cloth.ring_at(trunk, 1.05, TRUNK, 0.04)
    buckle = cloth.block("buckle", waist[AHEAD] + Vector((0, -0.004, 0)), (0.06, 0.012, 0.08))
    end = cloth.block("belt_end", waist[AHEAD - 1] + Vector((0.0, -0.01, -0.12)), (0.032, 0.007, 0.19))
    at = AHEAD - 6   # his right, toward the front
    angle = 2 * math.pi * (at + 0.5) / 48
    pouch = cloth.block("pouch", cloth.ring_at(trunk, 0.965, TRUNK, 0.07)[at], (0.11, 0.055, 0.13),
                        turn=Matrix.Rotation(angle - 1.5 * math.pi, 3, "Z"), bevel=0.3)
    flap = cloth.block("pouch_flap", cloth.ring_at(trunk, 1.0, TRUNK, 0.1)[at], (0.115, 0.012, 0.07),
                       turn=Matrix.Rotation(angle - 1.5 * math.pi, 3, "Z"))
    slung = cloth.loft("sword_belt", [_slung_ring(trunk, 0.05, drop) for drop in (0.022, 0.016, -0.016, -0.022)], closed=True)
    for made in (belt, end, pouch, flap, slung):
        cloth.weights_from_body(made, man)
        cloth.dress(made, leather)
    cloth.weights_from_body(buckle, man)
    cloth.dress(buckle, steel)
    hip = cloth.ring_at(trunk, 0.95, TRUNK, 0.075)[HIS_LEFT - 2]   # his left hip, a little forward
    scabbard = cloth.block("scabbard", hip + Vector((0.02, 0.2, -0.36)), (0.05, 0.02, 0.76), turn=Matrix.Rotation(math.radians(32), 3, "X"))
    cloth.rigid(scabbard, "pelvis")
    cloth.dress(scabbard, leather)
    return [belt, buckle, end, pouch, flap, slung, scabbard]


def _slung_ring(trunk, extra, drop):
    """A ring round the hips that sits higher on his right hip than his left, where the sword hangs."""
    reach = cloth.envelope(trunk, 1.0, TRUNK)
    out = []
    for i in range(48):
        a = 2 * math.pi * (i + 0.5) / 48
        r = reach[i] + extra
        out.append(Vector((TRUNK[0] + r * math.cos(a), TRUNK[1] + r * math.sin(a), 1.0 - 0.05 * math.cos(a) + drop)))
    return out


def _mail_ease(z):
    """How far the mail shirt stands off the body at a height: close on the chest, flaring over the thighs."""
    if z > 1.0:
        return 0.013
    return 0.016 + 0.045 * (1.0 - z)


def _fold(a, z):
    """The folds a belt gathers cloth into: none under the belt, deepening down the skirt, slighter
    ones where the cloth blouses over it. a: the direction round the body; returns metres outward."""
    wave = (0.6 * math.sin(7 * a + 0.4) + 0.4 * math.sin(12 * a + 1.3) + 1.0) / 2.0
    if z < 1.0:
        return 0.034 * min(1.0, (1.0 - z) / 0.3) * wave
    if z > 1.1:
        return 0.007 * min(1.0, (z - 1.1) / 0.12) * min(1.0, (SHOULDER - z) / 0.1) * wave
    return 0.0


def _tabard_stand_off(z):
    """How far the tabard hangs outside the body at a height: drawn in at the belt, flaring to the hem."""
    if z > 1.05:
        return 0.026
    return 0.026 + 0.065 * (1.05 - z) / 0.55


def head_piece(man, game):
    rings, rings_n, rings_m = textures.mail_photo("coif_mail")
    plate, plate_n, plate_m = textures.steel()
    skull = cloth.points_of(man, game, ("head",))
    top = float(skull[:, 2].max())
    middle = Vector((0.0, float((skull[:, 1].min() + skull[:, 1].max()) / 2.0), top))
    head_axis = (0.0, middle.y)
    chin = top - 0.215   # the point of it
    mail = cloth.material("coif_mail_open", rings, rings_n, metallic=0.55, roughness=0.55)

    # one hood, crown to collar: over the skull under the hat, down round the head, closed beneath
    # the chin (which is bare), down the neck and into the tabard's neckline (under it, never over). The face is
    # an opening cut in it.
    neck = cloth.points_of(man, game, ("neck", "torso"))
    neck = neck[abs(neck[:, 0]) < 0.1]
    brow = cloth.ring_at(skull, top - 0.03, head_axis, 0.017)

    def drawn_in(ring, share, z):
        return [Vector((head_axis[0] + (p.x - head_axis[0]) * share, head_axis[1] + (p.y - head_axis[1]) * share, z)) for p in ring]

    rows = [drawn_in(brow, 0.12, top + 0.017), drawn_in(brow, 0.5, top + 0.013), drawn_in(brow, 0.85, top + 0.003)]
    rows += [cloth.ring_at(skull, z, head_axis, 0.017) for z in _steps(top - 0.03, chin, 0.02)]
    # it goes on down past the point of the chin before it turns in to the throat: the opening for
    # the face comes down to here, so the chin is bare and the mail passes under it
    rows.append([Vector((p.x, p.y, p.z - 0.022)) for p in rows[-1]])
    throat = cloth.ring_at(neck, 1.49, TRUNK, 0.014)
    rows.append([a.lerp(b, 0.5) for a, b in zip(rows[-1], throat)])
    rows += [throat, cloth.ring_at(neck, 1.475, TRUNK, 0.008)]   # it ends close on the neck, inside the tabard's neckline
    hood = cloth.loft("coif", rows, closed=True, straight=True)

    def in_the_face(c):
        ahead = math.atan2(-(c.y - head_axis[1]), c.x - head_axis[0])   # a quarter turn is straight ahead
        return chin - 0.012 < c.z < top - 0.078 and abs(ahead - math.pi / 2) < 0.8   # the chin is bare: the mail passes under it

    cloth.cut(hood, in_the_face)
    cloth.weights_from_body(hood, man)
    # down to the jaw it turns with the head and nothing else, or the chin comes through it when he
    # looks round; below the jaw that hands over to the neck by the collar
    cloth.follow(hood, "Head", lambda p: (p.z - 1.468) / (chin - 0.026 - 1.468))
    cloth.scale_uv(hood, rings_m)
    cloth.dress(hood, mail)

    brim = top - 0.07   # down to the brow, as the reference wears it, the eyes clear under it
    hat = cloth.lathe("kettle_hat", [(0.19, brim - 0.01), (0.125, brim + 0.006), (0.11, brim + 0.03), (0.104, brim + 0.075),
                                     (0.086, brim + 0.115), (0.05, brim + 0.138), (0.0, brim + 0.144)], middle, deep=1.2)
    cloth.rigid(hat, "Head")
    cloth.scale_uv(hat, plate_m)
    cloth.dress(hat, cloth.material("kettle_steel_open", plate, plate_n, metallic=0.9, roughness=0.42))
    return cloth.joined([hood, hat], "kettle_coif")


def _steps(top, bottom, step):
    out = []
    z = top
    while z > bottom:
        out.append(z)
        z -= step
    out.append(bottom)
    return out


def main(out_dir):
    game, man, _face, _hair = body_forge.fitted_man()
    pieces = [legs_piece(man, game), body_piece(man, game), head_piece(man, game)]
    mud = (0.16, 0.12, 0.08)
    for piece, dirt in zip(pieces, ((mud, 0.62, 0.05, 0.8), (mud, 0.98, 0.52, 0.85), None)):   # the road is on his boots and his hem
        cloth.shade(piece, pieces + [man], mud=dirt)
    armature = game.build_armature(bpy)
    for piece in pieces:
        body_forge.skin_to_game(piece, armature)
        print("FORGE %s: %d vertices, %d faces" % (piece.name, len(piece.data.vertices), len(piece.data.polygons)))
        body_forge.export([piece], armature, os.path.join(out_dir, piece.name + ".glb"))


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1])
