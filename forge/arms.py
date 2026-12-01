"""Forges the weapons and shields: blades with a true section and a point, turned grips and
pommels, hafts of ash, heads cut to shape and ground to an edge, shields of boards under a
painted face.

Run: blender --background --python forge/arms.py -- assets/gear [name,name]
Writes assets/gear/<name>.gltf and .bin, and their pictures into assets/gear/tex.
A weapon is made as the game holds it: the grip at the origin, the striking end up (Blender +z,
the game's +y), its edge toward +x, its flat toward y. Every length and place is the one the
game's block weapons had (game/gear/sword.gd), so reach is unchanged. Grips and hafts are as
thick as a hand closes on (the game closes each finger on them: FingerWrap).
A shield's face looks toward Blender -y (the game's +z), its top up, the grip at the origin.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house
from lib import textures

ROUND = ("iron_round", "brass", "wood", "club", "leather", "rim")   # shaded round; the rest keep their flats


def materials():
    """name -> (material, metres one tile of its picture covers)."""
    def made(name, pair, roughness, metallic=0.0):
        colour, normal, metres = pair
        return house._material(name, colour, normal, roughness, metallic), metres

    planks = house._photo("weathered_planks_disp.jpg").mean(axis=-1)
    grain = house._image("grain_n", house._relief(planks, 3.0), "Non-Color")
    boards = house._photo("weathered_planks_diff.jpg").mean(axis=-1, keepdims=True)
    boards = boards / boards.mean()
    return {
        "steel": made("steel", textures.steel("steel", 13, (0.62, 0.63, 0.65)), 0.32, 1.0),
        "iron": made("iron", textures.steel("iron", 17, (0.3, 0.29, 0.28)), 0.5, 0.9),
        "iron_round": made("iron_round", textures.steel("iron_round", 17, (0.3, 0.29, 0.28)), 0.5, 0.9),
        "brass": made("brass", textures.steel("brass", 19, (0.62, 0.47, 0.2)), 0.4, 1.0),
        "leather": made("leather", textures.leather("leather", (0.2, 0.12, 0.07)), 0.75),
        "rim": made("rim", textures.leather("rim", (0.42, 0.33, 0.22), 23), 0.8),
        "wood": (house._material("wood", house._image("wood", house._toned("weathered_planks_diff.jpg", (0.46, 0.36, 0.24), 0.8)), grain, 0.7), 0.5),
        "club": (house._material("club", house._image("club", house._toned("weathered_planks_diff.jpg", (0.27, 0.19, 0.12), 1.0)), grain, 0.75), 0.5),
        "boards": (house._material("boards", house._image("boards", house._toned("weathered_planks_diff.jpg", (0.3, 0.23, 0.16), 1.1)), grain, 0.85), 0.5),
        # a shield's face and its marks are pale, to take whatever colour the game paints them
        "face": (house._material("face", house._image("face", np.clip(0.55 + 0.45 * boards, 0, 1) * np.ones((1, 1, 3))), grain, 0.8), 0.6),
        "cross": (house._material("cross", house._image("cross", np.clip(0.6 + 0.4 * boards, 0, 1) * np.ones((1, 1, 3))), None, 0.8), 0.6),
        "fess": (house._material("fess", house._image("fess", np.clip(0.6 + 0.4 * boards, 0, 1) * np.ones((1, 1, 3))), None, 0.8), 0.6),
    }


class Smith:
    """Gathers what a weapon is made of, one mesh for each material."""

    def __init__(self, stuff):
        self.stuff = stuff
        self.meshes = {name: bmesh.new() for name in stuff}
        self.uv = {name: bm.loops.layers.uv.new("uv") for name, bm in self.meshes.items()}

    def _face(self, stuff, points):
        bm = self.meshes[stuff]
        tile = self.stuff[stuff][1]
        face = bm.faces.new([bm.verts.new(Vector(p)) for p in points])
        normal = face.normal
        for loop in face.loops:
            co = loop.vert.co
            across = co.y if abs(normal.x) > 0.7 else co.x   # the picture runs up the weapon, whichever way a face looks
            loop[self.uv[stuff]].uv = (across / tile, co.z / tile) if abs(normal.z) < 0.9 else (co.x / tile, co.y / tile)

    def loft(self, stuff, rings, ends=True):
        """A skin over a row of rings of points (each ring the same count), stopped at both ends."""
        for a, b in zip(rings, rings[1:]):
            for k in range(len(a)):
                n = (k + 1) % len(a)
                self._face(stuff, [a[k], a[n], b[n], b[k]])
        if ends:
            self._face(stuff, rings[0][::-1])
            self._face(stuff, rings[-1])

    def blade(self, stuff, stations, backed=False):
        """A blade from stations up its length, each (z, width, thickness[, x of its middle]):
        a diamond in section, or with a flat back and one edge (backed), ending in its point."""
        rings = []
        for station in stations:
            z, wide, thick = station[:3]
            x = station[3] if len(station) > 3 else 0.0
            wide, thick = max(wide, 0.0008), max(thick, 0.0008)
            if backed:
                rings.append([(x + wide / 2, 0, z), (x - wide / 2, -thick / 2, z), (x - wide / 2, thick / 2, z)])
            else:
                rings.append([(x + wide / 2, 0, z), (x, -thick / 2, z), (x - wide / 2, 0, z), (x, thick / 2, z)])
        self.loft(stuff, rings)

    def turned(self, stuff, profile, sides=12, at=(0.0, 0.0), axis="z", squash=1.0):
        """A thing turned on a lathe: rings of the given radius at each height, about the upright
        through at (or, axis "y", lying on its side: a boss on a shield's face)."""
        rings = []
        for h, r in profile:
            ring = []
            for k in range(sides):
                a = math.tau * k / sides
                if axis == "z":
                    ring.append((at[0] + max(r, 0.0006) * math.cos(a), at[1] + max(r, 0.0006) * math.sin(a) * squash, h))
                else:
                    ring.append((at[0] + max(r, 0.0006) * math.cos(a), h, at[1] - max(r, 0.0006) * math.sin(a)))
            rings.append(ring)
        self.loft(stuff, rings)

    def rod(self, stuff, a, b, r0, r1, sides=6):
        a, b = Vector(a), Vector(b)
        along = (b - a).normalized()
        side = along.cross(Vector((0, 1, 0)) if abs(along.y) < 0.9 else Vector((1, 0, 0))).normalized()
        other = along.cross(side)
        self.loft(stuff, [[tuple(at + (side * math.cos(math.tau * k / sides) + other * math.sin(math.tau * k / sides)) * r) for k in range(sides)]
                          for at, r in ((a, r0), (b, r1))])

    def block(self, stuff, size, centre, turn=None):
        half = Vector(size) / 2.0
        turn = turn or Matrix.Identity(3)
        c = [Vector(centre) + turn @ Vector((sx * half.x, sy * half.y, sz * half.z)) for sz in (-1, 1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.loft(stuff, [[tuple(p) for p in c[:4]], [tuple(p) for p in c[4:]]])

    def plate(self, stuff, outline, thick, ground=0.012, y=0.0, turn=None):
        """A flat head cut to an outline of (x, z) points and ground thin at its rim: full
        thickness within, an edge all round. turn: a rotation about the upright (a mace's flange)."""
        cx = sum(p[0] for p in outline) / len(outline)
        cz = sum(p[1] for p in outline) / len(outline)
        inner = []
        for x, z in outline:
            away = math.hypot(x - cx, z - cz)
            k = max(0.0, 1.0 - ground / max(away, 0.0001))
            inner.append((cx + (x - cx) * k, cz + (z - cz) * k))
        rings = [[(x, y - thick / 2, z) for x, z in inner], [(x, y, z) for x, z in outline], [(x, y + thick / 2, z) for x, z in inner]]
        if turn is not None:
            rings = [[tuple(turn @ Vector(p)) for p in ring] for ring in rings]
        self.loft(stuff, rings)

    def objects(self, name):
        made = []
        for stuff, bm in self.meshes.items():
            if not bm.faces:
                bm.free()
                continue
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            mesh = bpy.data.meshes.new("%s_%s" % (name, stuff))
            bm.to_mesh(mesh)
            bm.free()
            mesh.materials.append(self.stuff[stuff][0])
            obj = bpy.data.objects.new("%s_%s" % (name, stuff), mesh)
            bpy.context.scene.collection.objects.link(obj)
            made.append(obj)
        return made


# ---------------------------------------------------------------------- the parts of a sword

def hilt(s, cross_at, cross_wide, grip_from, pommel_at, pommel=0.03, grip="leather"):
    """A cross, a grip bound in leather and a pommel: the cross a round bar drawn down from a
    swell at the blade to a knob at each end."""
    s.rod("iron_round", (-0.02, 0, cross_at), (0.02, 0, cross_at), 0.0155, 0.0155, 10)
    for side in (-1.0, 1.0):
        end = side * cross_wide / 2.0
        s.rod("iron_round", (side * 0.02, 0, cross_at), (end - side * 0.016, 0, cross_at), 0.0155, 0.009, 10)
        s.rod("iron_round", (end - side * 0.016, 0, cross_at), (end - side * 0.008, 0, cross_at), 0.009, 0.0125, 10)
        s.rod("iron_round", (end - side * 0.008, 0, cross_at), (end, 0, cross_at), 0.0125, 0.0105, 10)
    top = cross_at - 0.011
    # a grip is what a hand closes on: an inch and a quarter thick at its swell, no more
    s.turned(grip, [(grip_from, 0.0135), (grip_from + (top - grip_from) * 0.35, 0.0165), (top - 0.02, 0.015), (top, 0.0135)], 10, squash=0.85)
    for n in range(3):   # the risers under the leather
        z = grip_from + (top - grip_from) * (n + 1) / 4.0
        s.turned(grip, [(z - 0.004, 0.016), (z, 0.0178), (z + 0.004, 0.016)], 10, squash=0.85)
    p = pommel
    s.turned("iron_round", [(pommel_at - p, 0.0), (pommel_at - p * 0.8, p * 0.62), (pommel_at - p * 0.1, p), (pommel_at + p * 0.5, p * 0.78),
                            (pommel_at + p * 0.85, p * 0.5), (grip_from + 0.002, p * 0.5)], 12)


def sword_blade(s, start, tip, wide, thick):
    long = tip - start
    s.blade("steel", [(start, wide, thick), (start + long * 0.55, wide * 0.86, thick * 0.9), (start + long * 0.88, wide * 0.62, thick * 0.7),
                      (tip - 0.035, wide * 0.3, thick * 0.5), (tip, 0, 0)])


def haft(s, bottom, top, r=0.0165, stuff="wood"):
    s.turned(stuff, [(bottom, r * 0.9), (bottom + 0.02, r), (top - 0.05, r * 0.9), (top, r * 0.85)], 8)


def langets(s, bottom, top, r=0.0215):
    s.turned("iron_round", [(bottom, r * 0.82), (bottom + 0.012, r), (top - 0.012, r), (top, r * 0.82)], 8)


# ---------------------------------------------------------------------- the weapons

def sword(s):
    sword_blade(s, 0.1, 0.92, 0.048, 0.008)
    hilt(s, 0.09, 0.2, -0.078, -0.095, 0.028)


def longsword(s):
    sword_blade(s, 0.086, 1.11, 0.05, 0.009)
    hilt(s, 0.075, 0.24, -0.195, -0.215, 0.03)


def greatsword(s):
    sword_blade(s, 0.09, 1.265, 0.058, 0.01)
    hilt(s, 0.078, 0.32, -0.235, -0.255, 0.034)


def estoc(s):
    s.blade("steel", [(0.086, 0.024, 0.02), (0.7, 0.02, 0.017), (1.1, 0.013, 0.011), (1.21, 0, 0)])
    hilt(s, 0.075, 0.26, -0.215, -0.235, 0.032)


def sabre(s):
    stations = []
    x, z = 0.0, 0.09
    for n in range(9):   # the blade curves back from its edge toward the point
        turn = 0.045 * n
        stations.append((z, 0.04 - n * 0.0022 if n < 8 else 0.0, 0.0075 - n * 0.0004, x))
        x -= math.sin(turn) * 0.1
        z += math.cos(turn) * 0.1
    s.blade("steel", stations, backed=True)
    s.block("brass", (0.13, 0.03, 0.02), (0, 0, 0.08))
    s.turned("leather", [(-0.07, 0.0135), (-0.02, 0.016), (0.07, 0.0145)], 10, squash=0.85)
    s.turned("brass", [(-0.105, 0.0), (-0.1, 0.017), (-0.08, 0.0205), (-0.068, 0.0155)], 10)


def knife(s):
    s.blade("iron", [(0.05, 0.028, 0.006), (0.2, 0.026, 0.005), (0.24, 0.014, 0.004, 0.005), (0.262, 0, 0, 0.012)], backed=True)
    s.block("iron", (0.05, 0.02, 0.014), (0, 0, 0.045))
    s.turned("wood", [(-0.06, 0.011), (-0.05, 0.0138), (0.0, 0.013), (0.038, 0.012)], 8, squash=0.8)


def seax(s):
    s.blade("steel", [(0.05, 0.04, 0.007, 0.004), (0.3, 0.042, 0.006, 0.004), (0.36, 0.022, 0.004, 0.014), (0.4, 0, 0, 0.024)], backed=True)
    s.turned("wood", [(-0.07, 0.0125), (-0.055, 0.015), (0.0, 0.014), (0.05, 0.0148)], 8, squash=0.8)
    s.turned("iron_round", [(0.044, 0.0162), (0.052, 0.0162)], 8, squash=0.8)


def rondel(s):
    s.turned("steel", [(0.05, 0.012), (0.2, 0.008), (0.3, 0.004), (0.32, 0.0)], 4)
    for z, r in ((0.045, 0.034), (-0.075, 0.03)):
        s.turned("iron_round", [(z - 0.007, r * 0.8), (z - 0.004, r), (z + 0.004, r), (z + 0.007, r * 0.8)], 12)
    s.turned("wood", [(-0.07, 0.012), (-0.015, 0.0142), (0.04, 0.012)], 8)


def axe(s):
    haft(s, -0.15, 0.63, 0.0165)
    s.plate("steel", [(-0.02, 0.475), (0.03, 0.47), (0.1, 0.445), (0.2, 0.385), (0.228, 0.5), (0.215, 0.63), (0.12, 0.6), (0.03, 0.6), (-0.02, 0.595)], 0.022, 0.014)
    s.turned("iron_round", [(0.46, 0.02), (0.47, 0.025), (0.6, 0.025), (0.61, 0.02)], 8, squash=0.75)


def spear(s):
    haft(s, -0.65, 1.36, 0.0155)
    s.turned("iron_round", [(1.3, 0.018), (1.36, 0.016), (1.43, 0.012)], 8)
    s.blade("steel", [(1.42, 0.02, 0.018), (1.47, 0.06, 0.014), (1.58, 0.046, 0.011), (1.68, 0.02, 0.006), (1.72, 0, 0)])
    s.block("iron", (0.09, 0.016, 0.016), (0, 0, 1.43))


def halberd(s):
    haft(s, -0.85, 1.27, 0.017)
    langets(s, 1.0, 1.2)
    s.plate("steel", [(0.0, 1.07), (0.06, 1.09), (0.19, 1.03), (0.218, 1.18), (0.19, 1.33), (0.06, 1.27), (0.0, 1.29)], 0.016)
    s.plate("steel", [(0.0, 1.15), (-0.05, 1.16), (-0.11, 1.125), (-0.118, 1.16), (-0.05, 1.23), (0.0, 1.24)], 0.014, 0.008)
    s.blade("steel", [(1.24, 0.05, 0.02), (1.4, 0.034, 0.014), (1.58, 0, 0)])


def cudgel(s):
    s.turned("club", [(-0.06, 0.0), (-0.055, 0.0155), (0.1, 0.0185), (0.4, 0.034), (0.5, 0.044), (0.55, 0.046), (0.575, 0.036), (0.588, 0.0)], 10)
    for z in (0.44, 0.5):   # iron bands round the head
        s.turned("iron_round", [(z - 0.012, 0.04 + (z - 0.44) * 0.1), (z + 0.012, 0.042 + (z - 0.44) * 0.1)], 10)


def mace(s):
    s.turned("iron_round", [(-0.08, 0.011), (-0.07, 0.014), (0.44, 0.0135), (0.58, 0.012), (0.6, 0.0)], 8)
    for n in range(7):
        s.plate("iron", [(0.012, 0.43), (0.046, 0.455), (0.056, 0.5), (0.046, 0.545), (0.012, 0.57)], 0.011, 0.006, turn=Matrix.Rotation(math.tau * n / 7, 3, "Z"))
    s.turned("iron_round", [(0.565, 0.02), (0.59, 0.024), (0.61, 0.012), (0.618, 0.0)], 8)
    s.turned("leather", [(-0.07, 0.0158), (0.03, 0.0155)], 8)
    s.turned("iron_round", [(0.03, 0.0185), (0.04, 0.0185)], 8)


def hammer(s):
    haft(s, -0.13, 0.6, 0.016)
    langets(s, 0.4, 0.53, 0.019)
    s.block("steel", (0.05, 0.05, 0.062), (0.0, 0, 0.56))
    s.block("steel", (0.05, 0.058, 0.058), (0.05, 0, 0.56))
    s.block("steel", (0.012, 0.064, 0.064), (0.08, 0, 0.56))
    s.plate("steel", [(-0.02, 0.535), (-0.145, 0.555), (-0.02, 0.588)], 0.03, 0.009)
    s.blade("steel", [(0.59, 0.03, 0.03), (0.68, 0, 0)])


def staff(s):
    haft(s, -0.5, 1.4, 0.0165)
    for a, b in ((1.34, 1.4), (-0.5, -0.44)):
        s.turned("iron_round", [(a, 0.0185), (b, 0.0185)], 8)


def fork(s):
    haft(s, -0.55, 1.35, 0.0155)
    s.turned("iron_round", [(1.28, 0.0185), (1.36, 0.0145)], 8)
    s.block("iron", (0.14, 0.02, 0.022), (0, 0, 1.365))
    for x in (-0.06, 0.0, 0.06):
        s.rod("iron", (x, 0, 1.37), (x * 0.92, 0, 1.67), 0.0075, 0.002, 5)


def bill(s):
    haft(s, -0.75, 1.27, 0.017)
    langets(s, 1.1, 1.24)
    s.plate("steel", [(-0.012, 1.2), (0.05, 1.2), (0.075, 1.36), (0.08, 1.46), (0.135, 1.5), (0.16, 1.45), (0.176, 1.5), (0.14, 1.572), (0.07, 1.585), (0.02, 1.55), (-0.012, 1.5)], 0.014, 0.01)
    s.plate("steel", [(-0.01, 1.33), (-0.11, 1.36), (-0.01, 1.39)], 0.014, 0.006)
    s.plate("steel", [(-0.014, 1.5), (0.02, 1.52), (0.004, 1.7)], 0.014, 0.006)


def poleaxe(s):
    haft(s, -0.75, 1.36, 0.0175)
    langets(s, 1.05, 1.27)
    s.plate("steel", [(0.02, 1.25), (0.07, 1.24), (0.16, 1.2), (0.176, 1.3), (0.16, 1.4), (0.07, 1.36), (0.02, 1.35)], 0.016)
    s.block("steel", (0.06, 0.05, 0.05), (-0.045, 0, 1.3))
    s.block("steel", (0.03, 0.062, 0.062), (-0.085, 0, 1.3))
    s.blade("steel", [(1.34, 0.045, 0.03), (1.48, 0.03, 0.02), (1.61, 0, 0)])
    s.turned("iron_round", [(0.36, 0.025), (0.37, 0.045), (0.38, 0.025)], 10)   # the rondel that guards the forward hand


WEAPONS = {"sword": sword, "longsword": longsword, "greatsword": greatsword, "estoc": estoc, "sabre": sabre, "knife": knife, "seax": seax,
           "rondel": rondel, "axe": axe, "spear": spear, "halberd": halberd, "cudgel": cudgel, "mace": mace, "hammer": hammer, "staff": staff,
           "fork": fork, "bill": bill, "poleaxe": poleaxe}


# ---------------------------------------------------------------------- the shields

THICK = 0.03
BAR_OFF = 0.09      # metres the bar's middle stands behind the board's back
ARM_SLOPE = 20.0    # degrees the forearm slopes down from the bar toward the elbow


def _round(r, n=32):
    return [(r * math.cos(math.tau * k / n), r * math.sin(math.tau * k / n)) for k in range(n)]


def _kite():
    top = [(0.25 * math.cos(math.pi * k / 12), 0.25 + 0.25 * math.sin(math.pi * k / 12)) for k in range(13)]
    left = [(-0.25 * (1.0 - (k / 10.0) ** 1.6), 0.25 - 0.86 * k / 10.0) for k in range(1, 11)]
    return top + left + [(-x, z) for x, z in left[-2::-1]]


def _heater():
    left = [(-0.28 * math.cos(math.pi / 2 * (k / 10.0)) ** 0.75, 0.04 - 0.44 * k / 10.0) for k in range(0, 11)]
    return [(0.28, 0.3), (-0.28, 0.3)] + left + [(-x, z) for x, z in left[-2::-1]]


def shield(s, shape):
    outline = {"buckler": _round(0.16, 24), "round": _round(0.37), "kite": _kite(), "heater": _heater()}[shape]
    metal = shape == "buckler"
    body = "steel" if metal else "boards"
    s.loft(body, [[(x, -THICK / 2 + 0.003, z) for x, z in outline], [(x, THICK / 2, z) for x, z in outline]])
    s.loft("steel" if metal else "face", [[(x * 0.985, -THICK / 2 - 0.002, z * 0.985) for x, z in outline], [(x * 0.985, -THICK / 2 + 0.004, z * 0.985) for x, z in outline]])
    for a, b in zip(outline, outline[1:] + outline[:1]):   # the rim: iron on a round shield, rawhide on the rest
        s.rod("iron_round" if shape in ("round", "buckler") else "rim", (a[0], 0, a[1]), (b[0], 0, b[1]), THICK / 2 + 0.004, THICK / 2 + 0.004, 6)
    if shape in ("round", "buckler"):
        r = 0.075 if shape == "round" else 0.055
        s.turned("iron_round", [(-THICK / 2 - 0.002, r * 1.25), (-THICK / 2 - 0.008, r * 1.2), (-THICK / 2 - 0.012, r), (-THICK / 2 - r * 0.55, r * 0.8),
                                (-THICK / 2 - r * 0.85, r * 0.45), (-THICK / 2 - r * 0.95, 0.0)], 14, axis="y")
    if shape == "round":
        for k in range(8):   # the rivets that hold the boss
            a = math.tau * (k + 0.5) / 8
            s.turned("iron_round", [(-THICK / 2 - 0.002, 0.008), (-THICK / 2 - 0.009, 0.006), (-THICK / 2 - 0.011, 0.0)], 6, at=(0.085 * math.cos(a), 0.085 * math.sin(a)), axis="y")
    top = {"buckler": 0.16, "round": 0.37, "kite": 0.5, "heater": 0.3}[shape]
    front = -THICK / 2 - 0.004
    if not metal:   # the marks a side paints on it: the game shows the one it wants, in its colour
        s.block("cross", (0.07, 0.004, top * 1.7), (0, front, top * 0.05 - 0.05))
        s.block("cross", (top * 0.9, 0.004, 0.07), (0, front - 0.0005, top * 0.35))
        s.block("fess", (0.4 if shape == "kite" else top * 1.25, 0.004, 0.09), (0, front, top * 0.25))   # no wider than the shield is there
    back = THICK / 2
    # Every shield is held the same way (the game's ViewHold.SHIELD_BAR): an upright bar stands
    # off the board's back for the left hand, the forearm lies along the board behind it with the
    # back of the hand to the board, and a strap holds the forearm down. The bar stands a hand
    # and a forearm's thickness off.
    s.rod("leather", (0, back + BAR_OFF, -0.062), (0, back + BAR_OFF, 0.062), 0.014, 0.014, 8)
    for end in (-1.0, 1.0):   # the irons that hold it off the board
        s.block("iron", (0.026, BAR_OFF + 0.012, 0.012), (0, back + (BAR_OFF + 0.012) / 2, end * 0.068))
    if shape != "buckler":   # a buckler is held in the fist alone
        lies = Matrix.Rotation(math.radians(ARM_SLOPE), 3, "Y")   # the forearm runs out and down from the bar
        at = lies @ Vector((0.215, 0, 0))
        s.block("leather", (0.04, 0.006, 0.13), (at.x, back + BAR_OFF + 0.004, at.z), lies)
        for side in (-1.0, 1.0):
            leg = lies @ Vector((0.215, 0, side * 0.062))
            s.block("leather", (0.04, BAR_OFF + 0.004, 0.006), (leg.x, back + (BAR_OFF + 0.004) / 2, leg.z), lies)


SHIELDS = ("buckler", "round", "kite", "heater")


def main(out_dir, names):
    os.makedirs(out_dir, exist_ok=True)
    stuff = materials()
    for name in names or list(WEAPONS) + ["shield_" + shape for shape in SHIELDS]:
        smith = Smith(stuff)
        if name.startswith("shield_"):
            shield(smith, name[len("shield_"):])
        else:
            WEAPONS[name](smith)
        house.write(smith.objects(name), out_dir, name, smooth=ROUND)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(house.ROOT, "assets", "gear"), args[1].split(",") if len(args) > 1 else [])
