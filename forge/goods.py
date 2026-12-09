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
import numpy as np
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house

SMOOTH = ("sack", "hay", "mound", "bone", "rag", "socket", "hide", "strap", "round", "rope", "canvas", "bark", "lump", "char", "wrought", "ash", "saffron", "scarlet")   # shaded round, not flat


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
    stuff["saffron"] = cloth("saffron", (0.66, 0.46, 0.1), 0.8)   # the Sultan's men's colours: their pavilion and their standard
    stuff["scarlet"] = (stuff["red"][0], 0.8)
    stuff["leather"] = (house._material("leather", house._image("leather", house._photo("brown_leather_diff.jpg") * 0.75),
                                        house._image("leather_n", house._relief(house._photo("brown_leather_disp.jpg").mean(axis=-1), 3.0), "Non-Color"), 0.7), 0.6)
    stuff["bone"] = _old_bone()
    stuff["rag"] = _rag()
    stuff["blood"] = _spilt_blood()
    stuff["socket"] = (house._material("socket", house._image("socket", np.full((8, 8, 3), 0.012)), None, 1.0), 1.0)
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
    stuff["iron"] = _wrought_iron()   # goods are seen from a pace off: their iron is iron, not a black shape
    stuff["wrought"] = stuff["iron"]
    stuff["hide"] = stuff["leather"]
    stuff["strap"] = (house._material("strap", house._image("strap", house._photo("brown_leather_diff.jpg") * 0.38),
                                      house._image("strap_n", house._relief(house._photo("brown_leather_disp.jpg").mean(axis=-1), 3.0), "Non-Color"), 0.6), 0.4)
    return stuff


def _fitted(picture, size=512):
    """A picture sampled down (or up) to size by size."""
    rows = (np.arange(size) * picture.shape[0] / size).astype(int)
    cols = (np.arange(size) * picture.shape[1] / size).astype(int)
    return picture[rows][:, cols]


def _old_bone():
    """Bone that has lain out for years: ivory gone yellow, brown where the earth has stained it,
    pitted all over and cracked along its grain."""
    size = 512
    grain = _fitted(house._photo("clay_plaster_diff.jpg").mean(axis=-1))
    grain = grain / grain.mean()
    stain = np.clip(0.45 + 0.4 * house._blotches((size, size), 30, 5), 0.0, 1.0) ** 1.4
    pits = np.clip(house._blotches((size, size), 1.2, 6) - 1.9, 0.0, 1.0)
    cracks = np.clip(1.0 - np.abs(house._blotches((size, size), 22, 7)) / 0.035, 0.0, 1.0) * np.clip(0.4 + 0.6 * house._blotches((size, size), 60, 8), 0.0, 1.0)
    ivory, earth = np.array((0.8, 0.74, 0.57)), np.array((0.4, 0.29, 0.15))
    colour = (ivory[None, None, :] * (1.0 - 0.8 * stain[..., None]) + earth[None, None, :] * 0.8 * stain[..., None]) * (0.75 + 0.25 * grain)[..., None]
    colour = colour * (1.0 - 0.6 * cracks[..., None]) * (1.0 - 0.25 * np.clip(pits * 3.0, 0.0, 1.0)[..., None])
    height = -1.0 * cracks - 0.5 * pits + 0.15 * grain
    return house._material("bone", house._image("bone", colour), house._image("bone_n", house._relief(height, 2.5), "Non-Color"), 0.7), 0.3


def _rag():
    """What is left of a shirt: rotted linen the colour of the ground, eaten into holes and
    frayed to nothing at every edge. One tile is one rag (a material named *_cut: the game cuts
    out the holes)."""
    size = 512
    axis = (np.arange(size) + 0.5) / size
    u, v = np.meshgrid(axis, axis)
    weave = _fitted(house._photo("rough_linen_diff.jpg").mean(axis=-1))
    weave = weave / weave.mean()
    rot = np.clip(0.5 + 0.4 * house._blotches((size, size), 40, 21), 0.0, 1.0)
    colour = (np.array((0.36, 0.3, 0.2))[None, None, :] * (1.0 - 0.6 * rot[..., None]) + np.array((0.12, 0.1, 0.07))[None, None, :] * 0.6 * rot[..., None]) * (1.0 + (weave - 1.0) * 1.3)[..., None]
    edge = np.minimum(np.minimum(u, 1.0 - u), np.minimum(v, 1.0 - v))
    fray = house._blotches((size, size), 14, 22)
    threads = house._blotches((size, size), 2.5, 23)
    whole = np.clip((edge - 0.17 - 0.1 * fray) * 30.0, 0.0, 1.0)
    holes = np.clip((house._blotches((size, size), 20, 24) + 0.55) * 6.0, 0.0, 1.0)
    alpha = np.clip(whole * holes + 0.5 * (threads > 1.3) * np.clip((edge - 0.03) * 40.0, 0.0, 1.0) * holes, 0.0, 1.0)
    img = bpy.data.images.new("rag", size, size, alpha=True)
    img.pixels = np.concatenate([np.clip(colour, 0, 1), alpha[..., None]], axis=-1).astype(np.float32).ravel()
    img.pack()
    return house._material("rag_cut", img, None, 1.0), 0.62


def _wrought_iron():
    """Iron as a village smith leaves it and the weather finds it: dark grey, the hammer's
    marks in it, brown rust creeping from its edges and pits, bright where hands have worn it."""
    size = 512
    scale = _fitted(house._photo("rust_coarse_01_diff.jpg").mean(axis=-1))
    scale = scale / scale.mean()
    hammered = house._blotches((size, size), 9, 71)
    rust = np.clip(0.35 + 0.45 * house._blotches((size, size), 26, 72) + 0.25 * (scale - 1.0) * 3.0, 0.0, 1.0) ** 1.6
    worn = np.clip(house._blotches((size, size), 18, 73) - 1.0, 0.0, 1.0)
    grey, brown, bright = np.array((0.15, 0.145, 0.145)), np.array((0.26, 0.12, 0.05)), np.array((0.42, 0.41, 0.4))
    colour = grey[None, None, :] * (0.75 + 0.2 * hammered + 0.25 * (scale - 1.0))[..., None]
    colour = colour * (1.0 - 0.7 * rust[..., None]) + brown[None, None, :] * 0.7 * rust[..., None] * (0.7 + 0.3 * scale)[..., None]
    colour = colour * (1.0 - 0.5 * worn[..., None]) + bright[None, None, :] * 0.5 * worn[..., None]
    height = 0.5 * hammered + 0.8 * (scale - 1.0) - 0.6 * rust
    return house._material("iron", house._image("iron_goods", colour), house._image("iron_goods_n", house._relief(height, 1.6), "Non-Color"), 0.55, 0.75), 0.35


def _spilt_blood():
    """Blood that has run out of a man and begun to dry: a dark pool with a ragged edge, darker
    where it lies deepest, and drops flung round it. One tile is one pool (a material named
    *_cut: the game cuts out everything that is not blood)."""
    size = 512
    axis = (np.arange(size) + 0.5) / size
    u, v = np.meshgrid(axis, axis)
    out = np.hypot(u - 0.5, v - 0.5)
    shore = 0.3 + 0.07 * house._blotches((size, size), 34, 61) + 0.025 * house._blotches((size, size), 9, 62)
    pool = np.clip((shore - out) * 40.0, 0.0, 1.0)
    drops = (house._blotches((size, size), 3.2, 63) > 1.9) & (out < 0.47) & (house._blotches((size, size), 30, 64) > 0.0)
    deep = np.clip((shore - out) / 0.2, 0.0, 1.0)
    colour = np.array((0.2, 0.014, 0.012))[None, None, :] * (1.0 - 0.6 * deep[..., None]) * (0.85 + 0.15 * house._blotches((size, size), 12, 65))[..., None]
    img = bpy.data.images.new("blood", size, size, alpha=True)
    img.pixels = np.concatenate([np.clip(colour, 0, 1), np.maximum(pool, drops.astype(float))[..., None]], axis=-1).astype(np.float32).ravel()
    img.pack()
    return house._material("blood_cut", img, None, 0.3), 1.0


def weathering():
    """stuff -> a tint for a point: every kind of thing a little darker where it meets the wet
    ground, and blotched, so no two faces of one picture look alike."""
    def worn(depth, mottle):
        def tint(p):
            damp = max(0.0, 1.0 - p.z / 0.3)
            light = 0.96 - depth * damp + mottle * noise.noise(p * 2.3) + 0.5 * mottle * noise.noise(p * 9.0)
            return (light, light * (1.0 - 0.03 * damp), light * (1.0 - 0.08 * damp))
        return tint

    out = {name: worn(0.22, 0.07) for name in ("planks", "timber", "round", "canvas", "sack", "stone", "blocks", "lump", "hay", "red", "leather", "hide", "strap", "bark")}
    out["canvas"] = worn(0.34, 0.2)
    out["sack"] = worn(0.3, 0.16)
    out["char"] = worn(0.0, 0.3)
    out["iron"] = worn(0.1, 0.12)
    out["bone"] = worn(0.3, 0.14)
    out["rag"] = worn(0.2, 0.2)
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


def _studs(b, x, y, heights, out=-1.0):
    """Nail heads down a strap on a box's front (out -1) or back (1)."""
    for z in heights:
        turned(b, "iron", [(0.013, 0.0), (0.01, 0.006), (0.003, 0.009)], (x, y, z), 6, rot("X", -90.0 * out))


def _straps(b, xs, deep, tall, z0=0.0, proud=0.012):
    """Iron straps round a box at each x: up its front, over, and down its back, nailed on."""
    for x in xs:
        b.box("iron", (0.05, deep + 2 * proud, tall + proud), (x, 0.0, z0 + (tall + proud) / 2.0))
        for out in (-1.0, 1.0):
            _studs(b, x, out * (deep / 2.0 + proud), [z0 + tall * share for share in (0.15, 0.5, 0.85)], out)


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
        for out in (-1.0, 1.0):
            _studs(b, x, out * (deep / 2.0 + 0.012), (0.12, 0.25, 0.38), out)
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
    """A courier's satchel dropped where he fell: a full leather bag slumped on its back, its flap
    down over the front under two buckled straps, its seams and the flap's edge bound in darker
    hide, the shoulder strap trailing off across the ground, and a sealed letter fallen from it."""
    wide, deep, tall = 0.2, 0.085, 0.3
    lean = rot("X", 22.0)   # slumped back

    def put(p):
        return lean @ Vector(p)

    turned(b, "hide", [(0.05, 0.0), (0.165, 0.012), (0.19, 0.06), (0.195, 0.16), (0.18, 0.25), (0.14, 0.29), (0.04, tall)], (0, 0, 0), 14, lean, squash=(1.05, 0.44), lump=0.03)
    front = -0.2 * 0.44 - 0.012
    flap = [[put((x, 0.07, tall - 0.004)), put((x, -0.02, tall + 0.012)), put((x, front + 0.01, tall - 0.03)), put((x * 1.03, front, 0.2)), put((x * 1.02, front - 0.004, 0.105))]
            for x in (-wide, -wide * 0.5, 0.0, wide * 0.5, wide)]
    sheet(b, "hide", [list(row) for row in zip(*flap)])
    for x in (-wide, wide):   # the flap's bound edges
        for a, c in zip(flap[0 if x < 0 else 4], flap[0 if x < 0 else 4][1:]):
            pole(b, "strap", a, c, 0.007, sides=5)
    for a, c in zip([row[4] for row in flap], [row[4] for row in flap][1:]):
        pole(b, "strap", a, c, 0.007, sides=5)
    for x in (-0.09, 0.09):   # two straps over the flap, each to its buckle on the bag's front
        b.box("strap", (0.03, 0.006, 0.2), put((x, front - 0.007, 0.185)), lean)
        b.box("strap", (0.03, 0.006, 0.07), put((x, front - 0.006, 0.055)), lean)
        for dx, dz, size in ((0.0, 0.016, (0.044, 0.007, 0.007)), (0.0, -0.016, (0.044, 0.007, 0.007)), (-0.019, 0.0, (0.007, 0.007, 0.036)), (0.019, 0.0, (0.007, 0.007, 0.036))):
            b.box("brass", size, put((x + dx, front - 0.012, 0.092 + dz)), lean)
        b.box("brass", (0.005, 0.006, 0.03), put((x, front - 0.015, 0.092)), lean)   # its tongue
    path = [Vector((0.21 + 0.11 * k, 0.03 + 0.09 * math.sin(k * 0.9), 0.008 + 0.004 * (k % 2))) for k in range(9)]
    rows = []
    for k, at in enumerate(path):   # the shoulder strap, lying in loose curves
        ahead = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        across = Vector((-ahead.y, ahead.x, 0.0)) * 0.02
        rows.append([at - across, at + across])
    sheet(b, "strap", rows)
    pole(b, "strap", put((0.19, 0.0, 0.26)), path[0], 0.012, 0.01, sides=5)
    b.box("parchment", (0.17, 0.11, 0.004), (-0.08, -0.36, 0.008), rot("Z", 25.0))
    b.box("parchment", (0.17, 0.035, 0.005), (-0.095, -0.33, 0.012), rot("Z", 25.0) @ rot("X", 12.0))   # its fold
    turned(b, "red", [(0.02, 0.0), (0.018, 0.006), (0.008, 0.009)], (-0.08, -0.36, 0.011), 9)


def _bone(b, a, c, thick, knob=1.7, sides=7):
    """A long bone from a to c: its shaft thinnest in the middle, a knuckle at each end."""
    a, c = Vector(a), Vector(c)
    lay = Vector((0.0, 0.0, 1.0)).rotation_difference((c - a).normalized()).to_matrix()
    long = (c - a).length
    head = min(thick * knob, long * 0.2)
    turned(b, "bone", [(head * 0.5, 0.0), (head, head * 0.6), (thick * 1.1, head * 1.6), (thick * 0.85, long * 0.5), (thick * 1.1, long - head * 1.6),
                       (head, long - head * 0.6), (head * 0.5, long)], a, sides, lay, lump=0.04)


def _arc(b, points, thick, taper=0.6, sides=5):
    """A bone bent through these points (a rib, a jaw), thinning to its far end."""
    points = [Vector(p) for p in points]
    for k, (a, c) in enumerate(zip(points, points[1:])):
        r0 = thick * (1.0 - (1.0 - taper) * k / (len(points) - 1))
        r1 = thick * (1.0 - (1.0 - taper) * (k + 1) / (len(points) - 1))
        pole(b, "bone", a, c, r0, r1, sides=sides)


def _skull(b, at, turn):
    """A skull lying where it rolled: the brain-pan, the cheeks and upper jaw under it, the two
    sockets and the hole of the nose dark, its teeth. turn lays it over; unturned it stands on its
    jaw, facing -y."""
    at = Vector(at)

    def put(p):
        return at + turn @ Vector(p)

    turned(b, "bone", [(0.045, 0.062), (0.082, 0.085), (0.094, 0.13), (0.09, 0.175), (0.066, 0.212), (0.03, 0.228), (0.004, 0.232)], at, 14, turn, squash=(0.84, 1.08), lump=0.015)
    turned(b, "bone", [(0.034, 0.0), (0.05, 0.012), (0.062, 0.05), (0.07, 0.075), (0.05, 0.085)], put((0.0, -0.022, 0.0)), 12, turn, squash=(0.92, 1.0), lump=0.02)
    out = turn @ rot("X", 90.0)
    for side in (-1, 1):
        turned(b, "socket", [(0.021, 0.0), (0.019, 0.004)], put((side * 0.031, -0.086, 0.118)), 9, out, squash=(1.0, 0.9))
        turned(b, "bone", [(0.027, 0.0), (0.024, 0.006), (0.021, 0.006)], put((side * 0.031, -0.082, 0.118)), 9, out, squash=(1.0, 0.9), caps=False)   # the socket's rim
    turned(b, "socket", [(0.004, 0.0), (0.013, 0.02), (0.002, 0.034)], put((0.0, -0.088, 0.066)), 5, turn, squash=(1.0, 0.3))
    for k in range(7):   # the upper teeth, round the front of the jaw
        about = math.radians(-90.0 + (k - 3) * 17.0)
        b.box("bone", (0.008, 0.006, 0.011), put((0.047 * math.cos(about), -0.022 + 0.05 * math.sin(about), -0.003)), turn @ rot("Z", math.degrees(about) + 90.0))


def remains(b):
    """What is left of a man the crows and a winter have had, on the darker earth he rotted into:
    his skull rolled to one side and his jaw fallen from it, the ribs of one side still standing
    and the other's lying, his spine and hips, the long bones of his arms and legs with the small
    ones of his hands and feet scattered at their ends, and the rags of what he wore."""
    turned(b, "mound", [(0.5, 0.0), (0.42, 0.01), (0.25, 0.017), (0.0, 0.02)], (0.02, -0.25, 0.0), 22, squash=(0.8, 1.8), lump=0.05)
    up = 0.022   # everything lies on that earth
    for x0, y0, lean in ((-0.3, 0.42, 4.0), (-0.24, -0.3, -9.0)):   # two rags, each one whole tile of the picture, lying nearly flat
        lay = rot("Z", lean)
        sheet(b, "rag", [[Vector((x0, y0, up + 0.006)) + lay @ Vector((0.31 * i, -0.31 * k, 0.03 * (i == 1) * (k < 2) + b.rng.uniform(0.0, 0.006))) for i in range(3)] for k in range(3)])
    _skull(b, (0.07, 0.6, up + 0.075), rot("Z", 38.0) @ rot("X", -72.0) @ rot("Z", 20.0))
    jaw = [(0.2 + 0.062 * math.cos(math.radians(d)), 0.5 + 0.075 * math.sin(math.radians(d)), up + 0.012 + (0.02 if abs(d - 100) > 80 else 0.0)) for d in range(-10, 211, 22)]
    _arc(b, jaw, 0.009, taper=1.0)
    for d in range(30, 171, 20):   # its teeth
        b.box("bone", (0.007, 0.006, 0.01), (0.2 + 0.062 * math.cos(math.radians(d)), 0.5 + 0.075 * math.sin(math.radians(d)), up + 0.024), rot("Z", d))
    spine = [(b.rng.uniform(-0.008, 0.008), 0.46 - 0.056 * k, up + 0.03) for k in range(14)]
    for k, p in enumerate(spine):
        turned(b, "bone", [(0.014, 0.0), (0.023, 0.006), (0.023, 0.03), (0.014, 0.036)], Vector(p) + Vector((0, 0.018, 0)), 7, rot("X", 90.0) @ rot("Y", b.rng.uniform(-10, 10)), lump=0.05)
        b.box("bone", (0.012, 0.03, 0.03), (p[0], p[1], p[2] + 0.024), rot("X", -25.0))   # the spur on its back
    for k in range(7):
        root = Vector(spine[1 + k])
        reach = 0.165 - 0.011 * abs(k - 3)
        standing = [root + Vector((reach * math.sin(t), -0.03 * t, (0.13 - 0.008 * k) * (1.0 - math.cos(t)) / 2.0 * (1.6 if t < 2.0 else 1.6 - 0.25 * (t - 2.0)))) for t in (0.0, 0.45, 0.9, 1.35, 1.8, 2.25, 2.6)]
        _arc(b, standing, 0.0085, taper=0.55)
        lying = [root + Vector((-reach * 1.08 * math.sin(t), -0.05 - 0.085 * (1.0 - math.cos(t)) - 0.01 * k, -0.012 + b.rng.uniform(0.0, 0.006))) for t in (0.0, 0.45, 0.9, 1.35, 1.8, 2.25)]
        _arc(b, [root] + lying[1:], 0.0085, taper=0.55)
    b.box("bone", (0.035, 0.15, 0.012), (0.05, 0.2, up + 0.14), rot("Z", -8.0) @ rot("Y", 20.0))   # the breastbone, still on the standing ribs
    for side in (-1, 1):
        _bone(b, (side * 0.02, 0.4, up + 0.04), (side * 0.2, 0.44 - 0.02 * side, up + 0.03), 0.007, knob=1.3, sides=5)   # the collarbones
        b.box("bone", (0.1, 0.13, 0.008), (side * 0.15, 0.3, up + 0.012), rot("Z", side * 22.0))   # the shoulder blades, under all
        turned(b, "bone", [(0.02, 0.0), (0.07, 0.01), (0.085, 0.04), (0.07, 0.075), (0.035, 0.09)], (side * 0.07, -0.33, up + 0.02), 9, rot("Z", side * 25.0) @ rot("Y", side * 74.0), squash=(1.0, 0.22), lump=0.03)   # a hip bone, a shallow wing
    b.box("bone", (0.075, 0.1, 0.04), (0.0, -0.37, up + 0.03), rot("X", 12.0))   # the sacrum between the hip bones
    limbs = (((-0.11, -0.42), (-0.2, -0.84), (-0.17, -1.24), -1), ((0.11, -0.42), (0.3, -0.8), (0.5, -1.13), 1))
    for hip, knee, ankle, side in limbs:
        _bone(b, (hip[0], hip[1], up + 0.035), (knee[0], knee[1], up + 0.026), 0.016)
        b.box("bone", (0.04, 0.045, 0.02), (knee[0] + 0.03 * side, knee[1] + 0.04, up + 0.012), rot("Z", 30.0))   # the kneecap, fallen beside
        _bone(b, (knee[0], knee[1] - 0.025, up + 0.024), (ankle[0], ankle[1], up + 0.02), 0.013)
        _bone(b, (knee[0] + 0.03 * side, knee[1] - 0.035, up + 0.016), (ankle[0] + 0.028 * side, ankle[1] + 0.01, up + 0.014), 0.0065, knob=1.3, sides=5)
        for toe in range(5):
            away = math.radians(-90.0 + side * 25.0 + (toe - 2) * 16.0 + b.rng.uniform(-8, 8))
            start = Vector((ankle[0], ankle[1] - 0.03, up + 0.012)) + Vector((math.cos(away), math.sin(away), 0.0)) * b.rng.uniform(0.02, 0.05)
            _bone(b, start, start + Vector((math.cos(away), math.sin(away), 0.0)) * b.rng.uniform(0.07, 0.1), 0.0055, knob=1.4, sides=5)
    arms = (((-0.21, 0.42), (-0.42, 0.14), (-0.36, -0.14), -1), ((0.21, 0.4), (0.4, 0.62), (0.62, 0.48), 1))
    for shoulder, elbow, wrist, side in arms:
        _bone(b, (shoulder[0], shoulder[1], up + 0.03), (elbow[0], elbow[1], up + 0.022), 0.0125)
        _bone(b, (elbow[0], elbow[1], up + 0.02), (wrist[0], wrist[1], up + 0.016), 0.0085, knob=1.4, sides=5)
        _bone(b, (elbow[0] + 0.022, elbow[1] + 0.012, up + 0.014), (wrist[0] + 0.02, wrist[1] + 0.014, up + 0.012), 0.007, knob=1.3, sides=5)
        heading = (Vector((wrist[0], wrist[1], 0.0)) - Vector((elbow[0], elbow[1], 0.0))).normalized()
        for finger in range(5):
            spread = Matrix.Rotation(math.radians((finger - 2) * 15.0 + b.rng.uniform(-10, 10)), 3, "Z") @ heading
            start = Vector((wrist[0], wrist[1], up + 0.01)) + spread * b.rng.uniform(0.02, 0.045)
            _bone(b, start, start + spread * b.rng.uniform(0.05, 0.085), 0.0045, knob=1.4, sides=5)


def bloodstain(b):
    """The blood under a dead man: a pool a metre across, lying on the ground."""
    sheet(b, "blood", [[(-0.5, 0.5, 0.012), (0.5, 0.5, 0.012)], [(-0.5, -0.5, 0.012), (0.5, -0.5, 0.012)]])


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


def _round(k, panels, r, z):
    """A point on a round tent: k panels round from its door, r out, z up. The door looks to -y."""
    about = -math.pi / 2.0 + math.tau * (k - 1.0) / panels
    return (math.cos(about) * r, math.sin(about) * r, z)


def pavilion(b):
    """The Emir's pavilion: a round tent of saffron and scarlet gores on one tall pole, its roof
    sagging to a scalloped valance, its wall hung from the eave and guyed out all round, the two
    gores before the door drawn aside. A carpet and a low divan inside."""
    radius, wall, peak, panels = 2.6, 1.95, 4.4, 16
    pole(b, "round", (0, 0, 0), (0, 0, peak + 0.5), 0.06, 0.04)
    turned(b, "brass", [(0.03, 0.0), (0.08, 0.06), (0.05, 0.14), (0.02, 0.2), (0.012, 0.34)], (0, 0, peak + 0.5), 8)
    sheet(b, "saffron", [[(0.0, 0.0, peak + 0.42), (0.42, 0.02, peak + 0.38), (0.8, -0.03, peak + 0.33)],
        [(0.0, 0.0, peak + 0.22), (0.4, 0.03, peak + 0.21), (0.78, 0.0, peak + 0.24)]])
    for k in range(panels):
        gore, other = ("saffron", "scarlet") if k % 2 == 0 else ("scarlet", "saffron")
        rows = []
        for j in range(7):   # a gore of the roof: taut at the pole, sagging toward the eave
            t = j / 6.0
            r = 0.05 + (radius + 0.14) * t
            z = peak - (peak - wall - 0.04) * t - 0.2 * math.sin(math.pi * t)
            rows.append([_round(k + s, panels, r, z - 0.03 * math.sin(math.pi * s) * t) for s in (0.0, 0.5, 1.0)])
        sheet(b, gore, rows)
        hem = [[_round(k + s, panels, radius + 0.15, wall + 0.03) for s in (0.0, 0.25, 0.5, 0.75, 1.0)],
            [_round(k + s, panels, radius + 0.17, wall - 0.16 - 0.14 * math.sin(math.pi * s)) for s in (0.0, 0.25, 0.5, 0.75, 1.0)]]
        sheet(b, other, hem)
        if k not in (0, 1):
            sheet(b, gore, [[_round(k + s, panels, radius, wall) for s in (0.0, 0.5, 1.0)],
                [_round(k + s, panels, radius + 0.04 + 0.03 * math.sin(math.pi * s), wall * 0.5) for s in (0.0, 0.5, 1.0)],
                [_round(k + s, panels, radius + 0.03, 0.0) for s in (0.0, 0.5, 1.0)]])
        else:   # a door gore, gathered to its own side and tied there
            side = 0.0 if k == 0 else 1.0
            sheet(b, gore, [[_round(k + s, panels, radius, wall) for s in (0.0, 0.5, 1.0)],
                [_round(k + side + (s - side) * 0.3, panels, radius + 0.06, wall * 0.5) for s in (0.0, 0.5, 1.0)],
                [_round(k + side + (s - side) * 0.16, panels, radius + 0.1, 0.0) for s in (0.0, 0.5, 1.0)]])
        pole(b, "round", _round(k, panels, radius, 0.0), _round(k, panels, radius, wall + 0.02), 0.025, 0.02, sides=6)
        if k % 2 == 0:
            pole(b, "rope", _round(k, panels, radius + 0.14, wall), _round(k, panels, radius + 1.5, 0.06), 0.008, sides=4)
            pole(b, "round", _round(k, panels, radius + 1.44, 0.2), _round(k, panels, radius + 1.54, -0.02), 0.018, sides=5)
    turned(b, "scarlet", [(radius - 0.25, 0.0), (radius - 0.25, 0.02)], (0, 0, 0.0), 20)   # the carpet
    b.box("planks", (1.7, 0.7, 0.3), (0.0, 1.5, 0.16), grain=0)
    turned(b, "saffron", [(0.16, 0.0), (0.2, 0.1), (0.16, 0.6), (0.12, 0.66)], (-0.3, 1.5, 0.5), 9, rot("Y", 90.0), lump=0.05)
    b.box("scarlet", (1.74, 0.74, 0.04), (0.0, 1.5, 0.33))


def standard(b):
    """The Emir's standard: a tall lance planted in the ground, a crossbar under its gilt head,
    and a long saffron banner hung from it with a band of black script and a cut tail."""
    tall, wide = 3.6, 0.7
    pole(b, "round", (0, 0, 0), (0, 0, tall), 0.035, 0.028)
    turned(b, "brass", [(0.028, 0.0), (0.06, 0.05), (0.03, 0.13), (0.012, 0.3)], (0, 0, tall), 8)
    pole(b, "round", (-wide / 2.0 - 0.05, 0, tall - 0.12), (wide / 2.0 + 0.05, 0, tall - 0.12), 0.018, sides=6)
    rows = []
    for j in range(9):
        t = j / 8.0
        z = tall - 0.14 - 1.9 * t
        rows.append([(-wide / 2.0 + wide * s, -0.02 - 0.05 * math.sin(t * 4.0 + s * 2.0) * t, z - (0.28 * abs(s - 0.5) * 2.0 if j == 8 else 0.0) + (0.3 if j == 8 else 0.0) * (1.0 - abs(s - 0.5) * 2.0)) for s in (0.0, 0.25, 0.5, 0.75, 1.0)])
    sheet(b, "saffron", rows)
    for z in (tall - 0.5, tall - 0.86):
        b.box("char", (wide - 0.06, 0.012, 0.035), (0.0, -0.034, z))
    for k in range(6):
        b.box("char", (0.05 + 0.03 * (k % 2), 0.012, 0.16), (-0.25 + 0.1 * k, -0.036, tall - 0.68), rot("Y", 25.0 - 22.0 * (k % 3)))
    turned(b, "lump", [(0.2, 0.0), (0.16, 0.1), (0.06, 0.16)], (0, 0, 0.0), 8, lump=0.15)


def _stores(b, burnt):
    """What an army's store tent is piled with: sacks, tubs, jars and a stack of boxes; charred and
    fallen in if the tent has burnt."""
    wood, cloth, jar = ("char", "char", "char") if burnt else ("planks", "sack", "lump")
    for at, girth, tall in (((-1.3, 0.5, 0.0), 0.3, 0.62), ((-0.8, 0.85, 0.0), 0.28, 0.55), ((-1.05, 0.1, 0.0), 0.26, 0.5)):
        _sack(b, at, girth * (0.8 if burnt else 1.0), tall * (0.5 if burnt else 1.0), stuff=cloth)
    for at in ((0.9, 0.7, 0.0), (1.45, 0.4, 0.0)):
        turned(b, wood, [(0.26, 0.0), (0.31, 0.3), (0.29, 0.62)] if not burnt else [(0.26, 0.0), (0.3, 0.16), (0.2, 0.24)], at, 10, caps=True)
    for k, at in enumerate(((0.1, 0.9, 0.0), (0.35, 0.55, 0.0), (-0.2, 0.6, 0.0))):
        turned(b, jar, [(0.07, 0.0), (0.17, 0.16), (0.19, 0.34), (0.1, 0.5), (0.07, 0.6), (0.09, 0.64)], at, 10, rot("X", 80.0 if burnt and k else 0.0), lump=0.03)
    for k in range(3 if not burnt else 1):
        b.box(wood, (0.7, 0.5, 0.36), (0.3 - 0.06 * k, -0.2 + 0.03 * k, 0.18 + 0.37 * k), rot("Z", 7.0 * k - 5.0), grain=0, rough=1.5)


def store_tent(b):
    """An army's store tent: a long canvas roof over a ridge pole on three uprights, its back and
    ends closed, its front open under a saffron hem, the stores piled inside."""
    long, deep, tall, eave = 4.6, 1.5, 2.5, 1.35
    for x in (-long / 2.0, 0.0, long / 2.0):
        pole(b, "round", (x, 0, 0.0), (x, 0, tall + 0.1), 0.045, 0.04)
        for side in (-1, 1):
            pole(b, "round", (x, side * deep, 0.0), (x, side * deep, eave + 0.04), 0.03, sides=6)
    pole(b, "round", (-long / 2.0 - 0.15, 0, tall), (long / 2.0 + 0.15, 0, tall), 0.035)
    for side in (-1, 1):
        rows = []
        for j in range(6):
            t = j / 5.0
            row = []
            for k in range(9):
                s = k / 8.0
                x = (-long / 2.0 - 0.1) + (long + 0.2) * s
                sag = 0.09 * math.sin(math.pi * t) * (0.5 + 0.5 * abs(math.sin(math.pi * 2.0 * s)))
                row.append((x, side * (deep + 0.12) * t, tall + 0.03 - (tall - eave) * t - sag))
            rows.append(row)
        sheet(b, "canvas", rows if side < 0 else [r[::-1] for r in rows])
        for k in range(5):
            x = -long / 2.0 + long * k / 4.0
            pole(b, "rope", (x, side * (deep + 0.1), eave), (x, side * (deep + 1.1), 0.04), 0.008, sides=4)
            pole(b, "round", (x, side * (deep + 1.05), 0.16), (x, side * (deep + 1.14), -0.02), 0.016, sides=5)
    sheet(b, "canvas", [[(-long / 2.0 - 0.05 + (long + 0.1) * k / 6.0, deep + 0.04, eave) for k in range(7)],
        [(-long / 2.0 - 0.05 + (long + 0.1) * k / 6.0, deep + 0.09, 0.0) for k in range(7)]])   # the back wall
    sheet(b, "saffron", [[(-long / 2.0 - 0.05 + (long + 0.1) * k / 12.0, -deep - 0.1, eave + 0.01) for k in range(13)],
        [(-long / 2.0 - 0.05 + (long + 0.1) * k / 12.0, -deep - 0.12, eave - 0.14 - 0.12 * (k % 2)) for k in range(13)]])   # the front's hem
    for end in (-1, 1):
        x = end * (long / 2.0 + 0.06)
        sheet(b, "canvas", [[(x, -deep * 0.02, tall - 0.03), (x, 0.0, tall - 0.03), (x, deep * 0.02, tall - 0.03)],
            [(x, -deep, eave), (x, 0.0, eave), (x, deep, eave)], [(x, -deep, 0.0), (x, 0.0, 0.0), (x, deep, 0.0)]])
    _stores(b, False)


def store_tent_burnt(b):
    """The store tent after the fire: its uprights charred and leaning, the ridge pole down across
    what is left of the stores, ash over all of it."""
    long, deep = 4.6, 1.5
    turned(b, "ash", [(2.9, 0.0), (2.5, 0.05), (1.4, 0.1), (0.0, 0.12)], (0, 0, 0.0), 14, squash=(1.0, 0.72), lump=0.08, caps=False)
    for x, lean, tall in ((-long / 2.0, 14.0, 2.0), (0.0, -9.0, 1.3), (long / 2.0, 22.0, 1.7)):
        pole(b, "char", (x, 0, 0.0), (x + math.sin(math.radians(lean)) * tall, 0.2, math.cos(math.radians(lean)) * tall), 0.045, 0.03, lump=0.08)
    pole(b, "char", (-long / 2.0 + 0.4, -0.5, 0.75), (long / 2.0 - 0.2, 0.4, 0.2), 0.035, lump=0.1)
    for x, side in ((-long / 2.0, -1), (0.0, 1), (long / 2.0, -1), (-long / 2.0, 1)):
        pole(b, "char", (x, side * deep, 0.0), (x + 0.2, side * (deep - 0.3), 0.9), 0.03, 0.02, sides=6, lump=0.1)
    _stores(b, True)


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
    "bloodstain": (bloodstain, 151),
    "woodpile": (woodpile, 83),
    "herbs": (herbs, 89),
    "gallows": (gallows, 97),
    "headstone": (headstone, 101),
    "cross": (cross, 103),
    "hay": (hay, 107),
    "stall": (stall, 109),
    "tent": (tent, 113),
    "pavilion": (pavilion, 157),
    "standard": (standard, 163),
    "store_tent": (store_tent, 167),
    "store_tent_burnt": (store_tent_burnt, 173),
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
