"""Forges the works that stand round a village, in the houses' own stone and timber: a castle's
curtain wall and its towers, a palisade and its corner tower, yard and precinct walls, the cut
face of a quarry and the spoil thrown down before it, a lime kiln, a charcoal burner's clamp, a
post mill, a lean-to, and the hatch of a cellar.

A length of wall runs along x from its middle, as a length of fence does (forge/props.py), so a
line of them stands end to end (VillagePlan.WALLS says how long each is).

Run: blender --background --python forge/works.py -- assets/world [name,name]
Writes assets/world/<name>.gltf and .bin beside the houses, sharing assets/world/tex with them.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import house

CURTAIN_LONG = 6.0
CURTAIN_HIGH = 5.2
CURTAIN_THICK = 1.4
PALISADE_LONG = 4.0
YARD_LONG = 4.0
PRECINCT_LONG = 6.0
ROCK_LONG = 6.0
SPOIL_LONG = 4.0


def _merlons(b, long, thick, top, stuff="stone"):
    """Merlons along the top of a wall, a gap between each two."""
    count = max(1, int(long / 1.5))
    for k in range(count):
        x = -long / 2.0 + long * (k + 0.5) / count
        b.box(stuff, (long / count * 0.56, thick, 0.8), (x, 0.0, top + 0.4))
        b.box("blocks", (long / count * 0.56 + 0.06, thick + 0.06, 0.08), (x, 0.0, top + 0.84))


def curtain(b, long=CURTAIN_LONG):
    """A length of a castle's curtain wall (six metres, whole): rubble on a dressed footing, a
    string course under the wall walk, merlons on top."""
    b.box("stone", (long, CURTAIN_THICK, CURTAIN_HIGH), (0.0, 0.0, CURTAIN_HIGH / 2.0))
    b.box("blocks", (long + 0.02, CURTAIN_THICK + 0.24, 0.5), (0.0, 0.0, 0.25))
    b.box("blocks", (long + 0.02, CURTAIN_THICK + 0.12, 0.14), (0.0, 0.0, CURTAIN_HIGH - 0.07))
    _merlons(b, long, CURTAIN_THICK, CURTAIN_HIGH)


def curtain_tower(b):
    """A square wall tower standing a storey over the curtain, battlemented, a slit in each face."""
    side, high = 5.6, 8.4
    b.box("stone", (side, side, high), (0.0, 0.0, high / 2.0))
    b.box("blocks", (side + 0.3, side + 0.3, 0.6), (0.0, 0.0, 0.3))
    b.box("blocks", (side + 0.16, side + 0.16, 0.16), (0.0, 0.0, high - 0.08))
    for k in range(int(high / 0.34)):   # the corners, long and short by turns
        long = 0.6 if k % 2 else 0.36
        for sx in (-1.0, 1.0):
            for sy in (-1.0, 1.0):
                b.box("blocks", (long, 0.4, 0.3), (sx * (side / 2.0 - long / 2.0 + 0.03), sy * (side / 2.0 - 0.17), k * 0.34 + 0.15))
    for turn in range(4):
        about = Matrix.Rotation(math.pi / 2.0 * turn, 3, "Z")
        b.box("iron", (0.16, 0.06, 1.2), about @ Vector((0.0, -side / 2.0 - 0.01, 5.6)), about)
        for k in range(3):
            x = -side / 2.0 + side * (k + 0.5) / 3.0
            b.box("stone", (side / 3.0 * 0.56, 0.5, 0.8), about @ Vector((x, -side / 2.0 + 0.25, high + 0.4)), about)
            b.box("blocks", (side / 3.0 * 0.56 + 0.06, 0.56, 0.08), about @ Vector((x, -side / 2.0 + 0.25, high + 0.84)), about)


def round_tower(b):
    """A round tower, as the newest castles have at their gates and corners: a drum of rubble on
    a spreading foot, a ring of merlons."""
    radius, high, sides = 2.7, 8.8, 14
    wide = 2.0 * radius * math.tan(math.pi / sides) + 0.04
    for k in range(sides):
        about = math.tau * k / sides
        out = Vector((math.cos(about), math.sin(about), 0.0))
        turn = Matrix.Rotation(about, 3, "Z")
        b.box("stone", (radius, wide, high), out * (radius / 2.0) + Vector((0, 0, high / 2.0)), turn)
        b.box("blocks", (0.5, wide + 0.12, 0.7), out * (radius - 0.1) + Vector((0, 0, 0.35)), turn)
        b.box("blocks", (0.3, wide + 0.06, 0.16), out * (radius - 0.08) + Vector((0, 0, high - 0.08)), turn)
        if k % 2 == 0:
            b.box("stone", (0.5, wide * 0.9, 0.8), out * (radius - 0.25) + Vector((0, 0, high + 0.4)), turn)
            b.box("blocks", (0.56, wide * 0.9 + 0.06, 0.08), out * (radius - 0.25) + Vector((0, 0, high + 0.84)), turn)
    for k in (1, 6, 10):
        about = math.tau * k / sides
        b.box("iron", (0.06, 0.16, 1.2), Vector((math.cos(about), math.sin(about), 0.0)) * (radius + 0.01) + Vector((0, 0, 5.4)), Matrix.Rotation(about, 3, "Z"))


def palisade(b, long=PALISADE_LONG):
    """A length of a stockade (four metres, whole): split trunks set upright side by side, a rail
    pinned across their backs, each cut to its own height."""
    stakes = max(3, round(long * 3.5))
    for k in range(stakes):
        x = -long / 2.0 + long * (k + 0.5) / stakes
        tall = 3.1 + b.rng.uniform(-0.18, 0.25)
        b.box("timber", (long / stakes + 0.02, 0.26, tall), (x, b.rng.uniform(-0.02, 0.02), tall / 2.0), grain=2, rough=1.2)
        b.box("timber", (0.14, 0.14, 0.24), (x, 0.0, tall + 0.08), Matrix.Rotation(math.radians(45), 3, "Y"), grain=2)
    for z in (0.9, 2.3):
        b.box("planks", (long, 0.07, 0.2), (0.0, 0.17, z), grain=0, rough=0.6)


def stakes(b, long=PALISADE_LONG):
    """A length of a field camp's fence (four metres, whole): sharpened stakes driven through a
    rail at a slant, one leaning out and the next leaning in, so that neither side can be rushed."""
    count = max(2, round(long * 2.5))
    b.box("timber", (long, 0.14, 0.14), (0.0, 0.0, 0.62), grain=0, rough=1.0)
    for k in range(count):
        x = -long / 2.0 + long * (k + 0.5) / count
        way = 1.0 if k % 2 == 0 else -1.0
        lean = way * (38.0 + b.rng.uniform(-5.0, 5.0))
        tall = 1.9 + b.rng.uniform(-0.15, 0.2)
        turn = Matrix.Rotation(math.radians(lean), 3, "X")
        b.box("timber", (0.1, 0.1, tall), turn @ Vector((0.0, 0.0, 0.1)) + Vector((x, 0.0, 0.62)), turn, grain=2, rough=2.0)
        b.box("timber", (0.07, 0.07, 0.2), turn @ Vector((0.0, 0.0, tall / 2.0 + 0.16)) + Vector((x, 0.0, 0.62)), turn @ Matrix.Rotation(math.radians(45), 3, "Z"), grain=2)


def palisade_tower(b):
    """A timber corner tower of a stockade: boarded to the fighting floor, a breast-high wall of
    planks round it, a thatched cap on four posts."""
    side, floor = 3.6, 3.6
    b.box("planks", (side, side, floor), (0.0, 0.0, floor / 2.0), grain=2)
    b.box("planks", (side + 0.5, side + 0.5, 0.1), (0.0, 0.0, floor + 0.05), grain=0)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            b.box("timber", (0.24, 0.24, floor + 2.5), (sx * (side / 2.0 + 0.02), sy * (side / 2.0 + 0.02), (floor + 2.5) / 2.0), grain=2, rough=0.8)
    for turn in range(4):
        about = Matrix.Rotation(math.pi / 2.0 * turn, 3, "Z")
        b.box("planks", (side + 0.4, 0.06, 1.1), about @ Vector((0.0, -side / 2.0 - 0.2, floor + 0.6)), about, grain=0)
        b.box("timber", (side, 0.12, 0.16), about @ Vector((0.0, -side / 2.0, 1.2)), about, grain=0)
    for sy in (-1.0, 1.0):
        b.box("thatch", (side + 1.2, 2.9, 0.22), (0.0, sy * 1.1, floor + 3.05), Matrix.Rotation(sy * math.radians(34), 3, "X"))


def yard_wall(b, long=YARD_LONG):
    """A length of a yard's wall (four metres, whole): rubble as high as a man, coped with flat stones."""
    b.box("stone", (long, 0.5, 1.9), (0.0, 0.0, 0.95))
    b.box("blocks", (long + 0.02, 0.62, 0.12), (0.0, 0.0, 1.96))


def precinct_wall(b, long=PRECINCT_LONG):
    """A length of an abbey's precinct wall (six metres, whole): taller than a yard's, coped, a
    buttress to each whole length."""
    b.box("stone", (long, 0.7, 3.3), (0.0, 0.0, 1.65))
    b.box("blocks", (long + 0.02, 0.84, 0.3), (0.0, 0.0, 0.15))
    b.box("blocks", (long + 0.02, 0.84, 0.14), (0.0, 0.0, 3.37))
    if long >= PRECINCT_LONG:
        for side in (-1.0, 1.0):
            b.box("blocks", (0.6, 0.5, 2.2), (0.0, side * 0.55, 1.1))


def _boulder(b, size, centre, squat=0.75):
    b.box("rock", (size * b.rng.uniform(0.9, 1.3), size * b.rng.uniform(0.8, 1.1), size * squat), centre,
          Matrix.Rotation(b.rng.uniform(0, 3), 3, "Z") @ Matrix.Rotation(b.rng.uniform(-0.3, 0.3), 3, "X") @ Matrix.Rotation(b.rng.uniform(-0.3, 0.3), 3, "Y"))


def rock_face(b, whole=ROCK_LONG):
    """A length of a quarry's cut face (six metres, whole): beds of rock stepping back as they
    rise, split where the stone was wedged out, fallen blocks at its foot. It faces -y."""
    beds = ((whole + 0.3, 3.4, 2.6, 0.0), (whole + 0.2, 3.0, 2.2, 0.5), (whole + 0.1, 2.4, 1.9, 1.0), (whole * 0.9, 1.8, 1.3, 1.5))
    z = 0.0
    for long, deep, tall, back in beds:
        parts = (2 if b.rng.random() < 0.7 else 3) if whole >= ROCK_LONG else 1
        for k in range(parts):
            x = -long / 2.0 + long * (k + 0.5) / parts
            b.box("rock", (long / parts + 0.08, deep * b.rng.uniform(0.9, 1.08), tall + 0.06),
                  (x, back + b.rng.uniform(-0.12, 0.12), z + tall / 2.0), Matrix.Rotation(math.radians(b.rng.uniform(-2.5, 2.5)), 3, "Z"), rough=1.2)
        z += tall
    for n in range(round(whole * 0.8)):
        _boulder(b, b.rng.uniform(0.35, 0.8), (b.rng.uniform(-whole * 0.43, whole * 0.43), -1.9 - b.rng.uniform(0.0, 0.7), 0.18))


def spoil(b, long=SPOIL_LONG):
    """A length of a quarry's spoil bank (four metres, whole): broken stone thrown down in a
    ridge no one climbs."""
    for n in range(round(long * 4)):
        along = b.rng.uniform(-long / 2.0, long / 2.0)
        across = b.rng.uniform(-0.8, 0.8)
        size = b.rng.uniform(0.6, 1.1)
        _boulder(b, size, (along, across, max(0.2, (1.0 - abs(across)) * 1.5 * b.rng.uniform(0.5, 1.0))))
    b.box("rock", (long + 0.2, 1.3, 1.5), (0.0, 0.0, 0.75), rough=3.0)
    b.box("earth", (long + 0.4, 2.4, 0.5), (0.0, 0.0, 0.2), rough=2.0)


def kiln(b):
    """A lime kiln: a squat drum of stone banded with iron, a draw arch at its foot, burnt lime
    spilt before it."""
    radius, high, sides = 2.1, 3.4, 12
    wide = 2.0 * radius * math.tan(math.pi / sides) + 0.04
    for k in range(sides):
        about = math.tau * k / sides
        out = Vector((math.cos(about), math.sin(about), 0.0))
        turn = Matrix.Rotation(about, 3, "Z")
        b.box("stone", (radius, wide, high), out * (radius / 2.0) + Vector((0, 0, high / 2.0)), turn)
        b.box("blocks", (0.34, wide + 0.06, 0.2), out * (radius - 0.1) + Vector((0, 0, high - 0.1)), turn)
        for z in (1.2, 2.5):
            b.box("iron", (0.05, wide + 0.02, 0.09), out * (radius + 0.02) + Vector((0, 0, z)), turn)
    b.box("iron", (0.9, 0.3, 1.0), (0.0, -radius + 0.1, 0.5))   # the dark of the draw arch
    b.box("blocks", (1.3, 0.4, 0.22), (0.0, -radius + 0.05, 1.1))
    for side in (-1.0, 1.0):
        b.box("blocks", (0.22, 0.4, 1.0), (side * 0.55, -radius + 0.05, 0.5))
    b.box("daub", (1.6, 1.2, 0.2), (0.3, -radius - 0.7, 0.08), rough=5.0)


def clamp(b):
    """A charcoal burner's clamp: a stack of cordwood under turf, smouldering for days."""
    for ring, (radius, tall) in enumerate(((2.0, 0.6), (1.6, 1.1), (1.1, 1.5), (0.6, 1.8))):
        sides = 10
        wide = 2.0 * radius * math.tan(math.pi / sides) + 0.05
        for k in range(sides):
            about = math.tau * (k + 0.5 * ring) / sides
            out = Vector((math.cos(about), math.sin(about), 0.0))
            b.box("earth", (radius, wide, tall), out * (radius / 2.0) + Vector((0, 0, tall / 2.0)), Matrix.Rotation(about, 3, "Z"), rough=2.0)
    for n in range(7):
        about = b.rng.uniform(0, math.tau)
        b.box("timber", (1.0, 0.12, 0.12), (2.3 * math.cos(about), 2.3 * math.sin(about), 0.08), Matrix.Rotation(b.rng.uniform(0, 3), 3, "Z"), grain=0)


def windmill(b):
    """A post mill on its mound: the trestle that carries the post, the boarded buck turning on
    it under a pitched cap, four sails and the tail pole it is turned into the wind by."""
    for ring, (radius, tall) in enumerate(((4.6, 0.35), (3.6, 0.7), (2.6, 1.0))):
        sides = 12
        wide = 2.0 * radius * math.tan(math.pi / sides) + 0.05
        for k in range(sides):
            about = math.tau * (k + 0.5 * ring) / sides
            out = Vector((math.cos(about), math.sin(about), 0.0))
            b.box("earth", (radius, wide, tall), out * (radius / 2.0) + Vector((0, 0, tall / 2.0)), Matrix.Rotation(about, 3, "Z"), rough=1.0)
    foot = 1.0
    b.box("timber", (0.5, 0.5, 4.6), (0.0, 0.0, foot + 2.3), grain=2)
    for turn in (0.0, math.pi / 2.0):
        about = Matrix.Rotation(turn, 3, "Z")
        b.box("timber", (4.4, 0.3, 0.3), (0.0, 0.0, foot + 0.15), about, grain=0)
        for side in (-1.0, 1.0):
            b.box("timber", (2.9, 0.22, 0.22), about @ Vector((side * 1.1, 0.0, foot + 1.25)), about @ Matrix.Rotation(side * math.radians(52), 3, "Y"), grain=0)
    low, tall = foot + 2.9, 4.4
    b.box("planks", (3.0, 3.8, tall), (0.0, 0.0, low + tall / 2.0), grain=2)
    b.box("timber", (3.2, 4.0, 0.2), (0.0, 0.0, low + 0.1), grain=1)
    for side in (-1.0, 1.0):
        b.box("planks", (2.5, 4.2, 0.1), (side * 0.92, 0.0, low + tall + 0.62), Matrix.Rotation(-side * math.radians(42), 3, "Y"), grain=1)
    b.box("planks", (0.8, 0.05, 1.7), (0.0, 1.93, low + 0.95), grain=2)   # the door at its tail
    b.box("planks", (0.9, 2.6, 0.08), (0.0, 3.0, low - 1.3), Matrix.Rotation(math.radians(48), 3, "X"), grain=1)   # the ladder
    b.box("timber", (0.2, 7.5, 0.2), (0.0, 4.6, low - 1.2), Matrix.Rotation(math.radians(-22), 3, "X"), grain=1)   # the tail pole
    hub = Vector((0.0, -2.2, low + tall - 0.9))
    b.box("timber", (0.3, 0.9, 0.3), hub + Vector((0, 0.35, 0)), grain=1)
    for k in range(4):
        about = Matrix.Rotation(math.radians(20) + math.pi / 2.0 * k, 3, "Y")
        b.box("timber", (0.14, 0.12, 5.4), hub + about @ Vector((0, 0, 2.7)), about, grain=2)
        b.box("planks", (1.1, 0.03, 4.2), hub + about @ Vector((0.6, 0.0, 3.2)), about, grain=2)


def lean_to(b):
    """A shelter of poles and thatch, open at the front (-y), its back to the weather."""
    for side in (-1.0, 1.0):
        b.box("timber", (0.12, 0.12, 2.1), (side * 1.7, -1.0, 1.05), grain=2, rough=3.0)
        b.box("timber", (0.1, 2.9, 0.1), (side * 1.7, 0.2, 1.15), Matrix.Rotation(math.radians(-38), 3, "X"), grain=1)
    b.box("timber", (3.7, 0.12, 0.12), (0.0, -1.0, 2.1), grain=0, rough=1.0)
    b.box("thatch", (3.9, 3.1, 0.2), (0.0, 0.22, 1.25), Matrix.Rotation(math.radians(-38), 3, "X"))
    b.box("daub", (1.8, 0.7, 0.14), (0.3, 0.3, 0.07), rough=3.0)   # a bed of bracken and a blanket


def cellar_hatch(b):
    """The way down to a cellar: a low kerb of stone round the dark of the steps, its trap of
    planks thrown back."""
    b.box("iron", (1.7, 1.2, 0.03), (0.0, 0.0, 0.015))
    for y in (-0.68, 0.68):
        b.box("blocks", (2.0, 0.16, 0.08), (0.0, y, 0.04))
    for x in (-0.92, 0.92):
        b.box("blocks", (0.16, 1.2, 0.08), (x, 0.0, 0.04))
    for k in range(3):
        b.box("flags", (1.5, 0.3, 0.02), (0.0, -0.4 + 0.3 * k, 0.035 - 0.004 * k))
    lean = Matrix.Rotation(math.radians(74), 3, "X")
    b.box("planks", (1.8, 1.3, 0.06), (0.0, 1.0, 0.62), lean, grain=1)
    for x in (-0.6, 0.6):
        b.box("iron", (0.05, 1.2, 0.02), Vector((x, 1.0, 0.62)) + lean @ Vector((0, 0, 0.04)), lean)


def drawbridge(b):
    """The bridge over a ditch, along x from its middle: a deck of heavy planks on two beams,
    level with the ground, a low kerb down each side (nothing on it stands 0.1 m proud: a man
    comes onto it from the side as easily as from its end)."""
    long, wide = 8.0, 3.2
    for n in range(int(long / 0.4)):
        b.box("planks", (0.38, wide, 0.08), (-long / 2.0 + 0.2 + n * 0.4, 0.0, 0.0), grain=1, rough=0.4)
    for y in (-wide / 2.0 + 0.4, wide / 2.0 - 0.4):
        b.box("timber", (long, 0.26, 0.3), (0.0, y, -0.19), grain=0)
        b.box("timber", (long, 0.14, 0.04), (0.0, y * 1.2, 0.06), grain=0)   # a kerb low enough to step over: 0.1 m stops a walker
    for x in (-long / 2.0 + 0.3, long / 2.0 - 0.3):
        for y in (-wide / 2.0 + 0.3, wide / 2.0 - 0.3):
            b.box("timber", (0.24, 0.24, 2.6), (x * 0.55, y, -1.3), grain=2)


WORKS = {
    "drawbridge": (drawbridge, 251),
    "curtain": (curtain, 201),
    "curtain_half": (lambda b: curtain(b, CURTAIN_LONG / 2.0), 231),
    "curtain_quarter": (lambda b: curtain(b, CURTAIN_LONG / 4.0), 233),
    "palisade_half": (lambda b: palisade(b, PALISADE_LONG / 2.0), 235),
    "palisade_quarter": (lambda b: palisade(b, PALISADE_LONG / 4.0), 237),
    "yard_wall_half": (lambda b: yard_wall(b, YARD_LONG / 2.0), 239),
    "yard_wall_quarter": (lambda b: yard_wall(b, YARD_LONG / 4.0), 241),
    "precinct_wall_half": (lambda b: precinct_wall(b, PRECINCT_LONG / 2.0), 243),
    "precinct_wall_quarter": (lambda b: precinct_wall(b, PRECINCT_LONG / 4.0), 245),
    "rock_face_half": (lambda b: rock_face(b, ROCK_LONG / 2.0), 247),
    "spoil_half": (lambda b: spoil(b, SPOIL_LONG / 2.0), 249),
    "curtain_tower": (curtain_tower, 203),
    "round_tower": (round_tower, 205),
    "palisade": (palisade, 207),
    "stakes": (stakes, 253),
    "stakes_half": (lambda b: stakes(b, PALISADE_LONG / 2.0), 257),
    "stakes_quarter": (lambda b: stakes(b, PALISADE_LONG / 4.0), 259),
    "palisade_tower": (palisade_tower, 209),
    "yard_wall": (yard_wall, 211),
    "precinct_wall": (precinct_wall, 213),
    "rock_face": (rock_face, 215),
    "spoil": (spoil, 217),
    "kiln": (kiln, 219),
    "clamp": (clamp, 221),
    "windmill": (windmill, 223),
    "lean_to": (lean_to, 225),
    "cellar_hatch": (cellar_hatch, 227),
}


class _Standing:
    """What the houses' weathering needs to know of a thing that is no house."""
    plinth = 0.0
    storey = 5.0
    width = 2.0
    pitch = 45.0
    burnt = False


def main(out_dir, names):
    stuff = house.materials()
    for name in names or list(WORKS):
        make, seed = WORKS[name]
        builder = house.Builder(stuff, seed, house.weathering(_Standing))
        make(builder)
        house.write(builder.objects(name), out_dir, name, smooth=("thatch",))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(house.ROOT, "assets", "world"), args[1].split(",") if len(args) > 1 else [])
