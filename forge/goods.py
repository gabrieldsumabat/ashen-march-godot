"""Forges what is kept, carried and camped with: chests, coffers, sacks, racks and the other
things a raid is searched for; tents, stalls, hay, a gallows, a wayside cross; fires, braziers and
the lantern post that marks a way out. In the houses' own timber, stone and iron, with canvas,
leather, bone and rope besides.

Run: blender --background --python forge/goods.py -- assets/world [name,name]
Writes assets/world/<name>.gltf and .bin beside the houses, sharing assets/world/tex with them.
Blender axes: x along the thing, its front toward -y, z up.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house

SMOOTH = ("sack", "hay", "mound", "bone", "round", "rope", "canvas", "bark", "lump", "char", "wrought", "ash")   # shaded round, not flat


# ---------------------------------------------------------------------- materials

def materials():
    """The houses' materials, and those only goods are made of. A second name for a material
    (round for timber) is the same stuff gathered apart, so that it can be shaded round."""
    stuff = house.materials()
    linen = house._photo("rough_linen_disp.jpg").mean(axis=-1)
    weave = house._image("weave_n", house._relief(linen, 0.8), "Non-Color")

    def cloth(name, rgb, metres=0.6):
        return house._material(name, house._image(name, house._toned("rough_linen_diff.jpg", rgb, 1.2)), weave, 1.0), metres

    stuff["canvas"] = cloth("canvas", (0.5, 0.45, 0.35), 0.9)
    stuff["sack"] = cloth("sack", (0.46, 0.39, 0.27), 0.5)
    stuff["rope"] = cloth("rope", (0.42, 0.35, 0.22), 0.15)
    stuff["red"] = cloth("red", (0.4, 0.09, 0.07))
    stuff["leather"] = (house._material("leather", house._image("leather", house._photo("brown_leather_diff.jpg") * 0.75),
                                        house._image("leather_n", house._relief(house._photo("brown_leather_disp.jpg").mean(axis=-1), 3.0), "Non-Color"), 0.7), 0.6)
    stuff["bone"] = (house._material("bone", house._image("bone", house._toned("clay_plaster_diff.jpg", (0.74, 0.7, 0.58), 0.8)), None, 0.8), 0.5)
    stuff["parchment"] = (house._material("parchment", house._image("parchment", house._toned("clay_plaster_diff.jpg", (0.8, 0.74, 0.56), 0.5)), None, 0.9), 0.5)
    stuff["char"] = (house._material("char", house._image("char", house._toned("weathered_planks_diff.jpg", (0.075, 0.066, 0.06), 1.8)), None, 0.95), 0.7)
    stuff["ash"] = (house._material("ash", house._image("ash", house._toned("dirt_diff.jpg", (0.2, 0.19, 0.18), 1.2)), None, 1.0), 1.0)
    stuff["brass"] = (house._material("brass", house._image("brass", house._toned("rust_coarse_01_diff.jpg", (0.55, 0.4, 0.14), 0.35)), None, 0.45, 0.9), 0.5)
    stuff["bark"] = (house._material("logbark", house._image("logbark", house._photo("pine_bark_diff.jpg") * 0.7),
                                     house._image("logbark_n", house._photo("pine_bark_nor.jpg"), "Non-Color"), 1.0), 0.8)
    stuff["herb"] = (house._material("herb", house._image("herb", house._toned("leafy_grass_diff.jpg", (0.2, 0.3, 0.1), 1.3)), None, 1.0), 0.4)
    stuff["hay"] = (stuff["thatch"][0], 1.4)
    stuff["mound"] = stuff["earth"]
    stuff["round"] = stuff["timber"]
    stuff["lump"] = stuff["stone"]
    stuff["wrought"] = stuff["iron"]
    return stuff


def weathering():
    """stuff -> a tint for a point: every kind of thing a little darker where it meets the wet
    ground, and blotched, so no two faces of one picture look alike."""
    def worn(depth, mottle):
        def tint(p):
            damp = max(0.0, 1.0 - p.z / 0.3)
            light = 0.96 - depth * damp + mottle * noise.noise(p * 2.3) + 0.5 * mottle * noise.noise(p * 9.0)
            return (light, light * (1.0 - 0.03 * damp), light * (1.0 - 0.08 * damp))
        return tint

    out = {name: worn(0.22, 0.07) for name in ("planks", "timber", "round", "canvas", "sack", "stone", "blocks", "lump", "hay", "red", "leather", "bark")}
    out["canvas"] = worn(0.34, 0.2)
    out["sack"] = worn(0.3, 0.16)
    out["char"] = worn(0.0, 0.3)
    out["iron"] = worn(0.1, 0.12)
    out["bone"] = worn(0.25, 0.1)
    return out


# ---------------------------------------------------------------------- shapes

def turned(b, stuff, profile, centre=(0.0, 0.0, 0.0), sides=12, turn=None, squash=(1.0, 1.0), lump=0.0, caps=True):
    """A form turned about its own upright: profile is (radius, height) from its foot to its
    top. turn: a rotation that lays it over; squash: its width along x and y; lump: how far
    each point strays, as a share of its radius."""
    bm, uv = b._into(stuff)
    tile = b.stuff[stuff][1]
    turn = (turn or Matrix.Identity(3)).to_3x3()
    centre = Vector(centre)
    rings = []
    for r, z in profile:
        ring = []
        for k in range(sides):
            about = math.tau * k / sides
            out = r * (1.0 + b.rng.uniform(-lump, lump))
            ring.append(bm.verts.new(centre + turn @ Vector((out * math.cos(about) * squash[0], out * math.sin(about) * squash[1], z + out * b.rng.uniform(-lump, lump) * 0.5))))
        rings.append(ring)
    girth = math.tau * max(r for r, _ in profile) * max(squash)
    gone = [0.0]
    for (r0, z0), (r1, z1) in zip(profile, profile[1:]):
        gone.append(gone[-1] + math.hypot(r1 - r0, z1 - z0))
    shift = b.rng.random()
    for i in range(len(rings) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            face = bm.faces.new((rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]))
            for loop, (u, v) in zip(face.loops, ((k, gone[i]), (k + 1, gone[i]), (k + 1, gone[i + 1]), (k, gone[i + 1]))):
                loop[uv].uv = (u / sides * girth / tile + shift, v / tile + shift)
    if caps:
        for ring, (r, _) in ((rings[0][::-1], profile[0]), (rings[-1], profile[-1])):
            if r > 0.004:
                face = bm.faces.new(ring)
                for loop, k in zip(face.loops, range(sides)):
                    about = math.tau * k / sides
                    loop[uv].uv = (r * math.cos(about) / tile + shift, r * math.sin(about) / tile)


def pole(b, stuff, a, c, r0, r1=None, sides=8, lump=0.0):
    """A round length from a to c, r0 thick at a and r1 at c."""
    a, c = Vector(a), Vector(c)
    lay = Vector((0.0, 0.0, 1.0)).rotation_difference((c - a).normalized()).to_matrix()
    turned(b, stuff, [(r0, 0.0), (r0 if r1 is None else r1, (c - a).length)], a, sides, lay, lump=lump)


def sheet(b, stuff, rows):
    """Cloth through rows of points, each row as long as the last."""
    bm, uv = b._into(stuff)
    tile = b.stuff[stuff][1]
    verts = [[bm.verts.new(Vector(p)) for p in row] for row in rows]
    down = [0.0]
    for upper, lower in zip(rows, rows[1:]):
        down.append(down[-1] + (Vector(lower[0]) - Vector(upper[0])).length)
    for i in range(len(rows) - 1):
        along = 0.0
        for k in range(len(rows[i]) - 1):
            step = (Vector(rows[i][k + 1]) - Vector(rows[i][k])).length
            face = bm.faces.new((verts[i][k], verts[i][k + 1], verts[i + 1][k + 1], verts[i + 1][k]))
            for loop, (u, v) in zip(face.loops, ((along, down[i]), (along + step, down[i]), (along + step, down[i + 1]), (along, down[i + 1]))):
                loop[uv].uv = (u / tile, v / tile)
            along += step


def rot(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 3, axis)


def _straps(b, xs, deep, tall, z0=0.0, proud=0.012):
    """Iron straps round a box at each x: up its front, over, and down its back."""
    for x in xs:
        b.box("iron", (0.05, deep + 2 * proud, tall + proud), (x, 0.0, z0 + (tall + proud) / 2.0))


# ---------------------------------------------------------------------- things searched

def chest(b):
    """A plank chest on low feet, its lid of staves bowed over, bound in iron, a lock at its front."""
    long, deep, tall = 0.9, 0.5, 0.4
    b.box("planks", (long, deep, tall), (0, 0, 0.05 + tall / 2.0), grain=0, rough=0.3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("timber", (0.08, 0.08, 0.07), (sx * (long / 2 - 0.05), sy * (deep / 2 - 0.05), 0.035))
    staves = 7
    for k in range(staves):   # the lid, a low arch from front to back
        about = math.pi * (k + 0.5) / staves
        y = -math.cos(about) * (deep / 2.0)
        z = 0.45 + math.sin(about) * 0.15
        b.box("planks", (long + 0.03, deep * math.pi / 2.0 / staves + 0.035, 0.03), (0, y, z), rot("X", -math.degrees(about) + 90.0), grain=0)
    for side in (-1, 1):   # the lid's ends
        b.box("planks", (0.03, deep - 0.04, 0.1), (side * (long / 2.0), 0, 0.49), grain=1)
        b.box("planks", (0.03, deep * 0.6, 0.07), (side * (long / 2.0), 0, 0.56), grain=1)
    for x in (-0.3, 0.3):
        b.box("iron", (0.05, deep + 0.024, tall + 0.02), (x, 0.0, 0.05 + tall / 2.0))
        for k in range(staves):
            about = math.pi * (k + 0.5) / staves
            b.box("iron", (0.05, deep * math.pi / 2.0 / staves + 0.04, 0.012), (x, -math.cos(about) * (deep / 2.0 + 0.016), 0.45 + math.sin(about) * 0.166),
                  rot("X", -math.degrees(about) + 90.0))
    b.box("iron", (0.1, 0.02, 0.13), (0, -deep / 2.0 - 0.01, 0.36))
    b.box("iron", (0.05, 0.03, 0.09), (0, -deep / 2.0 - 0.02, 0.44))
    for side in (-1, 1):
        b.box("iron", (0.02, 0.14, 0.02), (side * (long / 2.0 + 0.025), 0, 0.33))


def coffer(b):
    """A strongbox: dark oak close-bound in iron both ways, studded, a hasp and a great lock."""
    long, deep, tall = 0.72, 0.46, 0.4
    b.box("timber", (long, deep, tall), (0, 0, tall / 2.0), grain=0)
    b.box("timber", (long + 0.04, deep + 0.04, 0.07), (0, 0, tall + 0.035), grain=0)
    for x in (-0.27, -0.09, 0.09, 0.27):
        b.box("iron", (0.045, deep + 0.065, tall + 0.085), (x, 0, (tall + 0.085) / 2.0))
    for z in (0.07, 0.3):
        b.box("iron", (long + 0.025, deep + 0.025, 0.04), (0, 0, z))
    b.box("iron", (long + 0.065, deep + 0.065, 0.025), (0, 0, tall + 0.005))
    for x in (-0.27, -0.09, 0.09, 0.27):
        for z in (0.07, 0.3):
            turned(b, "iron", [(0.018, 0.0), (0.012, 0.012), (0.004, 0.018)], (x, -deep / 2.0 - 0.03, z), 6, rot("X", 90.0))
    b.box("iron", (0.07, 0.02, 0.2), (0, -deep / 2.0 - 0.04, 0.36))
    b.box("iron", (0.13, 0.05, 0.12), (0, -deep / 2.0 - 0.05, 0.22))
    for side in (-1, 1):
        b.box("iron", (0.025, 0.16, 0.025), (side * (long / 2.0 + 0.04), 0, 0.26))


def armoury(b):
    """A long arms chest, its lid thrown back against the wall and spear shafts standing in it."""
    long, deep, tall = 1.5, 0.5, 0.42
    b.box("planks", (long, deep, 0.04), (0, 0, 0.06), grain=0)
    for side in (-1, 1):
        b.box("planks", (long, 0.035, tall), (0, side * (deep / 2.0 - 0.018), 0.04 + tall / 2.0), grain=0, rough=0.3)
        b.box("planks", (0.035, deep, tall), (side * (long / 2.0 - 0.018), 0, 0.04 + tall / 2.0), grain=1)
    b.box("planks", (long + 0.04, 0.04, deep), (0, deep / 2.0 + 0.05, 0.04 + tall + deep / 2.0 - 0.06), rot("X", -12.0), grain=0)
    for x in (-0.6, 0.0, 0.6):
        b.box("iron", (0.05, deep + 0.02, tall), (x, 0, 0.04 + tall / 2.0))
        b.box("iron", (0.05, 0.05, deep), (x, deep / 2.0 + 0.045, 0.04 + tall + deep / 2.0 - 0.06), rot("X", -12.0))
    for x, lean in ((-0.45, 8.0), (-0.2, 12.0), (0.25, 6.0)):
        pole(b, "round", (x, -0.05, 0.1), (x + 0.05, 0.3 + lean * 0.01, 1.5 + lean * 0.02), 0.017, sides=6)
    b.box("iron", (0.3, 0.2, 0.04), (0.4, -0.05, 0.3), rot("Y", 10.0))
    for sx in (-1, 1):
        b.box("timber", (0.09, deep, 0.05), (sx * 0.6, 0, 0.025), grain=1)


def toolbox(b):
    """An open tote of boards with a round bar to carry it by, a hammer and irons in it."""
    b.box("planks", (0.72, 0.34, 0.03), (0, 0, 0.015), grain=0)
    for side in (-1, 1):
        b.box("planks", (0.72, 0.025, 0.2), (0, side * 0.16, 0.11), grain=0, rough=0.5)
        b.box("planks", (0.03, 0.34, 0.4), (side * 0.345, 0, 0.2), grain=2)
    pole(b, "round", (-0.36, 0, 0.36), (0.36, 0, 0.36), 0.02)
    pole(b, "round", (-0.25, 0.04, 0.06), (0.12, -0.05, 0.1), 0.016, sides=6)   # the hammer
    b.box("iron", (0.05, 0.13, 0.05), (0.14, -0.055, 0.1), rot("Z", 15.0))
    b.box("iron", (0.4, 0.02, 0.015), (-0.02, 0.1, 0.05), rot("Z", -6.0))   # tongs and a file
    b.box("iron", (0.4, 0.02, 0.015), (-0.02, 0.085, 0.065), rot("Z", 4.0))
    b.box("iron", (0.3, 0.03, 0.008), (0.05, -0.11, 0.04), rot("Z", 3.0))


def _sack(b, at, girth, tall, lean=None, stuff="sack"):
    lay = lean or Matrix.Identity(3)
    turned(b, stuff, [(girth * 0.55, 0.0), (girth * 0.95, tall * 0.16), (girth, tall * 0.42), (girth * 0.82, tall * 0.7),
                      (girth * 0.3, tall * 0.88), (girth * 0.18, tall * 0.92), (girth * 0.34, tall * 1.04)], at, 16, lay, lump=0.05)
    turned(b, "rope", [(girth * 0.21, 0.0), (girth * 0.21, 0.03)], Vector(at) + lay @ Vector((0, 0, tall * 0.895)), 8, lay)


def sack(b):
    """Two sacks of grain: one stood up and tied at the neck, one slumped against it."""
    _sack(b, (-0.08, 0.0, 0.0), 0.3, 0.72)
    _sack(b, (0.2, -0.12, 0.2), 0.26, 0.66, rot("Z", 25.0) @ rot("Y", 82.0))


def rack(b):
    """A rack for arms: two posts on feet, two rails notched for shafts, spears and a bill stood in it."""
    for side in (-1, 1):
        b.box("timber", (0.09, 0.09, 1.35), (side * 0.62, 0, 0.675), grain=2, rough=0.6)
        b.box("timber", (0.09, 0.6, 0.08), (side * 0.62, 0, 0.04), grain=1)
        for way in (-1, 1):
            b.box("timber", (0.05, 0.36, 0.05), (side * 0.62, way * 0.15, 0.2), rot("X", way * 50.0), grain=1)
    b.box("planks", (1.33, 0.12, 0.05), (0, 0, 1.18), grain=0)
    b.box("planks", (1.33, 0.16, 0.05), (0, -0.02, 0.22), grain=0)
    for x, tall, head in ((-0.42, 1.95, "spear"), (-0.14, 1.8, "bill"), (0.14, 2.0, "spear"), (0.42, 1.5, None)):
        foot = Vector((x, -0.1, 0.25))
        top = Vector((x + 0.02, 0.1, tall))
        pole(b, "round", foot, top, 0.016, sides=6)
        if head == "spear":
            turned(b, "iron", [(0.02, 0.0), (0.016, 0.08), (0.03, 0.12), (0.004, 0.34)], top, 4, Vector((0, 0, 1)).rotation_difference((top - foot).normalized()).to_matrix(), squash=(1.0, 0.35))
        elif head == "bill":
            b.box("iron", (0.012, 0.09, 0.3), top + Vector((0, 0, 0.1)))
            b.box("iron", (0.012, 0.16, 0.05), top + Vector((0, -0.08, 0.22)), rot("X", 35.0))


def desk(b):
    """A clerk's desk: a sloped board on four legs with a ledge, a roll and a sheet of parchment,
    an inkpot and a candle."""
    for sx in (-1, 1):
        for sy, tall in ((-1, 0.74), (1, 0.9)):
            b.box("timber", (0.06, 0.06, tall), (sx * 0.44, sy * 0.24, tall / 2.0), grain=2, rough=0.6)
        b.box("planks", (0.03, 0.5, 0.28), (sx * 0.46, 0, 0.66), grain=1)
        b.box("timber", (0.045, 0.5, 0.045), (sx * 0.44, 0, 0.14), grain=1)
    slope = rot("X", 17.0)
    b.box("planks", (1.02, 0.62, 0.035), (0, 0, 0.84), slope, grain=0, rough=0.3)
    b.box("planks", (1.02, 0.03, 0.05), (0, -0.3, 0.775), slope, grain=0)
    b.box("planks", (0.94, 0.03, 0.26), (0, 0.25, 0.64), grain=0)
    b.box("planks", (0.94, 0.5, 0.03), (0, 0, 0.5), grain=0)
    b.box("parchment", (0.3, 0.22, 0.004), (0.1, -0.05, 0.846), slope @ rot("Z", 8.0))
    turned(b, "parchment", [(0.025, 0.0), (0.025, 0.26)], (-0.36, -0.2, 0.83), 8, rot("Y", 90.0))
    turned(b, "iron", [(0.03, 0.0), (0.035, 0.03), (0.02, 0.05)], (0.36, 0.2, 0.925), 8)
    turned(b, "bone", [(0.014, 0.0), (0.014, 0.12)], (-0.38, 0.22, 0.93), 6)
    b.box("planks", (0.4, 0.3, 0.03), (0.0, 0.62, 0.45), grain=0, rough=1.5)   # his stool
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("timber", (0.04, 0.04, 0.44), (sx * 0.15, 0.62 + sy * 0.1, 0.22), rot("Y", sx * -6.0), grain=2)


def medchest(b):
    """A leech's box of pale wood with a red cross on its lid and front, a roll of linen on it."""
    b.box("planks", (0.7, 0.42, 0.36), (0, 0, 0.18), grain=0, rough=0.3)
    b.box("planks", (0.74, 0.46, 0.05), (0, 0, 0.385), grain=0)
    for x in (-0.24, 0.24):
        b.box("leather", (0.05, 0.47, 0.42), (x, 0, 0.21))
    b.box("red", (0.2, 0.004, 0.06), (0, -0.212, 0.2))
    b.box("red", (0.06, 0.004, 0.2), (0, -0.212, 0.2))
    b.box("red", (0.2, 0.06, 0.004), (0, 0, 0.412))
    b.box("red", (0.06, 0.2, 0.004), (0, 0, 0.412))
    turned(b, "bone", [(0.035, 0.0), (0.035, 0.16)], (0.15, 0.1, 0.445), 8, rot("Z", 30.0) @ rot("Y", 90.0))
    b.box("iron", (0.07, 0.015, 0.07), (0, -0.215, 0.33))


def altar(b):
    """An altar of dressed stone under a red cloth that hangs before and behind, two brass
    candlesticks and a brass cross on it."""
    b.box("blocks", (1.5, 0.66, 0.9), (0, 0, 0.45))
    b.box("blocks", (1.66, 0.8, 0.09), (0, 0, 0.045))
    b.box("blocks", (1.62, 0.78, 0.08), (0, 0, 0.94))
    rows = []
    for y, z in ((-0.4, 0.5), (-0.405, 0.99), (0.0, 0.995), (0.405, 0.99), (0.4, 0.62)):
        rows.append([(x, y - (0.012 * math.sin(x * 9.0) if z < 0.9 else 0.0), z) for x in [-0.56 + 1.12 * k / 8 for k in range(9)]])
    sheet(b, "red", rows)
    for x in (-0.42, 0.42):
        turned(b, "brass", [(0.06, 0.0), (0.05, 0.02), (0.015, 0.04), (0.02, 0.12), (0.012, 0.2), (0.04, 0.22), (0.035, 0.235)], (x, 0.05, 0.995), 8)
        turned(b, "bone", [(0.014, 0.0), (0.014, 0.16)], (x, 0.05, 1.23), 6)
    turned(b, "brass", [(0.07, 0.0), (0.05, 0.03), (0.02, 0.05)], (0, 0.1, 0.995), 8)
    b.box("brass", (0.035, 0.02, 0.4), (0, 0.1, 1.24))
    b.box("brass", (0.22, 0.02, 0.035), (0, 0.1, 1.32))


def cache(b):
    """Something buried in a hurry: a low heap of turned earth, a board over the hole, a stone on it."""
    turned(b, "mound", [(0.72, -0.02), (0.6, 0.06), (0.42, 0.13), (0.2, 0.17), (0.02, 0.18)], (0, 0, 0), 12, squash=(1.15, 0.9), lump=0.1)
    b.box("planks", (0.5, 0.2, 0.03), (0.22, -0.2, 0.12), rot("Z", 30.0) @ rot("X", -14.0), grain=0, rough=3.0)
    b.box("planks", (0.42, 0.18, 0.03), (0.34, -0.02, 0.13), rot("Z", 38.0) @ rot("X", -9.0), grain=0, rough=3.0)
    turned(b, "lump", [(0.09, 0.0), (0.13, 0.05), (0.08, 0.11), (0.02, 0.13)], (-0.22, 0.2, 0.1), 7, lump=0.15)
    pole(b, "round", (-0.5, -0.35, 0.0), (-0.35, -0.25, 0.75), 0.018, sides=6)   # the spade's shaft, stuck in beside it
    b.box("iron", (0.16, 0.012, 0.2), (-0.52, -0.36, 0.06), rot("Z", 33.0) @ rot("X", 12.0))


def satchel(b):
    """A courier's satchel, its flap open and its strap trailing, a sealed letter fallen from it."""
    turned(b, "leather", [(0.1, 0.0), (0.17, 0.03), (0.18, 0.12), (0.15, 0.2), (0.06, 0.24)], (0, 0, 0), 10, squash=(1.2, 0.75), lump=0.05)
    sheet(b, "leather", [[(-0.19, 0.02, 0.23), (0.19, 0.02, 0.23)], [(-0.2, -0.16, 0.2), (0.2, -0.16, 0.2)], [(-0.2, -0.3, 0.03), (0.2, -0.3, 0.03)]])
    for k in range(7):
        about = k * 0.5
        b.box("leather", (0.2, 0.035, 0.008), (0.3 + 0.16 * k * math.cos(about * 0.3), 0.1 + 0.07 * math.sin(about * 2.0), 0.012), rot("Z", 20.0 * math.sin(about * 2.0)))
    b.box("parchment", (0.16, 0.1, 0.006), (-0.1, -0.42, 0.01), rot("Z", 25.0))
    turned(b, "red", [(0.018, 0.0), (0.015, 0.008)], (-0.1, -0.42, 0.013), 7)


def remains(b):
    """What is left of a man the crows and a winter have had: a skull, ribs standing from the
    dirt, long bones lying, rags of what he wore."""
    sheet(b, "sack", [[(-0.3, -0.5, 0.012), (0.05, -0.55, 0.03), (0.32, -0.45, 0.012)], [(-0.34, 0.0, 0.015), (0.0, 0.02, 0.06), (0.3, 0.05, 0.012)],
                      [(-0.25, 0.4, 0.012), (0.04, 0.45, 0.03), (0.27, 0.36, 0.012)]])
    skull = rot("Z", 25.0) @ rot("X", -70.0)
    turned(b, "bone", [(0.03, 0.0), (0.075, 0.03), (0.092, 0.09), (0.08, 0.16), (0.04, 0.2), (0.005, 0.21)], (0.03, 0.58, 0.065), 10, skull, squash=(0.85, 1.0))
    b.box("bone", (0.09, 0.07, 0.035), (0.045, 0.52, 0.03), rot("Z", 25.0))
    spine = [(0.0, 0.42 - 0.085 * k, 0.03) for k in range(9)]
    for k, p in enumerate(spine):
        b.box("bone", (0.04, 0.05, 0.035), p, rot("Z", b.rng.uniform(-8, 8)))
        if 1 <= k <= 5:
            for side in (-1, 1):   # each rib an arc of three short lengths, standing out of the dirt
                reach = 0.17 - 0.012 * abs(k - 3)
                pts = [Vector(p), Vector((side * reach * 0.6, p[1], 0.11)), Vector((side * reach, p[1] - 0.02, 0.08)), Vector((side * reach * 0.95, p[1] - 0.03, 0.0))]
                for a, c in zip(pts, pts[1:]):
                    pole(b, "bone", a, c, 0.009, sides=5)
    b.box("bone", (0.26, 0.11, 0.05), (0.0, -0.36, 0.03), rot("Z", 5.0))   # the hips
    for a, c in (((-0.1, -0.4, 0.03), (-0.2, -0.82, 0.025)), ((-0.2, -0.84, 0.025), (-0.16, -1.24, 0.02)), ((0.1, -0.4, 0.03), (0.3, -0.78, 0.025)),
                 ((0.31, -0.8, 0.025), (0.5, -1.12, 0.02)), ((-0.2, 0.34, 0.03), (-0.42, 0.1, 0.02)), ((0.2, 0.34, 0.03), (0.36, 0.62, 0.02))):
        pole(b, "bone", a, c, 0.017, 0.014, sides=6)
        for end in (a, c):
            turned(b, "bone", [(0.01, -0.02), (0.024, 0.0), (0.01, 0.02)], end, 6)


def woodpile(b):
    """Split logs stacked between two stakes, their cut ends pale, an axe left in the block beside."""
    rows = ((0.11, 5), (0.3, 4), (0.48, 3))
    for z, count in rows:
        for k in range(count):
            y = (k - (count - 1) / 2.0) * 0.21 + b.rng.uniform(-0.01, 0.01)
            r = b.rng.uniform(0.085, 0.105)
            long = b.rng.uniform(1.0, 1.15)
            turned(b, "bark", [(r, 0.0), (r, long)], (-long / 2.0 + b.rng.uniform(-0.03, 0.03), y, z), 8, rot("Y", 90.0), lump=0.05, caps=False)
            for end in (-long / 2.0, long / 2.0):
                turned(b, "planks", [(r * 0.97, 0.0), (r * 0.97, 0.004)], (end - 0.002, y, z), 8, rot("Y", 90.0))
    for side in (-1, 1):
        for x in (-0.35, 0.35):
            pole(b, "round", (x, side * 0.56, 0.0), (x, side * 0.6, 0.75), 0.03, sides=6)
    turned(b, "bark", [(0.2, 0.0), (0.19, 0.4)], (0.1, -1.0, 0.0), 9, lump=0.04, caps=False)   # the chopping block
    turned(b, "planks", [(0.19, 0.0), (0.19, 0.004)], (0.1, -1.0, 0.398), 9)
    pole(b, "round", (0.1, -1.0, 0.42), (0.42, -1.15, 0.95), 0.016, sides=6)
    b.box("iron", (0.18, 0.02, 0.1), (0.13, -1.01, 0.44), rot("Z", -25.0) @ rot("Y", -60.0))


def herbs(b):
    """A bed someone kept: turned earth edged with stones, set with low plants, some in flower."""
    turned(b, "mound", [(0.62, -0.02), (0.56, 0.05), (0.3, 0.085), (0.02, 0.09)], (0, 0, 0), 12, lump=0.06)
    for k in range(11):
        about = math.tau * k / 11 + b.rng.uniform(-0.1, 0.1)
        turned(b, "lump", [(0.05, 0.0), (0.08, 0.03), (0.05, 0.08), (0.01, 0.09)], (0.62 * math.cos(about), 0.62 * math.sin(about), 0.0), 6, lump=0.2)
    for k in range(16):
        about = k * 2.4
        out = 0.1 + 0.42 * ((k * 0.618) % 1.0)
        at = Vector((out * math.cos(about), out * math.sin(about), 0.06))
        tall = b.rng.uniform(0.16, 0.3)
        for leaf in range(5):
            lean = rot("Z", leaf * 72.0 + b.rng.uniform(-20, 20)) @ rot("X", b.rng.uniform(18, 42))
            tip = at + lean @ Vector((0, 0, tall))
            mid = at + lean @ Vector((0, 0, tall * 0.5)) + Vector((0, 0, 0.02))
            side = lean @ Vector((0.022, 0, 0))
            sheet(b, "herb", [[at - side * 0.3, at + side * 0.3], [mid - side, mid + side], [tip - side * 0.1, tip + side * 0.1]])
        if k % 3 == 0:
            pole(b, "herb", at, at + Vector((0, 0, tall + 0.08)), 0.004, sides=4)
            turned(b, "bone", [(0.004, 0.0), (0.022, 0.012), (0.004, 0.024)], at + Vector((0, 0, tall + 0.075)), 6)


# ---------------------------------------------------------------------- things that stand about

def gallows(b):
    """A gallows on a low scaffold: a post, a beam braced to it, a rope and its noose, steps up."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("timber", (0.14, 0.14, 0.6), (sx * 1.0, sy * 0.7, 0.3), grain=2, rough=1.0)
        b.box("timber", (0.1, 1.5, 0.12), (sx * 1.0, 0, 0.5), grain=1)
    for k in range(8):
        b.box("planks", (0.27, 1.62, 0.045), (-0.98 + 0.28 * k, 0, 0.6), grain=1, rough=0.6)
    for k in range(2):
        b.box("planks", (0.7, 0.26, 0.04), (0.2, -0.95 - 0.27 * k, 0.4 - 0.2 * k), grain=0, rough=1.0)
        b.box("timber", (0.06, 0.26, 0.2 * (2 - k)), (0.5, -0.95 - 0.27 * k, 0.1 * (2 - k)), grain=2)
        b.box("timber", (0.06, 0.26, 0.2 * (2 - k)), (-0.1, -0.95 - 0.27 * k, 0.1 * (2 - k)), grain=2)
    b.box("timber", (0.17, 0.17, 3.4), (-0.85, 0, 1.7), grain=2, rough=0.5)
    b.box("timber", (1.9, 0.15, 0.15), (0.0, 0, 3.32), grain=0)
    b.box("timber", (0.1, 0.1, 1.05), (-0.5, 0, 2.95), rot("Y", 45.0), grain=2)
    pole(b, "rope", (0.6, 0, 3.25), (0.6, 0, 2.5), 0.014, sides=6)
    turned(b, "rope", [(0.03, 0.0), (0.03, 0.14)], (0.6, 0, 2.38), 6)
    for k in range(10):   # the noose, a ring of short lengths
        a0, a1 = math.tau * k / 10, math.tau * (k + 1) / 10
        pole(b, "rope", (0.6 + 0.1 * math.sin(a0), 0, 2.28 + 0.11 * math.cos(a0)), (0.6 + 0.1 * math.sin(a1), 0, 2.28 + 0.11 * math.cos(a1)), 0.013, sides=5)
    turned(b, "rope", [(0.05, 0.0), (0.05, 0.1)], (0.0, 0.0, 3.27), 7, rot("Y", 0.0))


def headstone(b):
    """A grave long kept: a low mound and a stone at its head, leaning."""
    turned(b, "mound", [(0.5, -0.02), (0.42, 0.07), (0.22, 0.13), (0.02, 0.14)], (0, 0, 0), 10, squash=(0.8, 1.9), lump=0.07)
    lean = rot("X", -7.0) @ rot("Y", 3.0)
    b.box("blocks", (0.5, 0.11, 0.72), (0, 1.05, 0.34), lean)
    turned(b, "blocks", [(0.25, -0.055), (0.25, 0.055)], (0, 1.0, 0.68), 12, lean @ rot("X", 90.0))
    b.box("blocks", (0.6, 0.2, 0.08), (0, 1.07, 0.03))


def cross(b):
    """A wayside cross of stone on three steps, its arms short and its shaft worn."""
    for k, wide in enumerate((1.5, 1.1, 0.72)):
        b.box("blocks", (wide, wide, 0.26), (0, 0, 0.13 + 0.26 * k), rough=0.6)
    turned(b, "blocks", [(0.17, 0.0), (0.14, 0.1), (0.12, 1.9), (0.13, 1.95)], (0, 0, 0.78), 8)
    b.box("blocks", (0.9, 0.2, 0.22), (0, 0, 2.5))
    b.box("blocks", (0.22, 0.2, 0.75), (0, 0, 2.62))
    turned(b, "blocks", [(0.3, -0.07), (0.3, 0.07)], (0, 0, 2.5), 12, rot("X", 90.0))


def hay(b):
    """A haycock: a heap raked up round a pole, sagging to one side."""
    turned(b, "hay", [(0.95, -0.03), (1.0, 0.2), (0.92, 0.55), (0.72, 0.95), (0.42, 1.3), (0.16, 1.5), (0.03, 1.56)], (0, 0, 0), 14, squash=(1.0, 0.92), lump=0.08)
    turned(b, "hay", [(0.5, -0.02), (0.42, 0.1), (0.15, 0.2), (0.02, 0.22)], (1.0, 0.35, 0.0), 9, lump=0.15)
    pole(b, "round", (0.02, 0.0, 1.4), (0.06, 0.02, 1.95), 0.025, sides=6)
    pole(b, "round", (-0.75, -0.7, 0.0), (-0.45, -0.25, 1.5), 0.018, sides=6)   # a fork left leaning in it
    for side in (-1, 1):
        pole(b, "round", (-0.45, -0.25, 1.5), (-0.4 + side * 0.07, -0.15, 1.78), 0.01, sides=5)


def stall(b):
    """A market stall: four poles, an awning that sags between them, a board on trestles, and
    what the looters did not want left on it."""
    for sx in (-1, 1):
        for sy, tall in ((-1, 1.9), (1, 2.25)):
            pole(b, "round", (sx * 0.95, sy * 0.6, 0.0), (sx * 0.95, sy * 0.6, tall), 0.04, 0.035)
        b.box("timber", (0.05, 1.3, 0.05), (sx * 0.95, 0, 2.07), rot("X", 16.3), grain=1)
    b.box("timber", (2.0, 0.05, 0.05), (0, -0.6, 1.88), grain=0)
    b.box("timber", (2.0, 0.05, 0.05), (0, 0.6, 2.23), grain=0)
    rows = []
    for j in range(6):
        y = -0.78 + 1.5 * j / 5
        z = 1.87 + (y + 0.6) * 0.292
        rows.append([(x, y, z - 0.07 * math.sin(math.pi * k / 8) * (0.4 + math.sin(math.pi * j / 5)) + (0.0 if 0 < j else -0.1)) for k, x in enumerate([-1.08 + 2.16 * k / 8 for k in range(9)])])
    sheet(b, "canvas", rows)
    b.box("planks", (1.9, 0.7, 0.04), (0, -0.1, 0.86), grain=0, rough=0.4)
    for sx in (-1, 1):
        for way in (-1, 1):
            b.box("timber", (0.05, 0.05, 0.92), (sx * 0.75, -0.1 + way * 0.2, 0.42), rot("X", way * 22.0), grain=2)
        b.box("timber", (0.05, 0.5, 0.04), (sx * 0.75, -0.1, 0.3), grain=1)
    turned(b, "planks", [(0.14, 0.0), (0.17, 0.12), (0.16, 0.22)], (-0.55, -0.1, 0.88), 9, caps=True)   # a bowl, a crock, a torn cloth
    turned(b, "lump", [(0.07, 0.0), (0.1, 0.08), (0.06, 0.2), (0.07, 0.23)], (0.5, 0.0, 0.88), 9)
    sheet(b, "sack", [[(-0.1, -0.4, 0.885), (0.3, -0.42, 0.885)], [(-0.12, -0.46, 0.87), (0.32, -0.47, 0.86)], [(-0.1, -0.47, 0.55), (0.28, -0.48, 0.6)]])


def tent(b):
    """A soldier's ridge tent: canvas over a ridge pole between two uprights, pegged out at
    the skirts, its front flaps tied back, a bedroll inside."""
    long, half, tall = 2.6, 1.25, 1.7
    for side in (-1, 1):
        pole(b, "round", (side * long / 2.0, 0, 0.0), (side * long / 2.0, 0, tall + 0.12), 0.035, 0.03)
    pole(b, "round", (-long / 2.0 - 0.12, 0, tall), (long / 2.0 + 0.12, 0, tall), 0.03)
    for side in (-1, 1):   # each slope: taut at the ridge, sagging between ridge and skirt, scalloped between pegs
        rows = []
        for j in range(7):
            t = j / 6.0
            row = []
            for k in range(9):
                s = k / 8.0
                x = (-long / 2.0 - 0.06) + (long + 0.12) * s
                sag = 0.07 * math.sin(math.pi * t) * (0.6 + 0.4 * math.sin(math.pi * s))
                lift = 0.06 * t * t * abs(math.sin(math.pi * 2.0 * s))
                row.append((x, side * (half * t - sag * 0.6 + 0.012), tall + 0.03 - (tall - 0.02) * t - sag + lift))
            rows.append(row)
        sheet(b, "canvas", rows if side < 0 else [r[::-1] for r in rows])
        for k in range(5):
            x = -long / 2.0 + long * k / 4.0
            pole(b, "rope", (x, side * half, 0.08), (x, side * (half + 0.3), 0.0), 0.007, sides=4)
            pole(b, "round", (x, side * (half + 0.26), 0.14), (x, side * (half + 0.33), -0.02), 0.015, sides=5)
    for end, shut in ((1, 1.0), (-1, 0.42)):   # the back closed; the front's two flaps drawn aside
        for side in (-1, 1):
            x = end * (long / 2.0 + 0.05)
            rows = []
            for j in range(6):
                t = j / 5.0
                z = (tall - 0.02) * (1.0 - t)
                outer = side * half * t
                inner = side * half * t * (1.0 - shut) if shut < 1.0 else 0.0
                if shut < 1.0:
                    inner = side * (0.05 + half * 0.62 * t)
                rows.append([(x, outer, z), (x + end * 0.03 * math.sin(math.pi * t), (outer + inner) / 2.0, z), (x, inner, z)])
            sheet(b, "canvas", rows)
    turned(b, "sack", [(0.11, 0.0), (0.13, 0.05), (0.13, 0.65), (0.11, 0.7)], (0.3, 0.45, 0.13), 9, rot("Z", 8.0) @ rot("Y", 90.0), lump=0.05)   # a bedroll
    b.box("sack", (1.7, 0.7, 0.04), (0.1, -0.35, 0.02), rot("Z", -3.0))


def anvil(b):
    """An anvil on its block: an elm butt hooped with iron, the anvil's foot, waist, face and horn."""
    turned(b, "bark", [(0.3, 0.0), (0.28, 0.5)], (0, 0, 0), 10, lump=0.04, caps=False)
    turned(b, "planks", [(0.28, 0.0), (0.28, 0.005)], (0, 0, 0.497), 10)
    turned(b, "iron", [(0.295, 0.0), (0.295, 0.04)], (0, 0, 0.4), 10, caps=False)
    b.box("iron", (0.34, 0.2, 0.06), (0, 0, 0.53))
    b.box("iron", (0.2, 0.12, 0.12), (0, 0, 0.62))
    b.box("iron", (0.44, 0.15, 0.09), (-0.03, 0, 0.725))
    turned(b, "iron", [(0.07, 0.0), (0.045, 0.12), (0.008, 0.24)], (0.19, 0, 0.72), 8, rot("Y", 90.0), squash=(0.65, 1.0))
    pole(b, "round", (-0.2, -0.05, 0.775), (0.12, 0.1, 0.785), 0.014, sides=6)   # the hammer lying on it
    b.box("iron", (0.05, 0.12, 0.05), (0.13, 0.1, 0.795), rot("Z", 25.0))


def pell(b):
    """A pell: the post men learn their cuts on, bound with rope where the blows fall and
    hacked half through, an arm nailed across it."""
    turned(b, "round", [(0.11, 0.0), (0.1, 0.9), (0.085, 1.2), (0.1, 1.45), (0.09, 1.95), (0.07, 2.0)], (0, 0, 0), 9, lump=0.06)
    for k in range(7):
        turned(b, "rope", [(0.105, 0.0), (0.112, 0.02), (0.105, 0.04)], (0, 0, 0.72 + 0.045 * k), 9)
    b.box("timber", (0.95, 0.07, 0.09), (0, -0.09, 1.55), grain=0, rough=2.0)
    turned(b, "mound", [(0.4, -0.02), (0.25, 0.04), (0.12, 0.06)], (0, 0, 0), 9, lump=0.1)


def brazier(b):
    """An iron basket on three legs, heaped with coals."""
    for k in range(3):
        about = math.tau * k / 3 + 0.3
        foot = Vector((0.3 * math.cos(about), 0.3 * math.sin(about), 0.0))
        top = Vector((0.2 * math.cos(about), 0.2 * math.sin(about), 0.98))
        pole(b, "iron", foot, top, 0.016, sides=5)
    turned(b, "wrought", [(0.2, 0.0), (0.2, 0.025)], (0, 0, 0.45), 12, caps=False)
    turned(b, "wrought", [(0.1, 0.84), (0.2, 0.88), (0.29, 1.0), (0.31, 1.14), (0.3, 1.15), (0.27, 1.02), (0.18, 0.91), (0.02, 0.88)], (0, 0, 0), 12, caps=False)
    for k in range(9):
        about = k * 2.4
        out = 0.17 * ((k * 0.618) % 1.0)
        turned(b, "char", [(0.03, 0.0), (0.06, 0.03), (0.03, 0.07)], (out * math.cos(about), out * math.sin(about), 1.03 + 0.02 * (k % 3)), 6, lump=0.25)


def fire(b):
    """A camp fire: a ring of stones, a bed of ash, burnt logs laid across each other."""
    turned(b, "ash", [(0.62, 0.004), (0.5, 0.025), (0.02, 0.035)], (0, 0, 0), 12, lump=0.05)
    for k in range(10):
        about = math.tau * k / 10 + b.rng.uniform(-0.1, 0.1)
        r = b.rng.uniform(0.09, 0.14)
        turned(b, "lump", [(r * 0.6, -0.02), (r, r * 0.5), (r * 0.7, r * 1.1), (r * 0.1, r * 1.3)], (0.66 * math.cos(about), 0.66 * math.sin(about), 0.0), 7,
               rot("Z", b.rng.uniform(0, 360)), squash=(1.3, 1.0), lump=0.16)
    for k, (turn, tilt) in enumerate(((20.0, 9.0), (-48.0, -7.0), (95.0, 12.0), (150.0, -10.0))):
        lay = rot("Z", turn) @ rot("Y", 90.0 + tilt)
        long = b.rng.uniform(0.7, 0.95)
        turned(b, "char", [(0.055, 0.0), (0.065, 0.05), (0.06, long - 0.05), (0.04, long)], lay @ Vector((0, 0, -long / 2.0)) + Vector((0, 0, 0.1 + 0.035 * k)), 7, lay, lump=0.1)


def lantern_post(b):
    """The post that marks a way out: a rough timber with an arm braced from it, and hung from
    the arm an iron lantern, open-sided for the light the game sets in it (at x 0.7, z 2.8)."""
    turned(b, "round", [(0.13, 0.0), (0.115, 0.4), (0.1, 3.1), (0.085, 3.25)], (0, 0, 0), 8, lump=0.05)
    b.box("timber", (1.0, 0.09, 0.11), (0.38, 0, 3.08), grain=0, rough=0.6)
    b.box("timber", (0.07, 0.07, 0.6), (0.3, 0, 2.86), rot("Y", -48.0), grain=2)
    turned(b, "mound", [(0.4, -0.02), (0.26, 0.05), (0.13, 0.08)], (0, 0, 0), 9, lump=0.1)
    for k in range(3):
        turned(b, "lump", [(0.06, 0.0), (0.1, 0.05), (0.05, 0.11)], (0.2 * math.cos(k * 2.3), 0.2 * math.sin(k * 2.3), 0.02), 6, lump=0.2)
    at = Vector((0.7, 0.0, 2.8))
    pole(b, "iron", (0.7, 0, 3.03), (0.7, 0, 3.0), 0.02, sides=6)
    for k in range(3):
        b.box("iron", (0.014, 0.03, 0.04) if k % 2 else (0.03, 0.014, 0.04), (0.7, 0, 3.04 - 0.035 * k - 0.04))
    turned(b, "iron", [(0.16, 0.0), (0.12, 0.03), (0.03, 0.1), (0.015, 0.14)], at + Vector((0, 0, 0.17)), 4, rot("Z", 45.0))   # its cap
    b.box("iron", (0.24, 0.24, 0.03), at + Vector((0, 0, -0.185)))
    b.box("iron", (0.22, 0.22, 0.02), at + Vector((0, 0, 0.17)))
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.box("iron", (0.022, 0.022, 0.36), at + Vector((sx * 0.105, sy * 0.105, 0)))
    for way in (0, 1):   # a thin bar across each open side
        for side in (-1, 1):
            size = (0.21, 0.012, 0.012) if way == 0 else (0.012, 0.21, 0.012)
            centre = (0, side * 0.105, 0) if way == 0 else (side * 0.105, 0, 0)
            b.box("iron", size, at + Vector(centre))


GOODS = {
    "chest": (chest, 31),
    "coffer": (coffer, 37),
    "armoury": (armoury, 41),
    "toolbox": (toolbox, 43),
    "sack": (sack, 47),
    "rack": (rack, 53),
    "desk": (desk, 59),
    "medchest": (medchest, 61),
    "altar": (altar, 67),
    "cache": (cache, 71),
    "satchel": (satchel, 73),
    "remains": (remains, 79),
    "woodpile": (woodpile, 83),
    "herbs": (herbs, 89),
    "gallows": (gallows, 97),
    "headstone": (headstone, 101),
    "cross": (cross, 103),
    "hay": (hay, 107),
    "stall": (stall, 109),
    "tent": (tent, 113),
    "anvil": (anvil, 127),
    "pell": (pell, 131),
    "brazier": (brazier, 137),
    "fire": (fire, 139),
    "lantern_post": (lantern_post, 149),
}


def main(out_dir, names):
    stuff = materials()
    for name in names or list(GOODS):
        make, seed = GOODS[name]
        builder = house.Builder(stuff, seed, weathering())
        make(builder)
        house.write(builder.objects(name), out_dir, name, smooth=SMOOTH)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(house.ROOT, "assets", "world"), args[1].split(",") if len(args) > 1 else [])
