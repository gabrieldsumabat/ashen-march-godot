"""Forges everything people wear: one .glb a piece into assets/people, a piece a slot (head, body,
legs). The game's list of them, and which item shows as which, is systems/items/worn_db.gd.

A garment has a shape of its own. What crosses a joint that opens (shoulder, armpit, knee) is a
shell of the skin there, so no pose opens a hole; what hangs (a skirt, a hood) is a loft through
rings drawn round the body with the garment's ease; what is hard (a helm) is a lathe on one bone.
A garment is one surface with openings cut in it, not parts laid side by side (lib/cloth.py).

Run: blender --background --python forge/wardrobe.py -- <folder> [piece,piece ...]
With no pieces named, all of them. Stop the game first: it holds the .glb files open.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

import body as body_forge
from lib import cloth, textures

TRUNK = (0.0, cloth.BODY_Y)
TABARD_TOP = 1.5   # a coat's neckline: a coif runs down inside it
MANTLE_OFF = 0.036   # how far a hood's mantle stands off the skin: outside the thickest harness
MANTLE_REACH = 0.24  # how far its hem is from the neck's axis, measured along the cloth
MANTLE_SHORT = 0.05  # how much nearer its hem is over each shoulder
THROAT = 1.52        # where a hood widens into its mantle
CHEST_BONE = "spine_03"
STIFF_HANG = 0.15   # the share for a skirt of plates
HANG = 0.04        # the share of a skirt's weight that hangs from the hips; the rest follows the legs
## A hauberk is slit front and back from the fork down, as one was for riding. One piece, each half
## of its skirt dragged by its own leg and the two meeting across a hand's width at the middle, its
## hem stood in a jagged step between the legs in every stance (the user, 2026-12-07); a wider
## meeting let the forward thigh through it.
SLIT_BELOW = 0.77
AHEAD, HIS_RIGHT, BEHIND, HIS_LEFT = 36, 24, 12, 0   # directions round the trunk, of 48 (cloth.envelope)
MUD = (0.16, 0.12, 0.08)

# The colours things are dyed.
UNDYED = (0.36, 0.3, 0.22)
HOST_RED = (0.36, 0.065, 0.055)
HOST_GOLD = (0.6, 0.4, 0.1)
ORDER_WHITE = (0.66, 0.64, 0.58)
ORDER_RED = (0.45, 0.06, 0.05)
MAMLUK_YELLOW = (0.62, 0.46, 0.13)
BLACK = (0.03, 0.03, 0.03)
PALE = (0.74, 0.72, 0.66)   # cloth the game dyes: a sash, a gang's hood (WornDb "dyed")


class Smith:
    """Makes the parts garments are joined from, on one man."""

    def __init__(self, man, game):
        self.man = man
        self.game = game
        trunk = cloth.points_of(man, game, ("neck", "torso", "hips", "thighs", "calves"))
        self.trunk = trunk[np.abs(trunk[:, 0]) < 0.24]
        self.out = cloth.Outline(self.trunk, TRUNK)   # the barrel coats, skirts and belts hang in
        self.skull = cloth.points_of(man, game, ("head",))
        self.top = float(self.skull[:, 2].max())
        self.head_y = float((self.skull[:, 1].min() + self.skull[:, 1].max()) / 2.0)
        self.crown = Vector((0.0, self.head_y, self.top))
        self.chin = self.top - 0.215
        neck = cloth.points_of(man, game, ("neck", "torso"))
        self.neck = neck[np.abs(neck[:, 0]) < 0.1]
        self.jaw = cloth.points_of(man, game, ("head", "neck"))
        shoulders = cloth.points_of(man, game, ("neck", "torso", "upper_arms"))
        self.shoulders = shoulders[(shoulders[:, 2] > 1.15) & (shoulders[:, 2] < THROAT + 0.03) & (np.abs(shoulders[:, 0]) < 0.4)]
        self.neckline = cloth.envelope(self.neck, TABARD_TOP, TRUNK, band=0.012)
        shoulder = cloth.points_of(man, game, ("torso", "upper_arms"))
        self.shoulder = shoulder[(shoulder[:, 2] > 1.37) & (np.abs(shoulder[:, 0]) > 0.1)]
        self.arm = cloth.points_of(man, game, ("upper_arms", "forearms"))
        self._made = {}

    # -------------------------------------------------------------- materials

    def stuff(self, key):
        """A material and the size of its tile, by name: made once."""
        if key not in self._made:
            self._made[key] = self._make(key)
        return self._made[key]

    def _make(self, key):
        def cloth_of(maker, *args, metallic=0.0, roughness=0.9, **more):
            colour, normal, metres = maker(key, *args, **more)
            return cloth.material(key + "_open", colour, normal, metallic=metallic, roughness=roughness), metres

        if key == "mail":
            colour, normal, metres = textures.mail_photo(key)
            return cloth.material("mail_open", colour, normal, metallic=0.55, roughness=0.55), metres
        if key in ("steel", "black_steel", "brass"):
            rgb = {"steel": (0.6, 0.61, 0.63), "black_steel": (0.1, 0.1, 0.11), "brass": (0.62, 0.47, 0.2)}[key]
            colour, normal, metres = textures.steel(key, rgb=rgb)
            return cloth.material(key + "_open", colour, normal, metallic=0.85, roughness=0.4), metres
        if key == "dark":   # what is seen through a slit or a hole
            colour, normal, metres = textures.steel(key, rgb=(0.012, 0.012, 0.012))
            return cloth.material(key + "_open", colour, None, metallic=0.0, roughness=1.0), metres
        if key == "leather_bloodied":
            return cloth_of(textures.bloodied_leather, (0.23, 0.14, 0.08), roughness=0.6)
        if key.startswith("leather_"):
            rgb = {"leather_belt": (0.15, 0.09, 0.055), "leather_boot": (0.2, 0.13, 0.08), "leather_glove": (0.27, 0.17, 0.1),
                   "leather_jack": (0.23, 0.14, 0.08)}[key]
            return cloth_of(textures.leather_photo, rgb, roughness=0.65)
        if key.startswith("linen_"):
            rgb = {"linen_undyed": UNDYED, "linen_host": HOST_RED, "linen_order": ORDER_WHITE, "linen_mamluk": MAMLUK_YELLOW,
                   "linen_turban": (0.72, 0.69, 0.6), "linen_shirt": (0.5, 0.46, 0.38), "linen_pale": PALE, "linen_wimple": (0.7, 0.66, 0.56), "linen_maud": (0.36, 0.12, 0.09),
                   "linen_ysolde": (0.07, 0.27, 0.27), "linen_scarf": (0.5, 0.08, 0.07), "linen_saffron": (0.72, 0.5, 0.1),
                   "linen_rope": (0.4, 0.32, 0.2)}[key]
            return cloth_of(textures.cloth_photo, "rough_linen", rgb, 0.25, roughness=0.95)
        if key == "wool_habit":
            return cloth_of(textures.cloth_photo, "caban", (0.12, 0.1, 0.08), 0.3, roughness=0.95)
        if key == "iron_crude":
            colour, normal, metres = textures.iron_crude(key)
            return cloth.material(key + "_open", colour, normal, metallic=0.6, roughness=0.6), metres
        if key == "feather":
            colour, normal = textures.feather(key)
            return cloth.material("feather_cut", colour, normal, roughness=0.85), None
        if key == "reeds":
            colour, normal = textures.reeds(key)
            return cloth.material("reeds_cut", colour, normal, roughness=0.9), 0.3
        if key == "straw":
            return cloth_of(textures.cloth_photo, "rough_linen", (0.66, 0.53, 0.25), 0.07, roughness=0.9)
        if key == "wool_black":
            return cloth_of(textures.cloth_photo, "caban", (0.035, 0.035, 0.04), 0.3, roughness=0.95)
        if key == "wood":
            return cloth_of(textures.leather_photo, (0.3, 0.2, 0.1), roughness=0.8)
        if key == "wool_brown":
            return cloth_of(textures.cloth_photo, "caban", (0.3, 0.24, 0.17), 0.3, roughness=0.95)
        if key == "wool_stripe":
            return cloth_of(textures.striped_photo, "caban", (0.42, 0.29, 0.16), (0.19, 0.13, 0.09), stripes=2, metres=0.16, roughness=0.95)
        if key.startswith("quilt_"):
            rgb = {"quilt_linen": (0.6, 0.54, 0.42), "quilt_dark": (0.34, 0.3, 0.24), "quilt_saffron": (0.6, 0.43, 0.13)}[key]
            return cloth_of(textures.quilted, rgb, roughness=0.95)
        if key == "lamellar":
            return cloth_of(textures.lamellar, metallic=0.5, roughness=0.5)
        if key == "brigandine":
            return cloth_of(textures.riveted, (0.3, 0.09, 0.07), roughness=0.8)
        raise KeyError(key)

    def arms(self, key, left, right, charge_rgb, mask, box, fade=0.0):
        """A coat's linen with its arms painted on: a picture, not a tile. fade: how far years of
        weather have washed it out."""
        if key not in self._made:
            colour, normal = textures.arms_charged(key, "rough_linen", left, right, charge_rgb, mask, box)
            if fade > 0.0:
                colour = textures.faded(colour, key + "_faded", fade)
            self._made[key] = (cloth.material(key + "_open", colour, normal, roughness=0.95), None)
        return self._made[key][0]

    # -------------------------------------------------------------- parts

    def shell(self, name, keep, offset, stuff, smooth=2, drape=None):
        """drape: metres off the trunk's taut outline that it hangs over the chest and back (a coat
        does not cling to the chest under it)."""
        material, metres = self.stuff(stuff)
        part = cloth.shell(self.man, self.game, name, keep, lambda p: _thin_in_the_armpit(p, offset(p) if callable(offset) else offset), smooth=smooth)
        if drape is not None:
            cloth.hang(part, self.out, drape)
        clear = offset(Vector((0.0, TRUNK[1], TABARD_TOP))) if callable(offset) else offset
        cloth.level_edge(part, lambda p: abs(p.x) < 0.15 and p.z > 1.47, TRUNK, TABARD_TOP + 0.002, least=self.neckline + clear)   # a neck, if it has one
        cloth.wrap_uv(part, metres)
        cloth.dress(part, material)
        return part

    def loft(self, name, rows, stuff, closed=True, hangs=False, straight=False, side="all", stiff=False, slit_below=0.0):
        """hangs: a skirt, hung from the hips. stiff: one of plates, which does not fold sharply down
        the middle when one leg goes forward: the legs' pull is handed over across its whole front.
        slit_below: slit down the middle front and back below this height, each half following its
        own leg (rows: already through cloth.slit_rings)."""
        material, metres = self.stuff(stuff)
        part = cloth.loft(name, rows, closed=closed, straight=straight)
        if hangs and slit_below > 0.0:
            cloth.slit(part)
            cloth.weights_from_body(part, self.man, hang=HANG, hang_below=0.93, mid_blend=0.035, split_below=slit_below)
        elif hangs and stiff:
            cloth.weights_from_body(part, self.man, hang=STIFF_HANG, hang_below=0.93, mid_blend=0.1)
        elif hangs:
            cloth.weights_from_body(part, self.man, hang=HANG, hang_below=0.93, mid_blend=0.035)
        else:
            cloth.weights_from_body(part, self.man, side=side)
        cloth.scale_uv(part, metres)
        cloth.dress(part, material)
        return part

    def skirt(self, name, top, bottom, ease, stuff, folds=0.0, count=48, stiff=False, slit_below=0.0):
        """A skirt hung from the trunk's outline. ease: metres off it at a height; folds: how deep.
        slit_below: slit front and back below this height, as a hauberk is for riding."""
        rows = [self.out.ring(z, lambda a, z=z: ease(z) + folds * _fold(a, z), count=count)
                for z in _steps(top, bottom, 0.03)]
        if slit_below > 0.0:
            cloth.slit_rings(rows, slit_below, count)
        made = self.loft(name, rows, stuff, hangs=True, stiff=stiff, slit_below=slit_below)
        cloth.thicken(made, 0.004)   # a hem is an edge with cloth behind it
        cloth.dress(made, self.stuff(stuff)[0])
        return made

    def lathe(self, name, profile, stuff, deep=1.2):
        material, metres = self.stuff(stuff)
        part = cloth.lathe(name, profile, self.crown, deep=deep)
        cloth.rigid(part, "Head")
        cloth.scale_uv(part, metres)
        cloth.dress(part, material)
        return part

    def block(self, name, centre, size, stuff, bone=None, turn=None, bevel=0.2):
        part = cloth.block(name, centre, size, turn=turn, bevel=bevel)
        if bone:
            cloth.rigid(part, bone)
        else:
            cloth.weights_from_body(part, self.man)
        cloth.dress(part, self.stuff(stuff)[0])
        return part

    # -------------------------------------------------------------- the head

    def hood(self, stuff, ease=0.017, helmed=False, oval=False):
        """A hood from the crown down round the head, beneath the chin (bare, as the whole face is:
        an opening cut in it), widening down the neck into its mantle: the same surface carried on
        all round over the shoulders, the chest and the back, on top of whatever is worn there. To
        the jaw it turns with the head alone; the mantle lies on the shoulders."""
        axis = (0.0, self.head_y)
        top, chin = self.top, self.chin
        brow = cloth.ring_at(self.skull, top - 0.03, axis, ease)

        def drawn_in(share, z):
            return [Vector((axis[0] + (p.x - axis[0]) * share, axis[1] + (p.y - axis[1]) * share, z)) for p in brow]

        rows = [drawn_in(0.12, top + ease), drawn_in(0.5, top + ease - 0.004), drawn_in(0.85, top + ease - 0.014)]
        rows += [cloth.ring_at(self.skull if z > chin + 0.07 else self.jaw, z, axis, ease) for z in _steps(top - 0.03, chin, 0.02)]
        under = [Vector((p.x, p.y, _under_chin(chin, _ahead(i)))) for i, p in enumerate(cloth.ring_at(self.jaw, chin - 0.012, axis, ease))]
        throat = self.throat()
        rows += [under, throat]
        if helmed:   # under a helm that covers the whole head only its neck is seen, and the rest would show through the steel
            rows = rows[-5:]
        material, metres = self.stuff(stuff)
        hood = cloth.loft("hood", rows, closed=True, straight=True)

        def in_the_face(c):
            ahead = math.atan2(-(c.y - axis[1]), c.x - axis[0])   # a quarter turn is straight ahead
            if oval:   # a wimple frames the face in a curve, where a coif is cut square
                middle = (chin - 0.012 + top - 0.07) / 2.0
                return ((c.z - middle) / (top - 0.07 - middle)) ** 2 + ((ahead - math.pi / 2) / 0.86) ** 2 < 1.0
            return chin - 0.012 < c.z < top - 0.078 and abs(ahead - math.pi / 2) < 0.8

        if not helmed:
            cloth.cut(hood, in_the_face)
        cloth.weights_from_body(hood, self.man)
        def facing(p):
            return max(0.0, -(p.y - TRUNK[1]) / max(1e-6, math.hypot(p.x - TRUNK[0], p.y - TRUNK[1])))

        def with_the_head(p):
            low = _throat(facing(p))
            return (p.z - low) / (_under_chin(chin, facing(p)) - low)

        cloth.follow(hood, CHEST_BONE, lambda p: _on_the_chest(p) if with_the_head(p) < 0.05 else 0.0)   # its last ring, as the mantle's first
        cloth.follow(hood, "Head", with_the_head)
        mantle = cloth.loft("mantle", [throat] + self._mantle_rows(throat), closed=True, straight=True)
        cloth.weights_from_body(mantle, self.man)
        cloth.follow(mantle, CHEST_BONE, _on_the_chest)
        for part in (hood, mantle):
            cloth.scale_uv(part, metres)
            cloth.thicken(part, 0.004)
            cloth.dress(part, material)
        return [hood, mantle]

    def throat(self):
        """The ring round the base of the neck where a hood widens into its mantle, and a cape
        begins: lower in front, where it passes beneath the chin."""
        reach = cloth.envelope(self.neck, THROAT, TRUNK, band=0.012)
        ring = []
        for i in range(48):
            a = 2 * math.pi * (i + 0.5) / 48
            ring.append(Vector((TRUNK[0] + (reach[i] + MANTLE_OFF) * math.cos(a), TRUNK[1] + (reach[i] + MANTLE_OFF) * math.sin(a), _throat(_ahead(i)))))
        return ring

    def _mantle_rows(self, throat, reach=MANTLE_REACH, count=6):
        """The rings of a mantle below a hood's throat ring. In each direction round the neck it is
        drawn taut from the throat over whatever of the shoulders, chest or back stands highest,
        MANTLE_OFF clear of the skin, then hangs straight down. Its hem is where that line has run
        reach from the neck's own axis, less over the shoulders: it ends on the shoulder and not out
        over the arm, where it would be left standing when the arm comes down."""
        cx, cy = TRUNK
        body = self.shoulders
        away = np.zeros((count, len(throat)))
        high = np.zeros((count, len(throat)))
        angles = []
        for i, p in enumerate(throat):
            a = math.atan2(p.y - cy, p.x - cx)
            angles.append(a)
            start = (math.hypot(p.x - cx, p.y - cy), p.z)
            along = (body[:, 0] - cx) * math.cos(a) + (body[:, 1] - cy) * math.sin(a)
            across = (body[:, 1] - cy) * math.cos(a) - (body[:, 0] - cx) * math.sin(a)
            near = (np.abs(across) < 0.035) & (along > 0.0)
            clear = []
            for dr, dz in ((MANTLE_OFF, 0.0), (0.7 * MANTLE_OFF, 0.7 * MANTLE_OFF), (0.0, MANTLE_OFF)):
                r = along[near] + dr
                z = body[near, 2] + dz
                clear += [(float(u), float(v)) for u, v in zip(r[r > start[0] + 0.004], z[r > start[0] + 0.004])]
            line = [start]
            for q in sorted(clear):   # the taut line: the upper hull, from the throat outward
                while len(line) >= 2 and (line[-1][0] - line[-2][0]) * (q[1] - line[-2][1]) - (line[-1][1] - line[-2][1]) * (q[0] - line[-2][0]) >= 0.0:
                    line.pop()
                line.append(q)
            line.append((line[-1][0], line[-1][1] - 1.0))
            for row in range(count):
                left = (reach - MANTLE_SHORT * math.cos(a) ** 2 - start[0]) * (row + 1) / count
                for b, c in zip(line, line[1:]):
                    span = math.hypot(c[0] - b[0], c[1] - b[1])
                    if left <= span:
                        away[row, i] = b[0] + (c[0] - b[0]) * left / span
                        high[row, i] = b[1] + (c[1] - b[1]) * left / span
                        break
                    left -= span
        for grid in (away, high):   # evened out round the neck
            for _ in range(3):
                grid[:] = (np.roll(grid, 1, axis=1) + 2.0 * grid + np.roll(grid, -1, axis=1)) / 4.0
        for row in range(count):   # over the shoulders its edge turns down onto them
            high[row] -= 0.012 * (row + 1) / count * np.cos(np.array(angles)) ** 2
        return [[Vector((cx + away[row, i] * math.cos(a), cy + away[row, i] * math.sin(a), high[row, i])) for i, a in enumerate(angles)]
                for row in range(count)]

    # -------------------------------------------------------------- the body

    def mail_shirt(self):
        """Mail in one piece: chest, shoulders and arms to the elbow one surface, loose on the arm
        and widening to the sleeve's mouth; from the waist a skirt to mid-thigh."""
        def stand_off(p):
            along = abs(p.x)
            return 0.012 if along < 0.2 else 0.014 + 0.022 * min(1.0, (along - 0.2) / 0.26)

        shirt = self.shell("mail_shirt", lambda region, c: region in ("torso", "upper_arms") or (region == "neck" and c.z < TABARD_TOP), stand_off, "mail", smooth=3, drape=0.012)
        return [shirt, self.skirt("mail_skirt", 1.1, 0.62, _mail_ease, "mail", slit_below=SLIT_BELOW)]

    def tabard(self, linen, off=0.021):
        """Cloth laid on mail: above the belt the mail's own shape a little further out, over the
        shoulders as two straps and open from the armpit up; below it a skirt in folds to the knee. off: how far it lies off the
        skin: 0.021 on mail, more on a thicker coat."""
        upper = cloth.shell(self.man, self.game, "tabard_upper",
                            lambda region, c: (region == "torso" and not (abs(c.x) > 0.165 and c.z > 1.33)) or (region == "neck" and c.z < TABARD_TOP),
                            off, smooth=4)
        cloth.hang(upper, self.out, off)
        cloth.flat_uv(upper)
        rows = [self.out.ring(z, lambda a, z=z: _tabard_stand_off(z) + off - 0.021 + 0.034 * _fold(a, z), count=96)
                for z in _steps(1.075, 0.5, 0.025)]
        cloth.slit_rings(rows, SLIT_BELOW, 96)   # slit as the mail under it is, each half over its own leg
        lower = cloth.loft("tabard_skirt", rows, closed=True)
        cloth.slit(lower)
        cloth.weights_from_body(lower, self.man, hang=HANG, hang_below=0.93, mid_blend=0.035, split_below=SLIT_BELOW)
        for part in (upper, lower):
            cloth.thicken(part, 0.005)
            cloth.panel_uv(part, 0.34, -0.34, 0.5, TABARD_TOP)
            cloth.dress(part, linen)
        return [upper, lower]

    def coat(self, name, stuff, offset, hem, ease, sleeves="long", folds=0.0, smooth=3, stiff=False):
        """A coat that fits the body: chest, shoulders and sleeves one shell, and a skirt to its hem.
        sleeves: "long" to the wrist, "short" to the elbow, "none"."""
        regions = {"long": ("torso", "upper_arms", "forearms"), "short": ("torso", "upper_arms"), "none": ("torso",)}[sleeves]
        upper = self.shell(name, lambda region, c: region in regions or (region == "neck" and c.z < TABARD_TOP), offset, stuff, smooth=smooth, drape=offset)
        return [upper, self.skirt(name + "_skirt", 1.1, hem, ease, stuff, folds=folds, stiff=stiff)]

    def cuirass(self):
        """A breastplate and backplate as one hard shell: rounded out over the chest, drawn in to
        the waist with a turned lip there, its top edge high at the breast and the back and scooped
        low under each arm."""
        waist = 1.085
        turns = [2 * math.pi * (i + 0.5) / 64 for i in range(64)]

        def top(a):
            return 1.335 + (0.095 if math.sin(a) < 0 else 0.065) * abs(math.sin(a)) ** 1.6   # at the back, below where a mantle's hem lies

        def stands_off(a, z):
            swell = max(0.0, math.sin(math.pi * (z - waist) / (1.44 - waist))) ** 0.8
            close = 0.008 * min(1.0, max(0.0, (z - 1.34) / 0.06))   # its top edge lies close
            return 0.036 - close + (0.03 if math.sin(a) < 0 else 0.008) * swell * abs(math.sin(a))

        def at(a, z, extra):
            r = self.out.reach(z, a) + extra
            return Vector((TRUNK[0] + r * math.cos(a), TRUNK[1] + r * math.sin(a), z))

        rows = []
        for share in (0.0, 0.04, 0.16, 0.3, 0.44, 0.58, 0.72, 0.86, 0.96):
            heights = [top(a) + (waist - top(a)) * share for a in turns]
            rows.append([at(a, z, stands_off(a, z) - (0.006 if share == 0.0 else 0.0)) for a, z in zip(turns, heights)])
        rows.append([at(a, waist - 0.012, 0.048) for a in turns])
        material, metres = self.stuff("steel")
        part = cloth.loft("cuirass", rows, closed=True)
        cloth.weights_from_body(part, self.man)
        cloth.follow(part, CHEST_BONE, lambda p: 0.3)   # it gives with the body as the skin does: held hard to the chest, its waist cut into the belly when he bent
        cloth.thicken(part, 0.005)
        cloth.scale_uv(part, metres)
        cloth.dress(part, material)
        return part

    def fauld(self):
        """Three steel hoops below the cuirass, each lapped over the next."""
        material, metres = self.stuff("steel")
        hoops = []
        for k in range(3):   # each hangs from the hips as one hard ring: skinned point by point the three cut through each other as he moved
            high = 1.085 - 0.062 * k
            flare = 0.011 * k
            rows = [self.out.ring(z, extra, count=64) for z, extra in ((high, 0.04 + flare), (high - 0.012, 0.047 + flare), (high - 0.04, 0.055 + flare), (high - 0.07, 0.064 + flare), (high - 0.076, 0.06 + flare))]
            hoop = cloth.loft("fauld", rows, closed=True)
            cloth.rigid(hoop, "pelvis")
            cloth.thicken(hoop, 0.004)
            cloth.scale_uv(hoop, metres)
            cloth.dress(hoop, material)
            hoops.append(hoop)
        return hoops

    def pauldrons(self):
        """On each shoulder two plates, the upper lapped over the lower. They lie on the shoulder
        and the top of the arm and move as those do, so they neither stand off nor cut in."""
        material, metres = self.stuff("steel")
        parts = []
        for near, far, off in ((0.215, 0.32, 0.024), (0.135, 0.245, 0.034)):
            def keep(region, c, near=near, far=far):
                on_top = c.z > cloth.ARM.z - 0.045
                return near < abs(c.x) < far and ((region == "upper_arms" and (on_top or abs(c.x) > 0.2)) or (region == "torso" and on_top))
            plate = cloth.shell(self.man, self.game, "pauldron", keep, off, smooth=5)
            cloth.thicken(plate, 0.005)
            cloth.wrap_uv(plate, metres)
            cloth.dress(plate, material)
            parts.append(plate)
        return parts

    def arm_harness(self):
        """Plate on each arm from under the pauldron to the wrist, a cop at the elbow, and the
        hands in steel."""
        arms = self.shell("arm_harness", lambda region, c: region == "forearms" or (region == "upper_arms" and abs(c.x) > 0.27), 0.014, "steel", smooth=4)
        hands = self.shell("gauntlets", lambda region, c: region == "hands", 0.006, "steel")
        material, metres = self.stuff("steel")
        parts = [arms, hands]
        for sign, tag in ((1.0, "l"), (-1.0, "r")):
            elbow = abs(self.game.at["lowerarm_" + tag].x)
            rows = [cloth.limb_ring(self.arm, cloth.ARM, sign * (elbow + along), extra, count=24)
                    for along, extra in ((-0.05, 0.016), (-0.035, 0.027), (0.0, 0.034), (0.035, 0.027), (0.05, 0.016))]
            cop = cloth.loft("elbow_cop", rows, closed=True)
            cloth.rigid(cop, "lowerarm_" + tag)
            cloth.thicken(cop, 0.003)
            cloth.scale_uv(cop, metres)
            cloth.dress(cop, material)
            parts.append(cop)
        return parts

    def knee_cops(self):
        """A steel cop round each knee: a band swelling to a dome over the kneecap."""
        material, metres = self.stuff("steel")
        parts = []
        for sign, tag in ((1.0, "l"), (-1.0, "r")):
            knee = self.game.at["calf_" + tag].z
            leg = cloth.points_of(self.man, self.game, ("thighs", "calves"))
            leg = leg[leg[:, 0] * sign > 0.0]
            rows = [cloth.ring_at(leg, knee + up, (sign * cloth.LEG_X, cloth.BODY_Y), lambda a, out=out: out * (0.45 + 0.55 * max(0.0, -math.sin(a)) ** 2), count=24)
                    for up, out in ((0.07, 0.022), (0.05, 0.04), (0.0, 0.055), (-0.05, 0.04), (-0.07, 0.022))]
            cop = cloth.loft("knee_cop", rows, closed=True)
            cloth.rigid(cop, "calf_" + tag)
            cloth.thicken(cop, 0.004)
            cloth.scale_uv(cop, metres)
            cloth.dress(cop, material)
            parts.append(cop)
        return parts

    def belt(self, stuff="leather_belt", wide=0.03, out=0.0):
        """A plain belt with its buckle. out: metres further off the body than over a tunic."""
        middle = 1.052
        rows = [self.out.ring(z, extra) for z, extra in
                ((middle + wide + 0.006, 0.03 + out), (middle + wide, 0.04 + out), (middle - wide, 0.04 + out), (middle - wide - 0.006, 0.03 + out))]
        belt = self.loft("belt", rows, stuff)
        buckle = self.block("buckle", self.out.ring(middle, 0.043 + out)[AHEAD] + Vector((0, -0.004, 0)), (0.055, 0.012, wide * 2 + 0.02), "steel")
        return [belt, buckle]

    def sword_belt(self):
        """A waist belt with its buckle, hanging end and pouch; a sword belt slung low to the left hip
        and the scabbard on it."""
        trunk = self.trunk
        parts = self.belt()
        waist = self.out.ring(1.05, 0.043)
        parts.append(self.block("belt_end", waist[AHEAD - 1] + Vector((0.0, -0.01, -0.12)), (0.032, 0.007, 0.19), "leather_belt"))
        at = AHEAD - 6   # his right, toward the front
        turn = Matrix.Rotation(2 * math.pi * (at + 0.5) / 48 - 1.5 * math.pi, 3, "Z")
        parts.append(self.block("pouch", self.out.ring(0.965, 0.073)[at], (0.11, 0.055, 0.13), "leather_belt", turn=turn, bevel=0.3))
        parts.append(self.block("pouch_flap", self.out.ring(1.0, 0.103)[at], (0.115, 0.012, 0.07), "leather_belt", turn=turn))
        reach = [self.out.reach(1.0, 2 * math.pi * (i + 0.5) / 48) for i in range(48)]
        rows = []
        for drop in (0.022, 0.016, -0.016, -0.022):   # higher on his right hip than his left, where the sword hangs
            rows.append([Vector((TRUNK[0] + (reach[i] + 0.053) * math.cos(a), TRUNK[1] + (reach[i] + 0.053) * math.sin(a), 1.0 - 0.05 * math.cos(a) + drop))
                         for i, a in ((i, 2 * math.pi * (i + 0.5) / 48) for i in range(48))])
        parts.append(self.loft("sword_belt", rows, "leather_belt"))
        hip = self.out.ring(0.95, 0.075)[HIS_LEFT - 2]
        parts.append(self.block("scabbard", hip + Vector((0.02, 0.2, -0.36)), (0.05, 0.02, 0.76), "leather_belt", bone="pelvis",
                                turn=Matrix.Rotation(math.radians(32), 3, "X")))
        return parts

    def gauntlets(self, stuff):
        material, metres = self.stuff(stuff)
        gloves = cloth.shell(self.man, self.game, "gauntlets", lambda region, c: region in ("hands", "forearms"),
                             lambda p: 0.004 + 0.014 * min(1.0, max(0.0, (0.66 - abs(p.x)) / 0.16)))   # the cuff flares up the forearm
        cloth.wrap_uv(gloves, metres)
        cloth.dress(gloves, material)
        return gloves

    # -------------------------------------------------------------- the legs

    def seat(self, stuff):
        return self.shell("seat", lambda region, c: region == "hips", 0.016, stuff)

    def trouser_legs(self, stuff, ease, bottom=0.3):
        parts = []
        for sign in (1.0, -1.0):
            leg = cloth.points_of(self.man, self.game, ("thighs", "calves"))
            leg = leg[leg[:, 0] * sign > 0.0]
            rows = [cloth.ring_at(leg, z, (sign * cloth.LEG_X, cloth.BODY_Y), ease(z), count=24) for z in _steps(0.88, bottom, 0.04)]
            parts.append(self.loft("trouser_leg", rows, stuff, straight=True, side="left" if sign > 0 else "right"))
        return parts

    def boots(self, stuff="leather_boot", top=0.34):
        material, metres = self.stuff(stuff)
        boots = cloth.shell(self.man, self.game, "boots", lambda region, c: region == "feet" or (region == "calves" and c.z < top),
                            lambda p: 0.014 + 0.012 * min(1.0, max(0.0, (p.z - (top - 0.14)) / 0.14)), smooth=2)   # the top stands off the leg
        cloth.shoe(boots, 0.1)
        cloth.wrap_uv(boots, metres)
        cloth.dress(boots, material)
        return boots


def _ahead(i):
    """How far a direction round the body (of 48) faces forward, 0 to 1."""
    return max(0.0, -math.sin(2 * math.pi * (i + 0.5) / 48))


def _on_the_chest(p):
    """How much of a mantle's point moves with the chest alone: most of it round the neck, so an arm
    lifting under it does not crease it; little out over the shoulder, which it must follow down."""
    return 0.8 - 0.7 * min(1.0, max(0.0, (abs(p.x) - 0.08) / 0.08))


def _throat(ahead):
    """The height of a hood's throat ring, where its mantle begins: lower in front, beneath the chin."""
    return THROAT - 0.01 * ahead


def _under_chin(chin, ahead):
    """The height of a hood's ring under the jaw."""
    return chin - 0.006 - 0.01 * ahead


def _thin_in_the_armpit(p, offset):
    """A garment lies thin in the armpit: with the arm down, what is thick there is squeezed out
    between the arm and the ribs as a bulge. p: a point of the skin, the man standing arms out."""
    pit = Vector((math.copysign(0.2, p.x), cloth.ARM.y, cloth.ARM.z - 0.065))
    near = min(1.0, (p - pit).length / 0.12)
    return offset * (0.2 + 0.8 * near * near)


def _steps(top, bottom, step):
    out = []
    z = top
    while z > bottom:
        out.append(z)
        z -= step
    out.append(bottom)
    return out


def _fold(a, z):
    """The folds a belt gathers cloth into, 0 to 1: none under the belt, deepening down the skirt.
    a: the direction round the body."""
    if z >= 1.0:
        return 0.0
    wave = (0.6 * math.sin(7 * a + 0.4) + 0.4 * math.sin(12 * a + 1.3) + 1.0) / 2.0
    return min(1.0, (1.0 - z) / 0.3) * wave


def _mail_ease(z):
    """How far a mail skirt stands off the body at a height: close at the waist, flaring over the thighs,
    far enough off them that hose worn under it stays under it when a leg comes forward."""
    return 0.013 if z > 1.0 else 0.016 + 0.11 * (1.0 - z)


def _tabard_stand_off(z):
    """How far a tabard's skirt hangs outside the body at a height: drawn in at the belt, flaring to the hem."""
    return 0.026 if z > 1.05 else 0.026 + 0.065 * (1.05 - z) / 0.55


def _coat_ease(base, flare):
    """A skirt's ease: base at the waist, flare more by the knee."""
    return lambda z: base if z > 1.0 else base + flare * (1.0 - z) / 0.45


def _trouser_ease(z):
    """A trouser leg: close on the thigh, where a coat hangs over it, full at the knee, gathered at the boot."""
    return float(np.interp(z, [0.3, 0.36, 0.45, 0.56, 0.66, 0.88], [0.012, 0.026, 0.03, 0.026, 0.016, 0.014]))


def _legging_ease(z):
    """A padded legging: evenly thick, drawn in at the ankle."""
    return float(np.interp(z, [0.3, 0.36, 0.56, 0.66, 0.88], [0.012, 0.024, 0.026, 0.018, 0.016]))


# ---------------------------------------------------------------------- the head pieces

def _rivets(s, radius, z, count, stuff="black_steel"):
    """A row of rivet heads round a helm, where its plates are joined."""
    out = []
    for k in range(count):
        a = 2 * math.pi * (k + 0.5) / count
        at = s.crown + Vector((radius * math.cos(a), radius * 1.2 * math.sin(a), 0.0))
        at.z = z
        out.append(s.block("rivet", at, (0.009, 0.009, 0.009), stuff, bone="Head", bevel=0.45))
    return out


def coif_padded(s):
    return s.hood("quilt_linen", ease=0.014)


def kettle_coif(s):
    brim = s.top - 0.07   # down to the brow, the eyes clear under it
    hat = s.lathe("kettle_hat", [(0.186, brim - 0.006), (0.19, brim - 0.012), (0.194, brim - 0.008), (0.191, brim - 0.002), (0.125, brim + 0.006), (0.11, brim + 0.03), (0.104, brim + 0.075),
                                 (0.086, brim + 0.115), (0.05, brim + 0.138), (0.0, brim + 0.144)], "steel")
    return s.hood("mail") + [hat] + _rivets(s, 0.113, brim + 0.024, 10)


def nasal_helm(s):
    """An iron cap drawn up to a blunt point, a bar down over the nose, on a padded coif."""
    rim = s.top - 0.075
    cap = s.lathe("nasal_cap", [(0.106, rim), (0.108, rim + 0.012), (0.1, rim + 0.06), (0.078, rim + 0.11), (0.04, rim + 0.15), (0.0, rim + 0.165)], "steel")
    band = s.lathe("nasal_band", [(0.111, rim - 0.004), (0.113, rim + 0.01), (0.109, rim + 0.022)], "black_steel")
    nasal = s.block("nasal", Vector((0.0, s.head_y - 0.132, rim - 0.04)), (0.026, 0.01, 0.1), "steel", bone="Head")
    return s.hood("quilt_linen", ease=0.014) + [cap, band, nasal] + _rivets(s, 0.1135, rim + 0.009, 8, "steel")


def bascinet(s):
    """A visored bascinet: a close steel skull drawn up and back to a point, down over the ears and
    the nape, and over the face a rounded visor with a sight across it and breaths in both cheeks.
    Its mail hangs from it to the shoulders."""
    low = s.chin + 0.012
    brow = s.top - 0.058
    eyes = s.top - 0.112
    middle = Vector((0.0, s.head_y + 0.004, 0.0))
    # height, half-width, half-depth
    form = [(low, 0.099, 0.117), (s.top - 0.1, 0.108, 0.128), (s.top - 0.03, 0.103, 0.123), (s.top + 0.03, 0.08, 0.097), (s.top + 0.075, 0.042, 0.052), (s.top + 0.1, 0.0005, 0.0005)]
    open_to = 44   # degrees either side of straight ahead that the face is open

    def at(turn, z, off=0.0):
        wide, deep = (float(np.interp(z, [row[0] for row in form], [row[k] for row in form])) for k in (1, 2))
        back = 0.03 * max(0.0, (z - (s.top - 0.03)) / 0.13) ** 2   # its point leans back
        return middle + Vector(((wide + off) * math.cos(turn), (deep + off) * math.sin(turn) + back, z))

    def bulge(turn, z):
        """How far the visor stands out from the skull's own line: most at the nose."""
        across = max(0.0, math.cos((math.degrees(turn) - 270.0) / (open_to + 10.0) * math.pi / 2))
        down = max(0.0, math.sin(math.pi * (z - (low - 0.02)) / (brow + 0.012 - (low - 0.02))))
        return 0.007 + 0.055 * down ** 0.8 * across ** 2

    def part(name, rows, stuff, closed=False, thick=0.0):
        material, metres = s.stuff(stuff)
        made = cloth.loft(name, rows, closed=closed)
        cloth.rigid(made, "Head")
        if thick:
            cloth.thicken(made, thick)
        cloth.scale_uv(made, metres)
        cloth.dress(made, material)
        return made

    def sweep(from_deg, to_deg, steps):
        return [math.radians(from_deg + (to_deg - from_deg) * i / steps) for i in range(steps + 1)]

    whole = [2 * math.pi * i / 72 for i in range(72)]
    skull = part("bascinet", [[at(t, z) for t in whole] for z in (s.top + 0.1, s.top + 0.075, s.top + 0.055, s.top + 0.03, s.top, s.top - 0.03, brow)], "steel", closed=True, thick=0.004)
    round_the_back = sweep(270 + open_to, 270 - open_to + 360, 56)
    sides = part("bascinet_sides", [[at(t, z) for t in round_the_back] for z in _steps(brow, low, 0.03)], "steel", thick=0.004)
    face = sweep(270 - open_to - 10, 270 + open_to + 10, 28)
    visor = part("visor", [[at(t, z, bulge(t, z)) for t in face] for z in _steps(brow + 0.012, low - 0.02, 0.012)], "steel", thick=0.004)
    parts = [skull, sides, visor,
             part("sight", [[at(t, z, bulge(t, z) + 0.0015) for t in sweep(270 - open_to + 2, 270 + open_to - 2, 20)] for z in (eyes + 0.005, eyes - 0.005)], "dark")]
    for row, z in enumerate((s.chin + 0.075, s.chin + 0.057, s.chin + 0.039)):
        for col in range(3):
            aside = 14 + 9 * col + 4.5 * (row % 2)
            for turn in (math.radians(270 - aside), math.radians(270 + aside)):
                parts.append(part("breath", [[at(t, h, bulge(t, h) + 0.0015) for t in (turn - 0.03, turn + 0.03)] for h in (z + 0.004, z - 0.004)], "dark"))
    for sign in (-1.0, 1.0):   # the pivots the visor turns on
        pin = at(math.radians(270 + sign * (open_to + 8)), brow - 0.02, 0.01)
        parts.append(s.block("visor_pivot", pin, (0.02, 0.02, 0.02), "brass", bone="Head", bevel=0.4))
    return s.hood("mail", helmed=True) + parts


def great_helm(s):
    """A great helm: a tall steel helm over the whole head and jaw, flat on top with a rounded edge,
    widest at the eyes, drawn forward to a ridge down the face and lower at the chin than at the
    nape. A brass cross on the face: its arms carry the sights, and breaths are pierced in both cheeks."""
    top = s.top + 0.04
    eyes = s.top - 0.112
    low = s.chin - 0.004
    middle = Vector((0.0, s.head_y + 0.006, 0.0))
    # height, half-width, half-depth, how far the face is drawn forward to its ridge
    form = [(low, 0.102, 0.122, 0.02), (s.chin + 0.03, 0.109, 0.131, 0.026), (eyes, 0.109, 0.131, 0.026), (top - 0.03, 0.099, 0.119, 0.014),
            (top - 0.008, 0.089, 0.107, 0.008), (top, 0.07, 0.085, 0.004)]

    def at(turn, z, off=0.0):
        """A point of the helm: turn in radians round the head (his left, then his back), off metres
        outside the steel. Its lower edge dips at the chin."""
        ahead = max(0.0, -math.sin(turn))
        wide, deep, ridge = (float(np.interp(z, [row[0] for row in form], [row[k] for row in form])) for k in (1, 2, 3))
        if z < s.chin + 0.03:
            z -= 0.045 * ahead ** 3 * (s.chin + 0.03 - z) / (s.chin + 0.03 - low)
        x = (wide + off) * math.cos(turn)
        y = (deep + off) * math.sin(turn)
        if ahead > 0.0:
            y -= ridge * max(0.0, 1.0 - abs(x) / (0.62 * wide)) ** 1.4
        return middle + Vector((x, y, z))

    def panel(name, turns, heights, off, stuff, closed=False):
        material, metres = s.stuff(stuff)
        part = cloth.loft(name, [[at(t, z, off) for t in turns] for z in heights], closed=closed)
        cloth.rigid(part, "Head")
        cloth.scale_uv(part, metres)
        cloth.dress(part, material)
        return part

    def sweep(from_deg, to_deg, steps):
        return [math.radians(from_deg + (to_deg - from_deg) * i / steps) for i in range(steps + 1)]

    whole = [2 * math.pi * i / 72 for i in range(72)]
    heights = [top, top - 0.008, top - 0.03, top - 0.07, eyes, s.chin + 0.07, s.chin + 0.03, s.chin + 0.012, low]
    lid = [middle + Vector((0.0004 * math.cos(t), 0.0004 * math.sin(t), top)) for t in whole]
    shell = cloth.loft("great_helm", [lid] + [[at(t, z) for t in whole] for z in heights], closed=True)
    cloth.rigid(shell, "Head")
    cloth.thicken(shell, 0.004)
    cloth.scale_uv(shell, s.stuff("steel")[1])
    cloth.dress(shell, s.stuff("steel")[0])
    parts = [shell,
             panel("brow_band", whole, [top - 0.034, top - 0.058], 0.003, "steel", closed=True),
             panel("cross_post", sweep(264, 276, 4), _steps(top - 0.034, low, 0.02), 0.0045, "brass"),
             panel("cross_bar", sweep(205, 335, 26), [eyes + 0.017, eyes - 0.017], 0.004, "brass")]
    for from_deg, to_deg in ((212, 262), (278, 328)):
        parts.append(panel("sight", sweep(from_deg, to_deg, 10), [eyes + 0.0055, eyes - 0.0055], 0.0055, "dark"))
    for row, z in enumerate((s.chin + 0.085, s.chin + 0.065, s.chin + 0.045)):   # breaths, on both cheeks
        for col in range(4):
            aside = 20 + 9 * col + 4.5 * (row % 2)
            for turn in (math.radians(270 - aside), math.radians(270 + aside)):
                parts.append(panel("breath", [turn - 0.028, turn + 0.028], [z + 0.004, z - 0.004], 0.002, "dark"))
    return s.hood("mail", helmed=True) + parts


def turban_helm(s):
    """A spiked iron helm with a cloth wound round its brow and mail hanging to the shoulders."""
    brow = s.top - 0.07
    helm = s.lathe("turban_cap", [(0.104, brow + 0.03), (0.092, brow + 0.085), (0.056, brow + 0.135), (0.014, brow + 0.165), (0.007, brow + 0.235), (0.0, brow + 0.24)], "steel")
    wrap = s.lathe("turban", [(0.106, brow - 0.012), (0.134, brow + 0.0), (0.142, brow + 0.026), (0.13, brow + 0.052), (0.104, brow + 0.058)], "linen_turban")
    return s.hood("mail") + [helm, wrap]


def mail_coif(s):
    """A hood of mail and nothing over it: the head, the neck and the shoulders."""
    return s.hood("mail")


def skull_cap(s):
    """A round iron cap, no more than a bowl beaten to the head, on a padded coif."""
    rim = s.top - 0.072
    cap = s.lathe("skull_cap", [(0.106, rim), (0.109, rim + 0.012), (0.108, rim + 0.036), (0.101, rim + 0.062), (0.086, rim + 0.084), (0.062, rim + 0.1), (0.032, rim + 0.109), (0.0, rim + 0.112)], "steel")
    band = s.lathe("skull_band", [(0.111, rim - 0.004), (0.113, rim + 0.008), (0.1095, rim + 0.018)], "black_steel")
    return s.hood("quilt_linen", ease=0.014) + [cap, band] + _rivets(s, 0.1135, rim + 0.007, 6, "steel")


def straw_hat(s):
    """A field hand's hat of plaited straw, wide in the brim, over the linen coif he ties under it."""
    brim = s.top - 0.058   # the eyes clear under it
    hat = s.lathe("straw_hat", [(0.2, brim - 0.008), (0.196, brim - 0.003), (0.16, brim + 0.001), (0.116, brim + 0.004), (0.11, brim + 0.03), (0.104, brim + 0.064),
                                (0.08, brim + 0.09), (0.04, brim + 0.1), (0.0, brim + 0.102)], "straw")
    cloth.thicken(hat, 0.004)
    cloth.dress(hat, s.stuff("straw")[0])
    cord = s.lathe("hat_cord", [(0.113, brim + 0.006), (0.116, brim + 0.014), (0.112, brim + 0.022)], "linen_rope")
    return s.hood("linen_shirt", ease=0.012) + [hat, cord]


def barbute(s):
    """A barbute: one deep shell of steel from the crown to the jaw, cut away in a T for the eyes
    and down the nose and mouth, mail at the neck under its rim."""
    top, chin = s.top, s.chin
    marks = [(0.103, chin - 0.014), (0.108, chin + 0.03), (0.112, top - 0.11), (0.111, top - 0.06), (0.102, top - 0.022), (0.08, top + 0.004), (0.045, top + 0.016), (0.0, top + 0.02)]
    profile = []
    for (r0, z0), (r1, z1) in zip(marks, marks[1:]):   # enough rings for the T's edges to be where they are meant
        steps = max(1, int(round((z1 - z0) / 0.008)))
        profile += [(r0 + (r1 - r0) * k / steps, z0 + (z1 - z0) * k / steps) for k in range(steps)]
    profile.append(marks[-1])
    material, metres = s.stuff("steel")
    helm = cloth.lathe("barbute", profile, s.crown, segments=72, deep=1.2)

    def in_the_t(c):
        turned = abs(math.atan2(-(c.y - s.head_y), c.x) - math.pi / 2)
        sight = top - 0.138 < c.z < top - 0.09 and turned < 0.66
        return sight or (c.z <= top - 0.138 and turned < 0.2)

    cloth.cut(helm, in_the_t)
    cloth.rigid(helm, "Head")
    cloth.thicken(helm, 0.005)
    cloth.scale_uv(helm, metres)
    cloth.dress(helm, material)
    rim = s.lathe("barbute_rim", [(0.107, chin - 0.016), (0.1095, chin - 0.006), (0.106, chin + 0.004)], "black_steel")
    cloth.cut(rim, lambda c: abs(math.atan2(-(c.y - s.head_y), c.x) - math.pi / 2) < 0.24)
    return s.hood("mail", helmed=True) + [helm, rim] + _rivets(s, 0.113, top - 0.075, 8, "black_steel")


def wool_hood(s):
    """A countryman's hood of brown wool, its mantle on his shoulders and its point hanging behind."""
    point = s.block("hood_point", Vector((0.0, s.head_y + 0.128, s.top - 0.17)), (0.034, 0.028, 0.17), "wool_brown", bone="Head",
                    turn=Matrix.Rotation(math.radians(-8), 3, "X"), bevel=0.45)
    return s.hood("wool_brown", ease=0.02) + [point]


# ---------------------------------------------------------------------- the body pieces

def padded_jack(s):
    """A short quilted jack to the hip, dark with use, its sleeves to the elbow over a shirt's."""
    sleeves = s.shell("shirt_sleeves", lambda region, c: region in ("upper_arms", "forearms"), 0.008, "linen_shirt")
    return [sleeves] + s.coat("padded_jack", "quilt_dark", 0.019, 0.84, _coat_ease(0.028, 0.02), sleeves="short") + s.belt()


def kaftan(s):
    """A quilted coat to the knee in the Sultan's saffron, a red sash wound at the waist."""
    return s.coat("kaftan", "quilt_saffron", 0.019, 0.5, _coat_ease(0.03, 0.06), folds=0.02) + s.belt("linen_scarf", wide=0.038)


def breastplate(s):
    """A breast and back of steel and its fauld of hoops over a dark arming coat: a harness's body
    without its arms."""
    return s.coat("arming_coat", "quilt_dark", 0.012, 0.68, _coat_ease(0.02, 0.03), folds=0.01) + [s.cuirass()] + s.fauld()


def _tunic(stuff):
    def make(s):
        return s.coat("tunic", stuff, 0.011, 0.6, _coat_ease(0.02, 0.05), folds=0.03, smooth=2) + s.belt(wide=0.018)
    return make


def gambeson(s):
    return s.coat("gambeson", "quilt_linen", 0.02, 0.6, _coat_ease(0.03, 0.05), folds=0.012) + s.sword_belt()


def leather_jack(s):
    """A hide jerkin to the hip over a shirt's sleeves."""
    sleeves = s.shell("shirt_sleeves", lambda region, c: region in ("upper_arms", "forearms"), 0.008, "linen_shirt")
    return [sleeves] + s.coat("jack", "leather_jack", 0.019, 0.84, _coat_ease(0.028, 0.02), sleeves="none") + s.belt()


def mail_plain(s):
    return s.mail_shirt() + s.sword_belt()


def mail_tabard_duke(s):
    linen = s.arms("arms_duke", HOST_RED, HOST_GOLD, BLACK, textures.lion(), (0.34, 0.6, 0.66, 0.93))
    return s.mail_shirt() + s.tabard(linen) + s.sword_belt() + [s.gauntlets("leather_glove")]


def mail_surcoat_order(s):
    linen = s.arms("arms_order", ORDER_WHITE, ORDER_WHITE, ORDER_RED, textures.cross(), (0.36, 0.6, 0.64, 0.92))
    return s.mail_shirt() + s.tabard(linen) + s.sword_belt()


def brigandine(s):
    """Plates riveted inside a cloth coat to the hip, over mail sleeves."""
    sleeves = s.shell("mail_sleeves", lambda region, c: region == "upper_arms", 0.012, "mail")
    return [sleeves] + s.coat("brigandine", "brigandine", 0.024, 0.8, _coat_ease(0.034, 0.02), sleeves="none", smooth=4) + s.sword_belt()


def lamellar_coat(s):
    """A lamellar cuirass over mail (docs/image_examples/mamaluke/mamluke.jpg): small plates laced
    in rows on the chest and back, ending in a short lip below a wide sash; the mail's sleeves to
    the elbow and its skirt to mid-thigh show beyond it."""
    return s.mail_shirt() + s.coat("lamellar", "lamellar", 0.024, 0.975, _coat_ease(0.03, 0.05), sleeves="none", smooth=4, stiff=True) + s.belt("linen_mamluk", wide=0.04)


def plate_harness(s):
    """White harness over mail: a rounded breast and back in one, cut away for the arms; a fauld of
    hoops; on each shoulder a pauldron of two plates; plate on the arms from below it to the wrist, a
    cop at the elbow; steel gauntlets."""
    return s.mail_shirt() + [s.cuirass()] + s.fauld() + s.pauldrons() + s.arm_harness()


def gambeson_order(s):
    """The Order's gambeson: the quilted coat under their white surcoat."""
    linen = s.arms("arms_order", ORDER_WHITE, ORDER_WHITE, ORDER_RED, textures.cross(), (0.36, 0.6, 0.64, 0.92))
    return s.coat("gambeson", "quilt_linen", 0.02, 0.6, _coat_ease(0.03, 0.05), folds=0.012) + s.tabard(linen, off=0.034) + s.belt(out=0.016)


def brigandine_order(s):
    """The Order's brigandine: the riveted coat and mail sleeves under their white surcoat."""
    linen = s.arms("arms_order", ORDER_WHITE, ORDER_WHITE, ORDER_RED, textures.cross(), (0.36, 0.6, 0.64, 0.92))
    sleeves = s.shell("mail_sleeves", lambda region, c: region == "upper_arms", 0.012, "mail")
    return ([sleeves] + s.coat("brigandine", "brigandine", 0.024, 0.8, _coat_ease(0.034, 0.02), sleeves="none", smooth=4)
            + s.tabard(linen, off=0.038) + s.belt(out=0.02))


# ---------------------------------------------------------------------- what marks a man's side

def _round_the_head(s, name, bands, stuff="linen_pale", points=None, thick=0.004):
    """Cloth wound round the head, moving with it alone. bands: (height, metres off the head)
    from the top ring down."""
    axis = (0.0, s.head_y)
    rows = [cloth.ring_at(s.skull if points is None else points, z, axis, ease) for z, ease in bands]
    material, metres = s.stuff(stuff)
    part = cloth.loft(name, rows, closed=True, straight=True)
    cloth.rigid(part, "Head")
    cloth.thicken(part, thick)
    cloth.scale_uv(part, metres)
    cloth.dress(part, material)
    return part


def _tails(s, name, at, lengths, stuff="linen_pale", bone="Head"):
    """The two loose ends of a knot, hanging from it."""
    parts = [s.block(name + "_knot", at, (0.05, 0.035, 0.04), stuff, bone=bone, bevel=0.4)]
    for k, length in enumerate(lengths):
        lean = Matrix.Rotation(math.radians(-10 + 22 * k), 3, "Y") @ Matrix.Rotation(math.radians(12), 3, "X")
        parts.append(s.block(name + "_end", at + Vector((0.012 * (2 * k - 1), 0.012, -length / 2 - 0.01)), (0.034, 0.007, length), stuff, bone=bone, turn=lean))
    return parts


def sash(s):
    """A sash wound round the waist outside whatever he wears, knotted toward his left hip, its two
    ends hanging. Pale: the game dyes it his side's colour."""
    rows = [s.out.ring(z, extra) for z, extra in ((1.118, 0.046), (1.112, 0.055), (1.06, 0.058), (1.008, 0.055), (1.002, 0.046))]
    band = s.loft("sash", rows, "linen_pale")
    cloth.thicken(band, 0.004)
    cloth.dress(band, s.stuff("linen_pale")[0])
    at = AHEAD + 7
    knot_at = s.out.ring(1.06, 0.07)[at]
    turn = Matrix.Rotation(2 * math.pi * (at + 0.5) / 48 - 1.5 * math.pi, 3, "Z")
    parts = [band, s.block("sash_knot", knot_at, (0.06, 0.03, 0.06), "linen_pale", turn=turn, bevel=0.4)]
    for k, length in enumerate((0.3, 0.22)):
        hang = s.out.ring(1.04 - length / 2, 0.072 + 0.01 * k)[at + k]
        parts.append(s.block("sash_end", hang, (0.05, 0.007, length), "linen_pale", turn=turn))
    return parts


def mark_hood(s):
    """A gang's hood: cloth over the head and shoulders, the face bare."""
    return s.hood("linen_pale", ease=0.02)


def mark_band(s):
    """A gang's headband: a strip of cloth round the brow, knotted behind."""
    brow = s.top - 0.07
    band = _round_the_head(s, "headband", ((brow + 0.02, 0.01), (brow + 0.015, 0.017), (brow - 0.015, 0.017), (brow - 0.02, 0.01)))
    back = cloth.ring_at(s.skull, brow, (0.0, s.head_y), 0.03)[BEHIND]
    return [band] + _tails(s, "headband", back, (0.13, 0.1))


def mark_cap(s):
    """A gang's cap: soft cloth, full and flat on the crown, close round the brow."""
    axis = (0.0, s.head_y)
    rim = s.top - 0.06
    brow = cloth.ring_at(s.skull, rim, axis, 0.016)

    def drawn(share, z):
        return [Vector((axis[0] + (p.x - axis[0]) * share, axis[1] + (p.y - axis[1]) * share + 0.012 * (1.0 - share), z)) for p in brow]

    material, metres = s.stuff("linen_pale")
    cap = cloth.loft("cap", [drawn(0.08, s.top + 0.034), drawn(0.6, s.top + 0.034), drawn(1.0, s.top + 0.026), drawn(1.2, s.top + 0.008),
                             drawn(1.2, rim + 0.03), drawn(1.06, rim + 0.016), brow], closed=True, straight=True)
    cloth.rigid(cap, "Head")
    cloth.thicken(cap, 0.004)
    cloth.scale_uv(cap, metres)
    cloth.dress(cap, material)
    return [cap]


def mark_scarf(s):
    """A gang's scarf: cloth tied over the nose and mouth and round the back of the head."""
    high = s.top - 0.148
    bands = [(high, 0.006)] + [(z, 0.012) for z in _steps(high - 0.012, s.chin - 0.012, 0.02)] + [(s.chin - 0.03, 0.008)]
    scarf = _round_the_head(s, "scarf", bands, points=s.jaw)
    back = cloth.ring_at(s.jaw, high - 0.03, (0.0, s.head_y), 0.026)[BEHIND]
    return [scarf] + _tails(s, "scarf", back, (0.11, 0.08))


def turban(s):
    """A cloth wound round the brow and over the crown, one end hanging behind."""
    brow = s.top - 0.07
    wrap = s.lathe("turban", [(0.104, brow - 0.014), (0.132, brow + 0.0), (0.14, brow + 0.026), (0.128, brow + 0.052), (0.1, brow + 0.058)], "linen_turban")
    crown = s.lathe("turban_crown", [(0.104, brow + 0.05), (0.094, brow + 0.085), (0.058, brow + 0.108), (0.0, brow + 0.114)], "linen_turban")
    tail = s.block("turban_tail", Vector((0.05, s.head_y + 0.13, brow - 0.08)), (0.05, 0.008, 0.17), "linen_turban", bone="Head",
                   turn=Matrix.Rotation(math.radians(10), 3, "X"))
    return [wrap, crown, tail]


def rope_bonds(s):
    """Rope wound round both wrists."""
    wrist = abs(s.game.at["hand_l"].x)
    return [s.shell("bonds", lambda region, c: region in ("forearms", "hands") and wrist - 0.05 < abs(c.x) < wrist + 0.012, 0.008, "linen_rope", smooth=1)]


# ---------------------------------------------------------------------- what marks a gang's boss

def _round_trunk(i):
    """A turn that sets a flat thing against the body in a direction round it (of 48), its face outward."""
    return Matrix.Rotation(2 * math.pi * (i + 0.5) / 48 - 1.5 * math.pi, 3, "Z")


def _cards(name, quads, material):
    """Flat cards, each a picture stood on its foot: (foot, tip, half its width as a vector). One
    object, the picture's bottom at each foot."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("uv")
    for foot, tip, half in quads:
        middle = (foot + tip) / 2.0 + half.cross(tip - foot).normalized() * 0.012   # bowed a little, as a feather or a stalk is
        rows = [[bm.verts.new(at - half * wide), bm.verts.new(at + half * wide)] for at, wide in ((foot, 0.8), (middle, 1.0), (tip, 0.8))]
        for j in range(2):
            face = bm.faces.new((rows[j][0], rows[j][1], rows[j + 1][1], rows[j + 1][0]))
            for loop, corner in zip(face.loops, ((0.0, j / 2.0), (1.0, j / 2.0), (1.0, (j + 1) / 2.0), (0.0, (j + 1) / 2.0))):
                loop[uv].uv = corner
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    cloth.dress(obj, material)
    return obj


def _hung_uv(part, across):
    """A loft's UVs (metres: u round it, v down it) made a hanging picture's: the picture's top at
    the loft's first ring and its bottom at the hem, 'across' metres wide."""
    layer = part.data.uv_layers[0].data
    deep = max(uv.uv.y for uv in layer)
    for uv in layer:
        uv.uv = (uv.uv.x / across, 1.0 - uv.uv.y / deep)


def circlet_crude(s):
    """The King of the Ditch's crown: a band of iron beaten out cold, uneven points hammered up
    from it. It sits on his hair."""
    brow = s.top - 0.066
    axis = (0.0, s.head_y)
    band = _round_the_head(s, "circlet", ((brow + 0.017, 0.012), (brow + 0.015, 0.019), (brow - 0.013, 0.019), (brow - 0.015, 0.012)), stuff="iron_crude", thick=0.005)
    rim = cloth.ring_at(s.skull, brow + 0.016, axis, 0.0175)
    parts = [band]
    for i, size in ((AHEAD, 0.05), (AHEAD - 5, 0.036), (AHEAD + 5, 0.04), (AHEAD - 10, 0.03), (AHEAD + 10, 0.034), (AHEAD - 16, 0.026), (AHEAD + 15, 0.03)):
        point = _round_trunk(i % 48) @ Matrix.Rotation(math.radians(45), 3, "Y")   # a square stood on its corner: its top half is the point
        parts.append(s.block("circlet_point", rim[i % 48], (size, 0.005, size), "iron_crude", bone="Head", turn=point, bevel=0.3))
    return parts


def apron_butcher(s):
    """The Butcher's apron: a slaughterman's leather from breast to knee over his coat of plates,
    dark with old blood."""
    return _apron(s, "leather_bloodied", top=1.38, hem=0.6, half=7, out=0.024)


def chevron():
    """A chevron, its point up: the Sergeant's old company's charge."""
    axis = (np.arange(256) + 0.5) / 256
    x, y = np.meshgrid(axis, axis)
    line = 0.74 - 1.05 * np.abs(x - 0.5)
    return (y < line) & (y > line - 0.2)


def mail_tabard_sergeant(s):
    """The Sergeant's mail under the tabard of the company he deserted: its blue and white washed
    out by years of weather, its hem dark with the road."""
    linen = s.arms("arms_sergeant", (0.07, 0.15, 0.42), (0.6, 0.58, 0.5), (0.5, 0.36, 0.08), chevron(), (0.3, 0.56, 0.7, 0.94), fade=0.75)
    return s.mail_shirt() + s.tabard(linen) + s.sword_belt()


def hood_crow(s):
    """The Carrion Lord's hood: black wool, its mantle hung with crows' feathers in two rows and a
    crest of them swept back over the crown."""
    hood, mantle = s.hood("wool_black", ease=0.02)
    feather = s.stuff("feather")[0]
    points = np.array([v.co for v in mantle.data.vertices])
    turn = np.arctan2(points[:, 1] - TRUNK[1], points[:, 0] - TRUNK[0])
    quads = []
    for row, (count, start, end, wide, lift) in enumerate(((24, 0.3, 1.32, 0.036, 0.008), (20, -0.04, 0.78, 0.032, 0.016))):
        for k in range(count):
            a = 2 * math.pi * (k + 0.5 * row) / count - math.pi
            near = points[np.abs((turn - a + math.pi) % (2 * math.pi) - math.pi) < 0.09]
            top, hem = Vector(near[near[:, 2].argmax()]), Vector(near[near[:, 2].argmin()])
            out = Vector((math.cos(a), math.sin(a), 0.5)).normalized()
            foot = top.lerp(hem, start) + out * lift
            tip = top.lerp(hem, end) + out * (lift + 0.012)
            quads.append((foot, tip, (tip - foot).cross(out).normalized() * wide))
    ruff = _cards("feather_ruff", quads, feather)
    cloth.weights_from_body(ruff, s.man)
    cloth.follow(ruff, CHEST_BONE, _on_the_chest)
    crest = []
    for k in range(7):
        side = (k - 3) / 3.0
        foot = Vector((0.05 * side, s.head_y - 0.085 + 0.02 * abs(side), s.top + 0.012 - 0.02 * side * side))
        tip = foot + Vector((0.035 * side, 0.2 - 0.04 * abs(side), 0.05 - 0.02 * abs(side)))
        crest.append((foot, tip, Vector((0.028, 0.0, 0.0))))
    plume = _cards("feather_crest", crest, feather)
    cloth.rigid(plume, "Head")
    return [hood, mantle, ruff, plume]


def cloak_reeds(s):
    """The Fen Warden's cloak: fen reeds bound by their heads into a cape over the shoulders and
    three courses down the back, each over the one below as thatch is laid, ragged at every hem."""
    material, across = s.stuff("reeds")
    throat = s.throat()
    cape = cloth.loft("reed_cape", [throat] + s._mantle_rows(throat, reach=0.31), closed=True, straight=True)
    cloth.weights_from_body(cape, s.man)
    cloth.follow(cape, CHEST_BONE, _on_the_chest)
    parts = [cape]
    for course in range(3):
        top = 1.34 - 0.2 * course
        rows = [s.out.ring(z, 0.058 + 0.11 * (top - z), span=(BEHIND - 10, BEHIND + 10)) for z in _steps(top, top - 0.32, 0.04)]
        hung = cloth.loft("reed_course", rows, closed=False)
        cloth.weights_from_body(hung, s.man, hang=HANG, hang_below=0.93, mid_blend=0.035)
        parts.append(hung)
    for part in parts:
        _hung_uv(part, across)
        cloth.dress(part, material)
    return parts


def scarf_long(s):
    """The Quick Knife's scarf: over his nose and mouth as his men wear theirs, its two ends left
    long down his back. Pale: the game dyes it his own colour."""
    high = s.top - 0.148
    bands = [(high, 0.006)] + [(z, 0.012) for z in _steps(high - 0.012, s.chin - 0.012, 0.02)] + [(s.chin - 0.03, 0.008)]
    scarf = _round_the_head(s, "scarf", bands, points=s.jaw)
    back = cloth.ring_at(s.jaw, high - 0.03, (0.0, s.head_y), 0.026)[BEHIND]
    parts = [scarf, s.block("scarf_knot", back, (0.055, 0.04, 0.045), "linen_pale", bone="Head", bevel=0.4)]
    material, metres = s.stuff("linen_pale")
    for k, length in enumerate((0.58, 0.44)):
        at = BEHIND - 2 + 2 * k
        rows = [[Vector((p.x, p.y, z)) for p in s.out.ring(min(z, 1.5), 0.05 + 0.006 * k + 0.02 * max(0.0, z - 1.5) / 0.1, span=(at, at + 2))]
                for z in _steps(back.z, back.z - length, 0.04)]
        end = cloth.loft("scarf_end", rows, closed=False)
        cloth.weights_from_body(end, s.man)
        cloth.follow(end, "Head", lambda p, top=back.z: max(0.0, 1.0 - (top - p.z) / 0.1))
        cloth.thicken(end, 0.004)
        cloth.scale_uv(end, metres)
        cloth.dress(end, material)
        parts.append(end)
    return parts


# ---------------------------------------------------------------------- what the traders wear

def _apron(s, stuff, top=1.36, hem=0.8, half=5, out=0.0):
    """An apron: a panel down the front from the breast to the thigh, tied at the waist. out:
    metres further off the body than over a gown (over a coat of plates)."""
    rows = [s.out.ring(z, out + (0.034 if z > 1.0 else 0.05 + 0.1 * (1.0 - z)), span=(AHEAD - half, AHEAD + half)) for z in _steps(top, hem, 0.04)]
    material, metres = s.stuff(stuff)
    panel = cloth.loft("apron", rows, closed=False)
    cloth.weights_from_body(panel, s.man, hang=HANG, hang_below=0.93, mid_blend=0.035)
    cloth.thicken(panel, 0.004)
    cloth.scale_uv(panel, metres)
    cloth.dress(panel, material)
    ties = s.loft("apron_ties", [s.out.ring(z, 0.036 + out) for z in (1.075, 1.045)], stuff)
    return [panel, ties]


def wimple(s):
    """A goodwife's wimple: linen over the head and round the face, down onto the shoulders."""
    return s.hood("linen_wimple", ease=0.013, oval=True)


def headscarf(s):
    """A pedlar's headscarf: red cloth over the head and shoulders, a saffron band at the brow."""
    brow = s.top - 0.062
    band = _round_the_head(s, "scarf_band", ((brow + 0.014, 0.022), (brow + 0.01, 0.027), (brow - 0.01, 0.027), (brow - 0.014, 0.022)), stuff="linen_saffron")
    return s.hood("linen_scarf", ease=0.015, oval=True) + [band]


def gown_maud(s):
    """A madder-red gown under a linen apron."""
    return s.coat("gown", "linen_maud", 0.012, 0.3, _coat_ease(0.022, 0.07), folds=0.035, smooth=2) + _apron(s, "linen_wimple")


def gown_ysolde(s):
    """A teal gown, a red sash at the waist."""
    return s.coat("gown", "linen_ysolde", 0.012, 0.3, _coat_ease(0.022, 0.07), folds=0.035, smooth=2) + s.belt("linen_scarf", wide=0.035)


def habit(s):
    """A monk's habit: dark wool to the ankle, its cowl lying round the neck, a rope at the waist
    and a wooden cross on the breast."""
    cowl = s.hood("wool_habit", ease=0.02)[1]
    chest = s.out.ring(1.3, 0.05)[AHEAD]
    cross = [s.block("cross_post", chest, (0.016, 0.01, 0.075), "wood", bone=CHEST_BONE),
             s.block("cross_bar", chest + Vector((0.0, 0.0, 0.016)), (0.05, 0.01, 0.016), "wood", bone=CHEST_BONE)]
    return s.coat("habit", "wool_habit", 0.014, 0.16, _coat_ease(0.024, 0.06), folds=0.03, smooth=2) + s.belt("linen_rope", wide=0.011) + [cowl] + cross


def smith_apron(s):
    """A smith's shirt with a leather apron over it."""
    return s.coat("shirt", "linen_shirt", 0.011, 0.66, _coat_ease(0.02, 0.04), folds=0.02, smooth=2) + _apron(s, "leather_jack", top=1.38, hem=0.76)


# ---------------------------------------------------------------------- the legs pieces

def trousers_shoes(s):
    return [s.seat("wool_brown")] + s.trouser_legs("wool_brown", _trouser_ease, bottom=0.16) + [s.boots(top=0.2)]   # down into the shoes


def _leg_wraps(s, heights=(0.37, 0.42, 0.47, 0.52)):
    """Strips of cloth wound round each leg above the boot, holding the trouser close."""
    parts = []
    for sign in (1.0, -1.0):
        leg = cloth.points_of(s.man, s.game, ("thighs", "calves"))
        leg = leg[leg[:, 0] * sign > 0.0]
        for k, z in enumerate(heights):
            tilt = 0.012 * (1 if k % 2 else -1)   # each turn crosses the one below
            rows = [[p + Vector((0.0, 0.0, tilt * math.sin(2 * math.pi * i / 24))) for i, p in enumerate(cloth.ring_at(leg, z + dz, (sign * cloth.LEG_X, cloth.BODY_Y), ease, count=24))]
                    for dz, ease in ((0.02, 0.028), (0.014, 0.034), (-0.014, 0.034), (-0.02, 0.028))]
            parts.append(s.loft("leg_wrap", rows, "linen_shirt", straight=True, side="left" if sign > 0 else "right"))
    return parts


def _close_below_the_knee(z):
    """A trouser leg bound in under wraps: its own fullness above the knee, close to the leg below."""
    return min(_trouser_ease(z), 0.014) if z < 0.54 else _trouser_ease(z)


def leg_wraps(s):
    """A poor man's legs: his trousers bound close from ankle to knee in strips of cloth, low shoes."""
    return [s.seat("wool_brown")] + s.trouser_legs("wool_brown", _close_below_the_knee, bottom=0.16) + [s.boots(top=0.2)] + _leg_wraps(s, heights=(0.24, 0.29, 0.34, 0.39, 0.44, 0.49))


def leather_greaves(s):
    """Hide boiled hard round each shin from the ankle to below the knee, four strips of iron
    riveted down its front, over close hose and boots."""
    parts = [s.seat("wool_brown")] + s.trouser_legs("wool_brown", _legging_ease, bottom=0.14) + [s.boots(top=0.2)]
    material, metres = s.stuff("leather_jack")
    for sign, tag in ((1.0, "l"), (-1.0, "r")):
        leg = cloth.points_of(s.man, s.game, ("thighs", "calves"))
        leg = leg[leg[:, 0] * sign > 0.0]
        axis = (sign * cloth.LEG_X, cloth.BODY_Y)
        rows = [cloth.ring_at(leg, z, axis, ease, count=24) for z, ease in ((0.47, 0.03), (0.462, 0.036), (0.4, 0.036), (0.3, 0.034), (0.208, 0.034), (0.2, 0.028))]
        greave = cloth.loft("leather_greave", rows, closed=True, straight=True)
        cloth.rigid(greave, "calf_" + tag)
        cloth.thicken(greave, 0.004)
        cloth.scale_uv(greave, metres)
        cloth.dress(greave, material)
        parts.append(greave)
        high, low = cloth.ring_at(leg, 0.445, axis, 0.04, count=24), cloth.ring_at(leg, 0.225, axis, 0.038, count=24)
        for i in (16, 17, 18, 19):   # the four directions nearest straight ahead
            lean = (high[i] - low[i]).normalized()
            turn = Vector((0, 0, 1)).rotation_difference(lean).to_matrix() @ Matrix.Rotation(2 * math.pi * (i + 0.5) / 24 - 1.5 * math.pi, 3, "Z")
            parts.append(s.block("greave_splint", (high[i] + low[i]) / 2.0, (0.013, 0.005, (high[i] - low[i]).length), "black_steel", bone="calf_" + tag, turn=turn, bevel=0.3))
    return parts


def hose_boots(s):
    return [s.seat("wool_stripe")] + s.trouser_legs("wool_stripe", _trouser_ease) + [s.boots()] + _leg_wraps(s)


def padded_chausses(s):
    return [s.seat("wool_brown")] + s.trouser_legs("quilt_linen", _legging_ease) + [s.boots()]


def mail_chausses(s):
    mail = s.shell("mail_legs", lambda region, c: region in ("thighs", "calves", "feet"), 0.01, "mail")
    cloth.shoe(mail, 0.1)
    return [s.seat("wool_brown"), mail]


def plate_greaves(s):
    """Steel on the shins and feet, a cop at each knee, mail on the thighs."""
    mail = s.shell("mail_thighs", lambda region, c: region == "thighs" or (region == "calves" and c.z > 0.5), 0.009, "mail")
    steel = s.shell("greaves", lambda region, c: region == "feet" or (region == "calves" and c.z <= 0.5), 0.016, "steel", smooth=3)
    cloth.shoe(steel, 0.1)
    return [s.seat("wool_brown"), mail, steel] + s.knee_cops()


# name -> (slot, how to make it)
PIECES = {
    "coif_padded": ("head", coif_padded),
    "kettle_coif": ("head", kettle_coif),
    "nasal_helm": ("head", nasal_helm),
    "bascinet": ("head", bascinet),
    "great_helm": ("head", great_helm),
    "turban_helm": ("head", turban_helm),
    "tunic_plain": ("body", _tunic("linen_undyed")),
    "tunic_host": ("body", _tunic("linen_host")),
    "tunic_order": ("body", _tunic("linen_order")),
    "tunic_mamluk": ("body", _tunic("linen_mamluk")),
    "gambeson": ("body", gambeson),
    "leather_jack": ("body", leather_jack),
    "mail_plain": ("body", mail_plain),
    "mail_tabard_duke": ("body", mail_tabard_duke),
    "mail_surcoat_order": ("body", mail_surcoat_order),
    "brigandine": ("body", brigandine),
    "lamellar_coat": ("body", lamellar_coat),
    "plate_harness": ("body", plate_harness),
    "trousers_shoes": ("legs", trousers_shoes),
    "hose_boots": ("legs", hose_boots),
    "padded_chausses": ("legs", padded_chausses),
    "mail_chausses": ("legs", mail_chausses),
    "plate_greaves": ("legs", plate_greaves),
    "gambeson_order": ("body", gambeson_order),
    "brigandine_order": ("body", brigandine_order),
    "turban": ("head", turban),
    "mark_hood": ("head", mark_hood),
    "mark_band": ("head", mark_band),
    "mark_cap": ("head", mark_cap),
    "mark_scarf": ("head", mark_scarf),
    "wimple": ("head", wimple),
    "headscarf": ("head", headscarf),
    "gown_maud": ("body", gown_maud),
    "gown_ysolde": ("body", gown_ysolde),
    "habit": ("body", habit),
    "smith_apron": ("body", smith_apron),
    "mail_coif": ("head", mail_coif),
    "skull_cap": ("head", skull_cap),
    "straw_hat": ("head", straw_hat),
    "wool_hood": ("head", wool_hood),
    "barbute": ("head", barbute),
    "kaftan": ("body", kaftan),
    "padded_jack": ("body", padded_jack),
    "breastplate": ("body", breastplate),
    "leg_wraps": ("legs", leg_wraps),
    "leather_greaves": ("legs", leather_greaves),
    "circlet_crude": ("head", circlet_crude),
    "apron_butcher": ("apron", apron_butcher),
    "mail_tabard_sergeant": ("body", mail_tabard_sergeant),
    "hood_crow": ("head", hood_crow),
    "cloak_reeds": ("cloak", cloak_reeds),
    "scarf_long": ("head", scarf_long),
    "sash": ("sash", sash),
    "rope_bonds": ("bonds", rope_bonds),
}
# The road is on his boots and his hem: (colour, none above, most below, how much).
DIRT = {"head": None, "body": (MUD, 0.98, 0.52, 0.85), "legs": (MUD, 0.62, 0.05, 0.8), "cloak": (MUD, 0.9, 0.5, 0.6)}


def main(out_dir, only):
    game, man, _face, _hair = body_forge.fitted_man()
    smith = Smith(man, game)
    armature = game.build_armature(bpy)
    for name, (slot, make) in PIECES.items():
        if only and name not in only:
            continue
        piece = cloth.joined(make(smith), name)
        cloth.shade(piece, [piece, man], mud=DIRT.get(slot))
        body_forge.skin_to_game(piece, armature)
        print("FORGE %s (%s): %d vertices, %d faces" % (name, slot, len(piece.data.vertices), len(piece.data.polygons)))
        body_forge.export([piece], armature, os.path.join(out_dir, name + ".glb"))
        bpy.data.objects.remove(piece)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    main(args[0], set(",".join(args[1:]).split(",")) - {""})
