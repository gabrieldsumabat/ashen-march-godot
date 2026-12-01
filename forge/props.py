"""Forges the things that stand about a village, in the houses' own timber, stone and iron: fences
whole and broken, a well, a cart upright and one thrown over, heaps of what a burnt house leaves,
a grave, a bridge.

Run: blender --background --python forge/props.py -- assets/world [name,name]
Writes assets/world/<name>.gltf and .bin beside the houses, sharing assets/world/tex with them.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house


class Set:
    """A builder's boxes, all moved and turned together: for a thing made upright, then tipped."""

    def __init__(self, b, moved):
        self.b = b
        self.moved = moved
        self.rng = b.rng

    def box(self, stuff, size, centre, turn=None, grain=None, rough=0.0):
        self.b.box(stuff, size, self.moved @ Vector(centre), self.moved.to_3x3() @ (turn or Matrix.Identity(3)).to_3x3(), grain=grain, rough=rough)


def fence(b, broken=False):
    """Three metres of post and rail, along x from its middle. broken: a post leaning, a rail down."""
    for x in (-1.5, 0.0, 1.5):
        lean = Matrix.Rotation(math.radians(b.rng.uniform(8, 16)), 3, "X") if broken and x == 0.0 else None
        b.box("timber", (0.11, 0.11, 1.25), (x, 0.0, 0.55), lean, grain=2, rough=2.5)
    for z, fallen in ((0.45, False), (0.9, broken)):
        for x in (-0.75, 0.75):
            if fallen and x > 0.0:
                b.box("planks", (1.5, 0.035, 0.12), (x + 0.2, 0.25, 0.08), Matrix.Rotation(0.5, 3, "Z") @ Matrix.Rotation(1.5, 3, "X"), grain=0)
            elif fallen:
                b.box("planks", (1.5, 0.035, 0.12), (x, 0.03, z - 0.2), Matrix.Rotation(math.radians(-16), 3, "Y"), grain=0, rough=2.0)
            else:
                b.box("planks", (1.56, 0.035, 0.12), (x, 0.07, z), grain=0, rough=1.5)


def well(b):
    """A ring of stone, two posts, a roller between them and a little board roof."""
    stones = 18
    for k in range(stones):   # each stone as wide as its share of the ring and a little more, so none gapes
        about = math.tau * k / stones
        out = Vector((math.cos(about), math.sin(about), 0.0))
        round_it = Matrix.Rotation(about, 3, "Z")
        tall = 0.8 + b.rng.uniform(-0.03, 0.03)
        b.box("stone", (0.34, math.tau * 1.12 / stones + 0.04, tall), out * 0.95 + Vector((0, 0, tall / 2.0)), round_it)
        b.box("blocks", (0.42, math.tau * 1.16 / stones + 0.03, 0.09), out * 0.95 + Vector((0, 0, tall + 0.04)), round_it, rough=1.0)
    for side in (-1.0, 1.0):
        b.box("timber", (0.14, 0.14, 2.3), (side * 1.12, 0.0, 1.15), grain=2, rough=1.0)
        b.box("planks", (2.7, 0.03, 0.75), (0.0, side * 0.3, 2.42), Matrix.Rotation(side * math.radians(38), 3, "X"), grain=1)
    b.box("timber", (2.2, 0.14, 0.14), (0.0, 0.0, 1.55), grain=0)
    b.box("timber", (0.1, 0.1, 0.5), (1.3, 0.0, 1.55), Matrix.Rotation(0.6, 3, "X"), grain=2)
    b.box("iron", (0.02, 0.02, 0.45), (0.0, 0.0, 1.27))
    b.box("planks", (0.28, 0.28, 0.3), (0.0, 0.0, 0.92), rough=4.0)   # the bucket, hung over the shaft
    b.box("iron", (1.5, 1.5, 0.02), (0.0, 0.0, 0.3))   # the dark of the shaft


def _cart_wheel(b, centre, lying=False):
    turn = Matrix.Rotation(math.pi / 2, 3, "Y") if lying else Matrix.Identity(3)
    for k in range(12):
        about = math.tau * (k + 0.5) / 12
        b.box("timber", (0.07, 0.31, 0.08), Vector(centre) + turn @ Vector((0, 0.55 * math.cos(about), 0.55 * math.sin(about))),
              turn @ Matrix.Rotation(about + math.pi / 2, 3, "X"), grain=1)
    for k in range(4):
        b.box("timber", (0.05, 1.08, 0.06), centre, turn @ Matrix.Rotation(math.pi * k / 4, 3, "X"), grain=1)
    b.box("timber", (0.16, 0.2, 0.2), centre, turn, grain=0)


def cart(b, wrecked=False):
    """A two-wheeled farm cart, its shafts on the ground. wrecked: thrown on its side, a wheel
    off and its load of sacks spilt."""
    s = Set(b, Matrix.Translation((0, 0, 0.62)) @ Matrix.Rotation(math.radians(78), 4, "Y") if wrecked else Matrix.Identity(4))
    s.box("planks", (1.15, 2.3, 0.05), (0, 0, 0.72), grain=1, rough=0.5)
    for side in (-1.0, 1.0):
        s.box("planks", (0.04, 2.3, 0.42), (side * 0.56, 0, 0.95), grain=1, rough=1.0)
        s.box("timber", (0.07, 2.2, 0.07), (side * 0.42, 1.9, 0.5), Matrix.Rotation(math.radians(-11), 3, "X"), grain=1)
        if not (wrecked and side > 0):
            _cart_wheel(s, (side * 0.72, 0, 0.6))
    s.box("planks", (1.12, 0.04, 0.42), (0, -1.13, 0.95), grain=0)
    s.box("timber", (1.6, 0.1, 0.1), (0, 0, 0.6), grain=0)
    if wrecked:
        _cart_wheel(b, (1.5, 0.9, 0.06), lying=True)
        for n in range(5):
            b.box("daub", (0.6, 0.38, 0.24), (-1.0 - 0.35 * (n % 2), -0.8 + 0.5 * n, 0.12 + 0.2 * (n == 2)), Matrix.Rotation(b.rng.uniform(0, 3), 3, "Z"), rough=6.0)


def rubble(b, beams=4):
    """What is left where a wall came down: stones in a heap, charred timbers across them."""
    for n in range(26):
        out = b.rng.uniform(0, 1.5) ** 1.0
        about = b.rng.uniform(0, math.tau)
        size = b.rng.uniform(0.18, 0.42)
        b.box("stone" if n % 3 else "blocks", (size * 1.3, size, size * 0.8),
              (out * math.cos(about), out * math.sin(about), max(0.05, (1.5 - out) * 0.3 * b.rng.uniform(0.3, 1.0))),
              Matrix.Rotation(b.rng.uniform(0, 3), 3, "Z") @ Matrix.Rotation(b.rng.uniform(-0.5, 0.5), 3, "X"))
    for n in range(beams):
        b.box("timber", (b.rng.uniform(1.4, 2.6), 0.13, 0.13), (b.rng.uniform(-0.6, 0.6), b.rng.uniform(-0.6, 0.6), b.rng.uniform(0.3, 0.55)),
              Matrix.Rotation(b.rng.uniform(0, 3), 3, "Z") @ Matrix.Rotation(b.rng.uniform(-0.35, 0.35), 3, "Y"), grain=0)


BRIDGE_LONG = 12.0
BRIDGE_WIDE = 3.4


def bridge(b):
    """A timber bridge, along x from its middle: a deck of planks on three beams, carried over
    the water on three trestles, a rail down each side. Its deck is level with the ground."""
    for n in range(int(BRIDGE_LONG / 0.5)):
        b.box("planks", (0.48, BRIDGE_WIDE, 0.07), (-BRIDGE_LONG / 2.0 + 0.25 + n * 0.5, 0.0, 0.0), grain=1, rough=0.6)
    for y in (-BRIDGE_WIDE / 2.0 + 0.3, 0.0, BRIDGE_WIDE / 2.0 - 0.3):
        b.box("timber", (BRIDGE_LONG, 0.2, 0.24), (0.0, y, -0.155), grain=0)
    for x in (-4.0, 0.0, 4.0):
        b.box("timber", (0.18, BRIDGE_WIDE, 0.18), (x, 0.0, -0.36), grain=1)
        for side in (-1.0, 1.0):
            b.box("timber", (0.22, 0.22, 2.6), (x, side * (BRIDGE_WIDE / 2.0 - 0.2), -0.25), grain=2, rough=1.0)
            b.box("timber", (0.1, 1.3, 0.1), (x, side * 0.9, -0.8), Matrix.Rotation(side * math.radians(40), 3, "X"), grain=1)
    for side in (-1.0, 1.0):
        for x in (-BRIDGE_LONG / 2.0 + 0.2, BRIDGE_LONG / 2.0 - 0.2):
            b.box("timber", (0.2, 0.2, 1.1), (x, side * (BRIDGE_WIDE / 2.0 - 0.2), 0.52), grain=2, rough=1.5)
        for z in (0.55, 0.98):
            b.box("planks", (BRIDGE_LONG - 0.3, 0.05, 0.12), (0.0, side * (BRIDGE_WIDE / 2.0 - 0.2), z), grain=0, rough=0.4)


def grave(b):
    """Turned earth and a cross of two sticks."""
    b.box("earth", (0.8, 1.9, 0.22), (0, 0, 0.05), rough=3.0)
    b.box("earth", (0.55, 1.5, 0.16), (0, 0, 0.18), rough=4.0)
    b.box("timber", (0.07, 0.05, 1.0), (0, 1.0, 0.45), grain=2, rough=4.0)
    b.box("timber", (0.5, 0.05, 0.07), (0, 1.0, 0.68), grain=0, rough=5.0)


PROPS = {
    "fence": (lambda b: fence(b), 3),
    "fence_broken": (lambda b: fence(b, True), 5),
    "well": (well, 7),
    "cart": (lambda b: cart(b), 9),
    "cart_wreck": (lambda b: cart(b, True), 11),
    "rubble_a": (lambda b: rubble(b), 13),
    "rubble_b": (lambda b: rubble(b, 7), 17),
    "grave": (grave, 19),
    "bridge": (bridge, 23),
}


class _Standing:
    """What the houses' weathering needs to know of a thing that is no house."""
    plinth = 0.0
    storey = 1.0
    width = 2.0
    pitch = 45.0
    burnt = False


def main(out_dir, names):
    stuff = house.materials()
    for name in names or list(PROPS):
        make, seed = PROPS[name]
        charred = type("Charred", (_Standing,), {"burnt": name.startswith("rubble"), "storey": -3.0})
        builder = house.Builder(stuff, seed, house.weathering(charred if name.startswith("rubble") else _Standing))
        make(builder)
        house.write(builder.objects(name), out_dir, name)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(house.ROOT, "assets", "world"), args[1].split(",") if len(args) > 1 else [])
