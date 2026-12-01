"""Forges trees: a trunk and boughs grown limb from limb in photographed bark, and leaves as
cards of a leafy spray painted here. Broadleaf trees in leaf, the same bare and dead or charred by
a fire nearby, and firs hung with boughs.

Run: blender --background --python forge/tree.py -- assets/world [name,name]
Writes assets/world/<name>.gltf and .bin beside the houses, sharing assets/world/tex with them.
The leaf and needle cards are pictures with holes: the game cuts them out (ForgedPiece).
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house

BARK_TILE = 1.3   # metres one tile of the bark covers


# ---------------------------------------------------------------------- pictures

def _cut_out(name, rgba):
    """An image with holes in it, from an (h, w, 4) array."""
    h, w, _ = rgba.shape
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.alpha_mode = "STRAIGHT"
    img.pixels = np.clip(rgba, 0, 1).astype(np.float32).ravel()
    img.pack()
    return img


def _spray(seed, size=512, turning=0.0):
    """A spray of leaves on their twigs, seen flat: the picture every leaf card carries.
    turning: how many of the leaves have gone yellow and brown, 0 to 1."""
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size, 4), dtype=np.float32)
    out[..., :3] = (0.2, 0.3, 0.12)   # the colour that bleeds at a leaf's edge when the picture is shrunk
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)

    def blob(cx, cy, long, wide, turn, colour, rib):
        dx, dy = xs - cx, ys - cy
        u = dx * math.cos(turn) + dy * math.sin(turn)
        v = -dx * math.sin(turn) + dy * math.cos(turn)
        inside = (u / long) ** 2 + (v / (wide * (1.0 - 0.35 * u / long))) ** 2 < 1.0
        shade = 0.82 + 0.3 * (u / long) * 0.5 + 0.12 * np.sign(v)   # lighter to the tip, one half catching more light
        shade = np.where(np.abs(v) < rib, shade * 1.25, shade)
        out[inside, :3] = (np.array(colour)[None, :] * shade[inside][:, None])
        out[inside, 3] = 1.0

    middle = size / 2.0
    for twig in range(9):
        heading = math.tau * twig / 9 + rng.uniform(-0.25, 0.25)
        reach = rng.uniform(0.3, 0.47) * size
        for step in range(40):   # the twig itself
            t = step / 39.0
            x, y = middle + math.cos(heading) * reach * t, middle + math.sin(heading) * reach * t
            blob(x, y, 4.0, 2.0 * (1.0 - 0.6 * t) + 0.8, heading, (0.2, 0.15, 0.1), 0.0)
        for leaf in range(15):
            t = rng.uniform(0.12, 1.0)
            x, y = middle + math.cos(heading) * reach * t, middle + math.sin(heading) * reach * t
            side = heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.2)
            long = rng.uniform(15.0, 23.0)
            if rng.random() < turning:
                colour = (rng.uniform(0.45, 0.6), rng.uniform(0.3, 0.42), rng.uniform(0.06, 0.12))
            else:
                green = rng.uniform(0.75, 1.15)
                colour = (0.16 * green, 0.3 * green, 0.09 * green)
            blob(x + math.cos(side) * long, y + math.sin(side) * long, long, long * rng.uniform(0.36, 0.46), side, colour, 0.9)
    return out


def _needles():
    """The game's own fir bough, its paper white made a hole."""
    img = bpy.data.images.load(os.path.join(house.ROOT, "assets", "drawn", "firt.png"))
    w, h = img.size
    rgba = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4).copy()
    bpy.data.images.remove(img)
    white = rgba[..., :3].min(axis=-1) > 0.9
    rgba[..., 3] = np.where(white, 0.0, rgba[..., 3])
    rgba[white, :3] = (0.1, 0.2, 0.1)
    return rgba


def materials():
    """name -> material."""
    bark = house._photo("pine_bark_diff.jpg")
    grey = bark.mean(axis=-1, keepdims=True)
    relief = house._image("bark_n", house._photo("pine_bark_nor.jpg"), "Non-Color")
    return {
        "bark": house._material("bark", house._image("bark", (bark * 0.5 + grey * 0.5) * np.array((0.8, 0.74, 0.66))[None, None, :]), relief, 0.95),
        "char": house._material("char", house._image("char", grey * np.array((0.16, 0.15, 0.15))[None, None, :]), relief, 0.8),
        "leaf": house._material("leaf", _cut_out("leaf", _spray(3, turning=0.12)), None, 0.8),
        "leaf_turned": house._material("leaf_turned", _cut_out("leaf_turned", _spray(5, turning=0.75)), None, 0.8),
        "needle": house._material("needle", _cut_out("needle", _needles()), None, 0.9),
    }


# ---------------------------------------------------------------------- growing

class Grower:
    """Gathers a tree's limbs and its cards, one mesh for each material."""

    def __init__(self, stuff, seed):
        self.stuff = stuff
        self.meshes = {name: bmesh.new() for name in stuff}
        self.uv = {name: bm.loops.layers.uv.new("uv") for name, bm in self.meshes.items()}
        self.rng = random.Random(seed)

    def limb(self, stuff, a, b, r0, r1, sides):
        """A length of trunk or bough from a to b, tapering from r0 to r1."""
        bm, uv = self.meshes[stuff], self.uv[stuff]
        along = (b - a).normalized()
        side = along.cross(Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0))).normalized()
        other = along.cross(side)
        rings = []
        for at, r in ((a, r0), (b, r1)):
            rings.append([bm.verts.new(at + (side * math.cos(math.tau * k / sides) + other * math.sin(math.tau * k / sides)) * r) for k in range(sides)])
        long = (b - a).length
        for k in range(sides):
            n = (k + 1) % sides
            face = bm.faces.new((rings[0][k], rings[0][n], rings[1][n], rings[1][k]))
            around = math.tau * max(r0, 0.06) / BARK_TILE
            for loop, (u, v) in zip(face.loops, ((k, 0.0), (k + 1, 0.0), (k + 1, long), (k, long))):
                loop[uv].uv = (u / sides * max(1.0, round(around)), v / BARK_TILE)

    def card(self, stuff, centre, across, up, picture=(0.0, 0.0, 1.0, 1.0)):
        """A flat card showing a picture (or the part of it from u0, v0 to u1, v1), seen from both sides."""
        bm, uv = self.meshes[stuff], self.uv[stuff]
        u0, v0, u1, v1 = picture
        corners = [centre - across - up, centre + across - up, centre + across + up, centre - across + up]
        face = bm.faces.new([bm.verts.new(p) for p in corners])
        for loop, at in zip(face.loops, ((u0, v0), (u1, v0), (u1, v1), (u0, v1))):
            loop[uv].uv = at

    def objects(self, name):
        made = []
        for stuff, bm in self.meshes.items():
            if not bm.faces:
                bm.free()
                continue
            mesh = bpy.data.meshes.new("%s_%s" % (name, stuff))
            bm.to_mesh(mesh)
            bm.free()
            mesh.materials.append(self.stuff[stuff])
            obj = bpy.data.objects.new("%s_%s" % (name, stuff), mesh)
            bpy.context.scene.collection.objects.link(obj)
            made.append(obj)
        return made


def _aside(way, lean, about):
    """A way turned lean radians off itself, toward a side chosen by about (radians round it)."""
    side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0))).normalized()
    side = Matrix.Rotation(about, 3, way) @ side
    return (way * math.cos(lean) + side * math.sin(lean)).normalized()


class Broadleaf:
    """An oak or an ash, or what you will: its sizes, and whether it is in leaf."""
    height = 4.6          # of the trunk and its leading shoot, before the boughs take over
    girth = 0.26          # the trunk's radius at the ground
    spread = 0.95         # how far the boughs lean out from what bears them, radians
    reach = 0.72          # each bough's length as a share of what bears it
    depth = 3             # limbs upon limbs
    wood = "bark"
    leaf = "leaf"         # or None: bare
    leaf_size = 1.0       # its sprays, against an oak's seen close
    sprays = 3            # how many at each twig's end
    sides = (8, 6, 4)     # how round the trunk, a bough and a twig are
    seed = 1


def broadleaf(c, g):
    rng = g.rng

    def grow(start, way, long, thick, depth):
        steps = 5 if depth == 0 else 4
        at = start
        for step in range(steps):
            way = (way + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.3, 0.6))) * (0.12 if depth == 0 else 0.22)).normalized()
            end = at + way * long / steps
            r0 = thick * (1.0 - 0.45 * step / steps)
            r1 = thick * (1.0 - 0.45 * (step + 1) / steps)
            g.limb(c.wood, at, end, r0, r1, c.sides[min(depth, 2)])
            at = end
            share = (step + 1) / steps
            if depth < c.depth and share > (0.45 if depth == 0 else 0.3):
                for _ in range(2 if depth == 0 or step == steps - 1 else 1):
                    grow(at, _aside(way, c.spread * rng.uniform(0.7, 1.15), rng.uniform(0, math.tau)), long * c.reach * rng.uniform(0.8, 1.1), r1 * 0.62, depth + 1)
            if c.leaf and depth >= c.depth - 1 and share > 0.3:
                for _ in range(c.sprays if depth == c.depth else 1):
                    size = rng.uniform(0.55, 0.85) * c.leaf_size
                    turn = Matrix.Rotation(rng.uniform(0, math.tau), 3, "Z") @ Matrix.Rotation(rng.uniform(-1.1, 1.1), 3, "X")
                    g.card(c.leaf, at + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(-0.1, 0.35))) * c.leaf_size, turn @ Vector((size, 0, 0)), turn @ Vector((0, 0, size)))

    grow(Vector((0, 0, -0.1)), Vector((0, 0, 1)), c.height, c.girth, 0)
    for k in range(5):   # the roots spreading at the foot
        out = Vector((math.cos(math.tau * k / 5 + rng.random()), math.sin(math.tau * k / 5 + rng.random()), 0))
        g.limb(c.wood, Vector((0, 0, 0.35)) + out * c.girth * 0.5, out * c.girth * 2.4 + Vector((0, 0, -0.08)), c.girth * 0.42, c.girth * 0.14, 5)


class Fir:
    height = 11.0
    girth = 0.2
    wood = "bark"
    seed = 1


def fir(c, g):
    rng = g.rng
    steps = 7
    at = Vector((0, 0, -0.1))
    for step in range(steps):
        end = Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), c.height * (step + 1) / steps))
        g.limb(c.wood, at, end, c.girth * (1.0 - 0.9 * step / steps), c.girth * (1.0 - 0.9 * (step + 1) / steps), 7)
        at = end
    z = 2.2
    while z < c.height - 0.3:
        share = (z - 2.2) / (c.height - 2.2)
        long = 2.6 * (1.0 - share) ** 0.8 + 0.35
        for k in range(6):   # a whorl of boughs, each hanging a little
            about = math.tau * k / 6 + rng.uniform(-0.3, 0.3) + z
            out = Vector((math.cos(about), math.sin(about), 0))
            droop = rng.uniform(0.22, 0.42)
            way = (out * math.cos(droop) - Vector((0, 0, 1)) * math.sin(droop)).normalized()
            side = out.cross(Vector((0, 0, 1))).normalized()
            start = Vector((0, 0, z + rng.uniform(-0.15, 0.15)))
            g.limb(c.wood, start, start + way * long * 0.8, 0.035, 0.012, 3)
            # the bough's needles hang from it: the picture's top edge along the bough
            for tilt in (0.0, 1.2):
                hang = (Matrix.Rotation(tilt, 3, way) @ Vector((0, 0, -1))).normalized()
                g.card("needle", start + way * long * 0.5 + hang * long * 0.2, way * long * 0.5, -hang * long * 0.2)
            g.card("needle", start + way * long * 0.5, way * long * 0.5, side * long * 0.3)
        z += 0.62 + 0.25 * (1.0 - share)
    g.card("needle", Vector((0, 0, c.height - 0.3)), Vector((0.35, 0, 0)), Vector((0, 0, 0.6)), (0.0, 1.0, 1.0, 0.0))
    g.card("needle", Vector((0, 0, c.height - 0.3)), Vector((0, 0.35, 0)), Vector((0, 0, 0.6)), (0.0, 1.0, 1.0, 0.0))


def _kind(base, **changes):
    return type(base.__name__, (base,), changes)


TREES = {
    "oak_a": (broadleaf, _kind(Broadleaf, seed=11)),
    "oak_b": (broadleaf, _kind(Broadleaf, seed=23, height=5.4, girth=0.32, spread=0.85)),
    "ash_a": (broadleaf, _kind(Broadleaf, seed=31, height=6.2, girth=0.2, spread=0.6, reach=0.66, leaf="leaf_turned")),
    "sapling": (broadleaf, _kind(Broadleaf, seed=37, height=2.6, girth=0.08, spread=0.7, depth=2)),
    "dead_a": (broadleaf, _kind(Broadleaf, seed=41, leaf=None, height=4.4)),
    "dead_b": (broadleaf, _kind(Broadleaf, seed=43, leaf=None, height=5.0, spread=0.8, depth=2)),
    "charred_a": (broadleaf, _kind(Broadleaf, seed=47, leaf=None, wood="char", depth=2)),
    "charred_b": (broadleaf, _kind(Broadleaf, seed=53, leaf=None, wood="char", height=3.6, depth=2, reach=0.6)),
    "fir_a": (fir, _kind(Fir, seed=61)),
    "fir_b": (fir, _kind(Fir, seed=67, height=8.0, girth=0.16)),
    # the same trees for the forest beyond a map's edge, seen from far off and in their thousands: fewer limbs, larger sprays
    "oak_far": (broadleaf, _kind(Broadleaf, seed=71, depth=2, leaf_size=2.3, sprays=4, sides=(6, 4, 3))),
    "oak_far_b": (broadleaf, _kind(Broadleaf, seed=73, height=5.4, girth=0.32, spread=0.85, depth=2, leaf_size=2.3, sprays=4, sides=(6, 4, 3))),
    "ash_far": (broadleaf, _kind(Broadleaf, seed=79, height=6.2, girth=0.2, spread=0.6, reach=0.66, leaf="leaf_turned", depth=2, leaf_size=2.1, sprays=4, sides=(6, 4, 3))),
    "dead_far": (broadleaf, _kind(Broadleaf, seed=83, leaf=None, height=5.0, spread=0.8, depth=2, sides=(6, 4, 3))),
}


def main(out_dir, names):
    stuff = materials()
    for name in names or list(TREES):
        grow, kind = TREES[name]
        grower = Grower(stuff, kind.seed)
        grow(kind, grower)
        house.write(grower.objects(name), out_dir, name, smooth=("bark", "char"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(house.ROOT, "assets", "world"), args[1].split(",") if len(args) > 1 else [])
