"""Draws docs/world-map-draft.html: the proposed wider world round Dunmere as an estate map.

Dunmere's buildings and roads are read from data/villages/dunmere.json; everything beyond
them (the bigger village, the Duke's castle on its hill, the bandits' three camps) is set out below, in
metres east (x) and south (y) of the village's middle, as the village file does.
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VILLAGE = json.loads((ROOT / "data/villages/dunmere.json").read_text())
PIECES = json.loads((ROOT / "assets/world/pieces.json").read_text())
OUT = ROOT / "docs/world-map-draft.html"

W = 150            # half the world east and west
TOP, BOT = -160, 102   # its north and south edges: more room north, so the castle stands inside it
rng = random.Random(11)


CASTLE_AT = (44, -132)
ROADS = [  # name, width, points, what its start and its end belong to (None: pulled in by the rule); the village's own come from its file
    ("the west road", 3.6, [[-88, 10], [-120, 12], [-150, 14], [-190, 16]], None, None),
    ("the heath road", 3.6, [[88, -16], [116, -20], [152, -26], [190, -30]], None, None),
    ("the castle road", 3.4, [[6, -58], [8, -72], [30, -80], [49, -89]], None, CASTLE_AT),
    ("the postern path", 1.6, [[6, -170], [18, -168], [36, -160]], None, CASTLE_AT),
    ("the old road north", 3.0, [[4, -88], [-16, -120], [-20, -150], [6, -170], [12, -186]], None, None),
    ("the quarry track", 2.2, [[-56, -88], [-86, -100], [-112, -108], [-124, -110]], None, (-140, -126)),
    ("the outpost track", 1.8, [[-136, 13], [-140, 34], [-136, 52]], None, (-136, 76)),
    ("the south road", 3.0, [[2, 88], [6, 120], [10, 160]], None, None),
    ("the farm lane", 2.0, [[5, 80], [20, 76], [34, 75]], None, (33, 93)),
    ("the farm gate", 1.8, [[34, 75], [34, 81]], (33, 93), (33, 93)),
    ("the lodge ride", 1.6, [[-110, 11], [-110, -30], [-112, -46]], None, (-112, -50)),
    ("the burners' ride", 1.4, [[-112, -50], [-140, -58]], (-112, -50), (-148, -60)),
    ("the abbey road", 2.6, [[60, -9], [76, -4], [88, 2]], None, (124, 21)),
    ("the combe track", 1.8, [[148, -26], [144, -44], [138, -62]], None, (138, -84)),
]


# Aldric's Hold, laid out as an enclosure castle of about 1180-1230 on its hilltop: a square great tower
# in an upper ward on the summit, a rock-cut ditch, and a lower ward toward the village with a
# twin-towered gatehouse. Its parts are in metres from the castle's middle, which stands at CASTLE["at"].
CASTLE = {"at": CASTLE_AT, "hill": (44, -128), "scale": 0.8}   # the plan below drawn at 0.8: a small castle
UPPER = [[-22, -30], [2, -36], [24, -30], [30, -14], [24, 0], [-18, 0], [-26, -14]]
LOWER = [[-24, 8], [26, 8], [30, 22], [18, 42], [-12, 44], [-28, 26]]
TOWERS = [(-26, -14), (2, -36), (30, -14), (-22, -30)]   # open-backed square towers on the upper curtain
ROUND_TOWERS = [(-28, 26), (30, 22)]                     # on the lower curtain's corners
HALLS = [  # name, x0, y0, x1, y1: the buildings inside the walls
    ("great hall", -20, -28, -6, -20), ("chamber", -6, -28, 0, -20), ("kitchen", -22, -13, -14, -5),
    ("bakehouse", -12, -6, -5, -1), ("chapel", 10, -12, 22, -5),
    ("stables", -23, 12, -17, 30), ("smithy", 16, 11, 24, 17), ("granary", 16, 20, 26, 28), ("lodgings", -12, 32, 2, 38),
]
CASTLE_KEY = [  # n, where its number sits, name, what it is and what it means in a raid
    (1, (16, 50), "The gatehouse", "Two half-round towers either side of a passage with a portcullis and a drawbridge over the "
     "outer ditch, the newest thing in the castle (twin-towered gates came in around 1200). A guardroom in each tower: "
     "the first fight, and an arms rack."),
    (2, (-36, 44), "The outer ditch", "Cut round the whole hilltop. Dry, steep and deep enough to stop a man climbing out "
     "in a hurry; the drawbridge is the only way over at the front."),
    (3, (2, 22), "The lower ward", "The working yard, on the slope below the summit: horses, forge, stores and the "
     "garrison. Open ground, so the Duke's men can form up in it."),
    (4, (-20, 36), "The stables", "A long lean-to against the west wall: tack, saddles, feed, a spare horse harness."),
    (5, (20, 7), "The smithy", "The castle's forge: tools, iron, nails and horseshoes, arms being mended."),
    (6, (32, 30), "The granary and stores", "Grain, salt meat, ale and wine for a siege: the food the village went without."),
    (7, (-5, 30), "The lodgings", "Where the garrison sleeps: their packs, purses, spare kit."),
    (8, (9, 3), "The cross ditch and inner gate", "A second ditch cut in the rock between the wards, crossed by a "
     "bridge to a gate tower. Taking the lower ward does not take the castle."),
    (9, (-13, -32), "The great hall and chamber", "Where the Duke's household eats and holds court, his chamber at "
     "the end next to the tower: plate, the steward's accounts, a coffer."),
    (10, (-27, -6), "The kitchen and bakehouse", "Kept apart from the hall for fear of fire: food, knives, firewood."),
    (11, (16, -1), "The chapel", "The castle's own chapel: the altar plate, candles, vestments."),
    (12, (-4, -15), "The well", "Sunk through the rock of the summit, the reason the castle can hold out."),
    (13, (13, -36), "The great tower", "The keep, 11 m square with walls 2.5 m thick, the oldest and strongest part. "
     "Stores below, the hall above, the Duke's chamber and his strongroom at the top, the wall walk on the roof. "
     "The last place to fall, and the best loot on the map."),
    (14, (3, -17), "The forebuilding", "The stair up the tower's side to its door on the first floor: there is no door "
     "at ground level. One narrow way in, easy to hold."),
    (15, (-33, -14), "The wall towers", "Square towers on the upper curtain, open at the back so a wall taken by an "
     "enemy cannot be held against the castle."),
    (16, (-11, -40), "The postern", "A small door in the north wall onto the postern path down to the old road: the quiet "
     "way in, if you can find it, and the garrison's way out."),
]

LAIRS = [  # n, kind, name, at, where its track meets it, buildings, note
    (1, "forest", "The Forest Camp", [138, -84], [138, -62],
     [("hovel", [130, -90], [138, -84]), ("hovel", [146, -90], [138, -84]), ("hovel", [140, -75], [130, -60])],
     "Lean-tos and a cooking fire under the trees of the north-east wood, up a track from the heath road. No wall: the "
     "trees are its wall, close and dark, and paths between them that the camp knows and you do not."),
    (2, "cave", "Rock Woods", [-140, -126], [-124, -110],
     [("store", [-126, -116], [-112, -118]), ("hovel", [-152, -114], [-140, -104])],
     "A small cave in the cut face of the old quarry north-west of the village, with the quarrymen's sheds in front "
     "and spoil heaps to fight round. One way in, and the cave is a dead end: the hoard is kept at the back of it."),
    (3, "fort", "The Fortified Outpost", [-136, 76], [-136, 52],
     [("tower", [-136, 76], [-136, 52]), ("longhouse", [-146, 68], [-136, 68]), ("hovel", [-126, 86], [-136, 76])],
     "An old watch post on a knoll in the south-west corner, below the west road, taken over and held: a palisade with "
     "corner towers, a ditch, a gate facing the road, and a timber tower in the middle to watch the road from."),
    (4, "tents", "The Refugee Camp", [-48, 80], [-30, 78],
     [("hovel", [-58, 86], [-48, 80])],
     "Tents and carts below the village where the refugees once camped, taken over by a band: no refugees now, "
     "only bandits. Open ground, cook fires, carts drawn up as a wall on the village side."),
]

SITES = [  # letter, name, at (where its seal goes), what is there to take
    ("A", "St Osyth's Abbey", [84, 8], "The richest place off the street: the church plate and relics, the cellarer's stores "
     "of wine, grain and salt fish, the infirmary's medicine, the scriptorium's books, and the abbot's coffer."),
    ("B", "The Mayor's House", [-38, -60], "A stone house in a walled yard on the old road under the castle, the Duke's man in Dunmere living close to his lord: the town chest and the tolls, "
     "the mayor's plate and good clothes, a stable with tack, and a cellar."),
    ("C", "Aldric's Hold", [80, -140], "The Duke's armoury (weapons and armour), the granary, the kitchens, and his "
     "strongroom in the keep. The best loot on the map, and the most men guarding it."),
    ("D", "The West Road Inn", [-74, -40], "A big coaching inn on the west road, beside the forester's lodge in the open ground north of the road: "
     "the main house on the road, its yard behind with stables, brewhouse and a gallery of rooms. Ale and food in the "
     "cellar, travellers' packs in the rooms, the innkeeper's takings, horses' tack in the stables."),
    ("E", "The Waylaid Wagons", [176, -40], "Merchants' carts caught on the heath road by the gibbet, half picked over: "
     "cloth, tools, a strongbox someone missed."),
    ("F", "The Charcoal Burners' Huts", [-154, -46], "Two huts and their kilns deep in Hallow Wood: charcoal, axes, "
     "food for a winter, and whatever the burners hid when the bandits came."),
    ("G", "The Hermit's Cell", [-60, -148], "A cell and a wayside cross in Rook Wood: herbs and medicine, "
     "candles, and pilgrims' offerings left at the cross."),
    ("H", "The Sheepfold", [-32, -116], "A stone fold and the shepherd's hut on the north pasture: wool, hides, "
     "food, and a dead shepherd's purse."),
    ("J", "The Lime Kiln", [-96, -134], "The quarry's kiln and its shed: tools, sacks of lime, the quarrymen's "
     "pay box. Near enough to the cave that its bandits watch it."),
    ("K", "The West Bar", [-116, -2], "The toll house where the west road leaves the village, a bar across the road: "
     "the toll box, the keeper's arms, goods held back from travellers who could not pay."),
    ("L", "The Forester's Lodge", [-100, -62], "The Duke's forester at the edge of Hallow Wood, north of the west road: "
     "hunting spears and knives, venison hung in the larder, hides, kennels."),
    ("N", "The Windmill", [50, 60], "A post mill on its mound just above Southfield Farm, by the farm lane, grinding its grain: sacks of flour and grain, "
     "the miller's tools and his takings."),
    ("S", "Southfield Farm", [12, 74], "A farm off the south road: longhouse, barn, byre and haystacks in a "
     "walled yard. Grain, cheese and bacon, tools, and the farmer's hidden coin."),
]

# Everything outside the village is pulled in toward the middle of town by one rule, so every place
# stands about the same walk from the green and no ground is left empty: a place further than NEAR
# from the middle keeps only PULL of the distance past it. Each place moves whole; roads bend.
CENTRE, NEAR, PULL = (0, -5), 85, 0.5
ANCHOR = {"A": (124, 21), "C": CASTLE_AT, "D": (-92, -18), "F": (-148, -60), "J": (-100, -124), "L": (-112, -50), "N": (33, 93), "R": (33, 93), "S": (33, 93)}
# where the rule alone crowds the north-west, a few places are set by hand
PLACED = {(-140, -126): (-106, -120), (-148, -60): (-128, -72), (-100, -124): (-70, -130)}


def remap(p):
    vx, vy = p[0] - CENTRE[0], p[1] - CENTRE[1]
    d = math.hypot(vx, vy)
    if d <= NEAR:
        return [p[0], p[1]]
    k = (NEAR + (d - NEAR) * PULL) / d
    return [CENTRE[0] + vx * k, CENTRE[1] + vy * k]


def shift(anchor):
    q = PLACED.get(tuple(anchor)) or remap(anchor)
    return q[0] - anchor[0], q[1] - anchor[1]


def bend(pts, start=None, end=None):
    """A road pulled in: each end goes with what it belongs to, the rest by the rule, blended along it."""
    out = []
    for i, p in enumerate(pts):
        t = i / (len(pts) - 1)
        sx, sy = shift(start) if start else shift(p)
        ex, ey = shift(end) if end else shift(p)
        out.append([p[0] + sx * (1 - t) + ex * t, p[1] + sy * (1 - t) + ey * t])
    return out


def moved(anchor, svg):
    if anchor is None:
        return svg
    dx, dy = shift(anchor)
    return svg if abs(dx) + abs(dy) < 0.05 else f'<g transform="translate({r(dx)} {r(dy)})">{svg}</g>'


def r(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def path(points, closed=False):
    d = "M" + " L".join(f"{r(x)},{r(y)}" for x, y in points)
    return d + (" Z" if closed else "")


def smooth(points, closed=False):
    """A Catmull-Rom curve through the points, as SVG cubic segments."""
    pts = points + points[:3] if closed else [points[0]] + points + [points[-1]]
    d = f"M{r(pts[1][0])},{r(pts[1][1])}"
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f" C{r(c1[0])},{r(c1[1])} {r(c2[0])},{r(c2[1])} {r(p2[0])},{r(p2[1])}"
    return d + (" Z" if closed else "")


def blob(cx, cy, rx, ry, wobble=0.12, n=14, seed=0):
    g = random.Random(seed)
    return [[cx + math.cos(a) * rx * (1 + g.uniform(-wobble, wobble)), cy + math.sin(a) * ry * (1 + g.uniform(-wobble, wobble))]
            for a in (i * math.tau / n for i in range(n))]


def inside(p, poly):
    x, y, hit = p[0], p[1], False
    for i in range(len(poly)):
        (x1, y1), (x2, y2) = poly[i], poly[i - 1]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            hit = not hit
    return hit


def near_line(p, line, reach):
    for (x1, y1), (x2, y2) in zip(line, line[1:]):
        dx, dy = x2 - x1, y2 - y1
        t = max(0, min(1, ((p[0] - x1) * dx + (p[1] - y1) * dy) / (dx * dx + dy * dy)))
        if math.hypot(p[0] - x1 - t * dx, p[1] - y1 - t * dy) < reach:
            return True
    return False


def footprint(piece, at, faces):
    size = PIECES[piece]
    fx, fy = faces[0] - at[0], faces[1] - at[1]
    n = math.hypot(fx, fy) or 1
    fx, fy = fx / n, fy / n
    ax, ay = fy, -fx
    hl, hw = size["length"] / 2, size["width"] / 2
    return [[at[0] + ax * a * hl + fx * b * hw, at[1] + ay * a * hl + fy * b * hw] for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


ALL_ROADS = [(rd["name"], rd["width"], rd["points"], None, None) for rd in VILLAGE["roads"]] + ROADS
CLEAR = [(l[3], 4 if l[1] == "forest" else 14) for l in LAIRS] + [(list(CASTLE["hill"]), 12), ([-16, -66], 16),
    ([-70, -138], 6), ([-112, -54], 10), ([-146, -60], 10)]


def trees(poly, count, seed, clear=12):
    g = random.Random(seed)
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    out, tries = [], 0
    while len(out) < count and tries < count * 40:
        tries += 1
        p = [g.uniform(min(xs), max(xs)), g.uniform(min(ys), max(ys))]
        if not inside(p, poly):
            continue
        if any(near_line(p, pts, w + 4) for _, w, pts, *_ in ALL_ROADS):
            continue
        if any(math.hypot(p[0] - c[0], p[1] - c[1]) < reach + 8 for c, reach in CLEAR):
            continue
        if any(math.hypot(p[0] - q[0], p[1] - q[1]) < 5.2 for q in out):
            continue
        out.append(p)
    return out


def hill(cx, cy, rx, ry, rings, seed):
    """Contours as wobbly rings and hachures running down between them."""
    g = random.Random(seed)
    parts, shapes = [], []
    for k in range(rings):
        s = 1 - k / rings
        shapes.append(blob(cx, cy, rx * s, ry * s, 0.07, 18, seed + k))
    for k, shape in enumerate(shapes):
        parts.append(f'<path class="contour" d="{smooth(shape, True)}"/>')
    strokes = []
    for k in range(len(shapes) - 1):
        outer, inner = shapes[k], shapes[k + 1]
        for i in range(len(outer)):
            for t in (0.0, 0.33, 0.66):
                j = (i + 1) % len(outer)
                ox, oy = outer[i][0] + (outer[j][0] - outer[i][0]) * t, outer[i][1] + (outer[j][1] - outer[i][1]) * t
                ix, iy = inner[i][0] + (inner[j][0] - inner[i][0]) * t, inner[i][1] + (inner[j][1] - inner[i][1]) * t
                a = g.uniform(0.15, 0.3)
                strokes.append(f"M{r(ix + (ox - ix) * a)},{r(iy + (oy - iy) * a)} L{r(ix + (ox - ix) * 0.92)},{r(iy + (oy - iy) * 0.92)}")
    parts.append(f'<path class="hachure" d="{" ".join(strokes)}"/>')
    return "".join(parts)


def strips(x0, y0, x1, y1, north, gap=6):
    lines = []
    if north:
        x = x0 + gap
        while x < x1:
            lines.append(f"M{r(x)},{r(y0)} V{r(y1)}")
            x += gap
    else:
        y = y0 + gap
        while y < y1:
            lines.append(f"M{r(x0)},{r(y)} H{r(x1)}")
            y += gap
    return f'<rect class="field" x="{r(x0)}" y="{r(y0)}" width="{r(x1 - x0)}" height="{r(y1 - y0)}"/><path class="strip" d="{" ".join(lines)}"/>'


def label(x, y, text, cls="lbl", size=None, rotate=0):
    style = f' style="font-size:{size}px"' if size else ""
    tr = f' transform="rotate({rotate} {r(x)} {r(y)})"' if rotate else ""
    return f'<text class="{cls}" x="{r(x)}" y="{r(y)}"{style}{tr}>{text}</text>'


def svg():
    o = []
    hallow = blob(-128, -56, 36, 22, 0.15, 14, 30)
    combe = blob(140, -98, 34, 30, 0.15, 12, 4)
    north_wood = blob(-70, -136, 30, 16, 0.2, 12, 6)
    o.append(moved(CASTLE_AT, hill(*CASTLE["hill"], 52, 44, 4, 21)))
    o.append(moved((-140, -126), hill(-148, -134, 38, 22, 3, 22)))
    o.append(moved((138, -84), hill(146, -100, 28, 22, 3, 23)))
    # the quarry's cut face
    o.append(moved((-140, -126), '<path class="cut" d="M-162,-124 C-154,-138 -128,-140 -118,-124"/><path class="hachure" d="'
             + " ".join(f"M{x},{-131 + abs(x + 140) * 0.1} v-6" for x in range(-160, -120, 3)) + '"/>'))
    drawn = [(width, bend(pts, a, b)) for name, width, pts, a, b in ALL_ROADS]
    for width, pts in drawn:
        o.append(f'<path class="road-edge" style="stroke-width:{width + 1.6}" d="{smooth(pts)}"/>')
    for width, pts in drawn:
        o.append(f'<path class="road" style="stroke-width:{width}" d="{smooth(pts)}"/>')
    o.append(f'<path class="market" d="{smooth(blob(-34, 9, 14, 7, 0.05, 10, 9), True)}"/>')
    woods = [(hallow, 70, 31), (combe, 70, 32), (north_wood, 22, 34),
             (blob(-74, 44, 22, 22, 0.1, 10, 1), 24, 35), (blob(66, 40, 13, 15, 0.1, 10, 2), 12, 36),
             ]
    o.append('<g class="woods">')
    for poly, count, seed in woods:
        for p in sorted((remap(q) for q in trees(poly, count, seed, 14)), key=lambda q: q[1]):
            s = 0.85 + rng.random() * 0.4
            o.append(f'<use href="#tree" transform="translate({r(p[0])} {r(p[1])}) scale({r(s)})"/>')
    o.append("</g>")
    tofts = []
    o.append(f'<path class="toft" d="{" ".join(tofts)}"/>')
    o.append('<g class="today">')
    for b in VILLAGE["buildings"]:
        burnt = PIECES[b["piece"]].get("burnt")
        o.append(f'<path class="bld{" burnt" if burnt else ""}" d="{path(footprint(b["piece"], b["at"], b["faces"]), True)}"/>')
    o.append('</g>')
    ax, ay = CASTLE["at"]
    o.append(moved(CASTLE_AT, f'<g class="castle" transform="translate({ax} {ay}) scale({CASTLE["scale"]})">{castle()}'
             '<path class="banner" d="M13,-30 v-12 l7,2.5 l-7,2.5"/></g>'))
    # the bandits' three camps, each a place to fight through
    o.append('<g class="lairs">')
    for n, kind, name, at, mouth, huts, note in LAIRS:
        x, y = at
        k = len(o)
        o.append(f'<g class="lair" data-n="{n}" tabindex="0">')
        if kind == "forest":
            o.append(f'<circle class="glade" cx="{x}" cy="{y}" r="12"/>')
        elif kind == "tents":
            o.append(f'<circle class="glade" cx="{x}" cy="{y}" r="13"/>')
            o.append("".join(f'<path class="tent" d="M{x + tx - 2.6},{y + ty + 1.6} l2.6,-4 l2.6,4 Z"/>'
                             for tx, ty in ((-6, -6), (2, -8), (-9, 2), (7, -1), (0, 8))))
            o.append(f'<rect class="bld" x="{x + 9}" y="{y + 4}" width="5" height="2.6" transform="rotate(20 {x + 11} {y + 5})"/>'
                     f'<rect class="bld" x="{x + 10}" y="{y - 6}" width="5" height="2.6" transform="rotate(-30 {x + 12} {y - 5})"/>')
        elif kind == "cave":
            o.append(f'<path class="yard" d="{smooth(blob(-138, -114, 20, 12, 0.1, 10, 41), True)}"/>')
            o.append('<path class="cave" d="M-146,-127 C-145,-133 -135,-133 -134,-127 Z"/>')
            for hx, hy in ((-158, -106), (-122, -104), (-146, -100)):
                o.append(f'<circle class="spoil" cx="{hx}" cy="{hy}" r="3"/>')
            o.append('<path class="rubble" d="M-158,-100 C-150,-96 -136,-96 -128,-100"/>')
        else:
            o.append(f'<path class="ditch" d="{smooth(blob(x, y, 24, 22, 0.05, 14, 42), True)}"/>')
            o.append(f'<g transform="rotate(-96 {x} {y})"><path class="palisade" d="M{x + 16},{y - 6} V{y - 16} H{x - 16} V{y + 16} H{x + 16} V{y + 6}"/>')
            for cx, cy in ((x - 16, y - 16), (x + 16, y - 16), (x - 16, y + 16), (x + 16, y + 16)):
                o.append(f'<rect class="keep" x="{cx - 2.6}" y="{cy - 2.6}" width="5.2" height="5.2"/>')
            o.append(f'<rect class="keep" x="{x + 14}" y="{y - 7}" width="5" height="3"/><rect class="keep" x="{x + 14}" y="{y + 4}" width="5" height="3"/></g>')
        for piece, hat, faces in huts:
            o.append(f'<path class="bld lairhut" d="{path(footprint(piece, hat, faces), True)}"/>')
        hx, hy = (-140, -129.5) if kind == "cave" else (x + 6, y + 5)
        o.append(f'<rect class="hoard" x="{hx - 2}" y="{hy - 2}" width="4" height="4" transform="rotate(45 {hx} {hy})"/>')
        fx, fy = (-138, -112) if kind == "cave" else (x - 2, y + 4) if kind == "forest" else (x + 8, y - 8)
        o.append(f'<path class="fire" d="M{fx - 1.6},{fy + 1.8} L{fx},{fy - 2} L{fx + 1.6},{fy + 1.8} Z"/>')
        sx, sy = (x + 20, y - 18) if kind == "forest" else (x + 24, y + 6) if kind == "fort" else (x + 16, y - 14) if kind == "tents" else (-118, -134)
        o.append(f'<circle class="seal" cx="{sx}" cy="{sy}" r="6.4"/><text class="seal-n" x="{sx}" y="{sy + 3}">{n}</text></g>')
        o[k:] = [moved(at, "".join(o[k:]))]
    o.append("</g>")
    o.append('<g class="layer-loot">' + places() + stores_today() + '</g>')
    o.append(moved((160, -30), '<path class="gibbet" d="M162,-44 v-10 h5 v3"/>'))
    flows = {2: [[-122, -108], [-112, -106], [-86, -98], [-58, -86]],
             3: [[-136, 52], [-140, 34], [-134, 15], [-114, 13]],
             1: [[138, -70], [144, -46], [146, -32], [118, -22]],
             4: [[-34, 76], [-22, 64], [-8, 54]]}
    o.append('<g class="layer-flow">')
    for lair in LAIRS:
        o.append(f'<path class="flow gang" d="{smooth(bend(flows[lair[0]], start=lair[3]))}" marker-end="url(#arrow-g)"/>')
    o.append(f'<path class="flow duke" d="{smooth(bend([[49, -86], [30, -78], [10, -70], [5, -56], [4, -44]], start=CASTLE_AT))}" marker-end="url(#arrow-d)"/>')
    o.append("</g>")
    o.append('<g class="layer-old"><rect class="old" x="-90" y="-90" width="180" height="180"/>'
             + label(-87, -93, "the raid map today, 180 m", "old-lbl") + "</g>")
    names = [
        (-96, -80, "Hallow Wood", "lbl", 0), (-70, -154, "Rook Wood", "sm", 0), (-38, -22, "your cellar", "home-lbl", 0),
        (98, -168, "the Duke's Hill", "lbl", 0, CASTLE_AT), (44, -174, "Aldric's Hold", "duke-lbl", 0, CASTLE_AT),
        (-34, 31, "the market", "sm", 0),
        (66, -30, "DUNMERE", "town", 0),
        (22, -180, "to Kingsford", "sm", 0), (-156, 8, "the west road", "sm", 0),
        (-2, 98, "to the wars", "sm", -84), 
    ]
    for x, y, t, cls, rot, *anchor in names:
        if anchor:
            dx, dy = shift(anchor[0])
            x, y = x + dx, y + dy
        else:
            x, y = remap((x, y))
        o.append(label(x, y, t, cls, rotate=rot))
    for n, kind, name, at, mouth, huts, note in LAIRS:
        dx, dy = shift(at)
        o.append(label(at[0] + dx, at[1] + {"forest": 23, "cave": 38, "fort": -32, "tents": 22}[kind] + dy, name, "lair-lbl"))
    return "".join(o)


def site_anchor(letter):
    """Where a loot place stands, for moving it: its body, or its letter's spot when that is close enough."""
    return ANCHOR.get(letter) or next(at for l, name, at, note in SITES if l == letter)


def rect(x0, y0, x1, y1, cls="bld"):
    return f'<rect class="{cls}" x="{x0}" y="{y0}" width="{x1 - x0}" height="{y1 - y0}"/>'


def piece(name, at, faces, cls="bld"):
    return f'<path class="{cls}" d="{path(footprint(name, at, faces), True)}"/>'


def places():
    o = []
    k = len(o)
    # A, the abbey: a walled precinct, church on the north of the cloister, ranges round it, barn and fishponds
    o.append('<g transform="translate(8 -72)">')
    o.append(rect(82, 66, 150, 120, "precinct"))
    o.append(rect(108, 84, 128, 98, "garth"))
    o.append(rect(96, 70, 136, 80) + '<path class="bld" d="M136,70 a5,5 0 0 1 0,10 Z"/>')
    o.append(rect(128, 80, 135, 104) + rect(104, 98, 135, 105) + rect(100, 80, 106, 105))
    o.append(rect(86, 98, 96, 116) + rect(110, 110, 122, 115))
    o.append('<ellipse class="pond" cx="143" cy="90" rx="3.6" ry="6"/><ellipse class="pond" cx="143" cy="107" rx="3.6" ry="6"/>')
    o.append('<rect class="keep" x="79" y="70" width="6" height="7"/></g>')
    o[k:] = [moved(site_anchor('A'), "".join(o[k:]))]
    k = len(o)
    # B, the mayor's house in its walled yard
    o.append(rect(-30, -80, -4, -54, "yardwall"))
    o.append(piece("hall", [-17, -73], [-17, -54]) + piece("stables", [-24, -60], [-17, -66]) + piece("hovel", [-9, -60], [-17, -66]))
    o[k:] = [moved(site_anchor('B'), "".join(o[k:]))]
    k = len(o)
    # D, the inn: the house on the road and its yard behind
    o.append(rect(-104, -34, -80, -8, "yardwall") + piece("hall", [-92, -3], [-92, 10]) + piece("longhouse", [-100, -21], [-92, -21])
             + piece("stables", [-90, -30], [-90, -21]) + piece("hovel", [-84, -18], [-92, -18]))
    o[k:] = [moved(site_anchor('D'), "".join(o[k:]))]
    k = len(o)
    # the alehouse over your cellar
    o.append('<g class="home"><circle cx="-38" cy="-14" r="5.6"/><path d="M-40.4,-15.4 h4.8 M-40.4,-13.6 h4.8 M-40.4,-11.8 h4.8"/></g>')
    o[k:] = [moved(None, "".join(o[k:]))]
    k = len(o)
    # E, the wagons on the heath road
    o.append('<rect class="bld" x="154" y="-33" width="7" height="3" transform="rotate(-14 157 -31)"/>'
             '<rect class="bld burnt" x="160" y="-28" width="7" height="3" transform="rotate(30 163 -26)"/>')
    o[k:] = [moved(site_anchor('E'), "".join(o[k:]))]
    k = len(o)
    # F, the charcoal burners
    o.append(piece("hovel", [-146, -62], [-136, -58]) + piece("hovel", [-152, -54], [-140, -56]))
    o.append('<circle class="kiln" cx="-138" cy="-66" r="3"/><circle class="kiln" cx="-156" cy="-64" r="2.6"/>')
    o[k:] = [moved(site_anchor('F'), "".join(o[k:]))]
    k = len(o)
    # G, the hermit's cell and its cross
    o.append(piece("hovel", [-72, -138], [-62, -134]) + '<path class="cross" d="M-62,-130 v-6 M-64,-134 h4"/>')
    o[k:] = [moved(site_anchor('G'), "".join(o[k:]))]
    k = len(o)
    # H, the sheepfold
    o.append('<circle class="fold" cx="-38" cy="-104" r="8"/>' + piece("hovel", [-28, -104], [-38, -104]))
    o[k:] = [moved(site_anchor('H'), "".join(o[k:]))]
    k = len(o)
    # J, the lime kiln
    o.append('<circle class="kiln" cx="-100" cy="-124" r="3.4"/>' + piece("hovel", [-92, -120], [-100, -110]))
    o[k:] = [moved(site_anchor('J'), "".join(o[k:]))]
    k = len(o)
    # K, the west bar: the toll house and a bar across the road
    o.append(piece("hovel", [-106, 5], [-106, 14]) + '<path class="bar" d="M-110,9 v9"/>')
    o[k:] = [moved(site_anchor('K'), "".join(o[k:]))]
    k = len(o)
    # L, the forester's lodge in its clearing
    o.append(piece("longhouse", [-112, -52], [-106, -40]) + piece("kennels", [-122, -44], [-112, -40]))
    o[k:] = [moved(site_anchor('L'), "".join(o[k:]))]
    k = len(o)
    # N, the windmill on its mound, the miller's house by the road
    o.append('<circle class="mound" cx="34" cy="62" r="6"/><rect class="bld" x="31" y="59" width="6" height="6" transform="rotate(20 34 62)"/>'
             '<path class="sails" d="M27,55 L41,69 M41,55 L27,69"/>')
    o[k:] = [moved(site_anchor('N'), "".join(o[k:]))]
    k = len(o)
    k = len(o)
    # S, the farm in its walled yard
    o.append('<g transform="translate(0 -16)">')
    o.append(rect(14, 97, 52, 121, "yardwall") + piece("longhouse", [24, 103], [24, 115]) + piece("barn", [40, 115], [40, 104])
             + piece("hovel", [30, 115], [40, 110]) + '<circle class="mound" cx="46" cy="102" r="2.6"/><circle class="mound" cx="47" cy="108" r="2.2"/>' + '</g>')
    o[k:] = [moved(site_anchor('S'), "".join(o[k:]))]
    for letter, name, at, note in SITES:
        dx, dy = shift(site_anchor(letter))
        x, y = r(at[0] + dx), r(at[1] + dy)
        o.append(f'<g class="site" data-s="{letter}" tabindex="0"><circle class="gold" cx="{x}" cy="{y}" r="5.2"/>'
                 f'<text class="gold-n" x="{x}" y="{float(y) + 2.4}">{letter}</text></g>')
    return "".join(o)


def stores_today():
    """The village's searchable spots as they are in its file: in a building, or out in the open."""
    built, cottages = {}, 0
    for b in VILLAGE["buildings"]:
        bid = b.get("id")
        if bid is None and b.get("kind", "cottage") == "cottage":
            cottages += 1
            bid = f"c{cottages}"
        built[bid] = b
    dots = []
    for c in VILLAGE["containers"]:
        if c.get("in"):
            b = built[c["in"]]
            size = PIECES[b["piece"]]
            fx, fy = b["faces"][0] - b["at"][0], b["faces"][1] - b["at"][1]
            n = math.hypot(fx, fy) or 1
            fx, fy = fx / n, fy / n
            room_x = size["length"] / 2 - (size.get("thick", 0.16) + 0.55)
            room_y = size["width"] / 2 - (size.get("thick", 0.16) + 0.55)
            along, across = c["spot"][0] * room_x, c["spot"][1] * room_y
            x, y = b["at"][0] + fy * along + fx * across, b["at"][1] - fx * along + fy * across
        elif "at" in c:
            x, y = c["at"]
        else:
            continue
        dots.append(f'<circle class="store" cx="{r(x)}" cy="{r(y)}" r="0.9"/>')
    return "".join(dots)

def castle():
    """The castle's walls and buildings, in its own metres."""
    o = [f'<path class="cditch-edge" d="{smooth(blob(2, 4, 38, 47, 0.03, 16, 12), True)}"/>',
         f'<path class="cditch" d="{smooth(blob(2, 4, 38, 47, 0.03, 16, 12), True)}"/>',
         '<rect class="cditch-x" x="-30" y="1.6" width="62" height="5"/>',
         f'<path class="cward" d="{path(UPPER, True)}"/><path class="cward" d="{path(LOWER, True)}"/>']
    for x0, y0, x1, y1 in [(h[1], h[2], h[3], h[4]) for h in HALLS]:
        o.append(rect(x0, y0, x1, y1, "cb"))
    o.append('<path class="cb" d="M22,-12 a3.5,3.5 0 0 1 0,7 Z"/>')   # the chapel's apse
    o.append('<circle class="cwell" cx="-4" cy="-11" r="1.4"/>')
    o.append(f'<path class="cw" d="{path(UPPER, True)}"/><path class="cw" d="{path(LOWER, True)}"/>')
    o.append('<path class="cgap" d="M-12,-32.4 l3.6,-0.9"/>')   # the postern
    for x, y in TOWERS:
        o.append(rect(x - 3, y - 3, x + 3, y + 3, "ct"))
    for x, y in ROUND_TOWERS:
        o.append(f'<circle class="ct" cx="{x}" cy="{y}" r="2.8"/>')
    o.append(rect(6, -30, 20, -16, "ct") + rect(9, -27, 17, -19, "ckin") + rect(0, -26, 6, -18, "ct") + rect(20, -28, 23, -24, "ct"))
    o.append(rect(-4, -4, 4, 2, "ct") + '<rect class="cbridge" x="-1.6" y="2" width="3.2" height="6"/>')
    o.append('<circle class="ct" cx="2" cy="44.5" r="3.6"/><circle class="ct" cx="10.6" cy="44" r="3.6"/>'
             + rect(2, 40, 10.6, 46, "ct") + '<rect class="cpass" x="4.7" y="39" width="3.2" height="8"/>'
             + '<rect class="cbridge" x="4.7" y="47" width="3.2" height="6"/>')
    return "".join(o)


def castle_plan():
    """The castle drawn large, on its hill, with its parts numbered."""
    k = CASTLE["scale"]
    o = [f'<g transform="scale({k})">{hill(0, 6, 46, 54, 4, 21)}{castle()}</g>']
    for n, (x, y), name, note in CASTLE_KEY:
        x, y = r(x * k), r(y * k)
        o.append(f'<g class="pk" data-k="{n}"><circle cx="{x}" cy="{y}" r="2.4"/><text x="{x}" y="{float(y) + 1}">{n}</text></g>')
    o.append('<g transform="translate(-36 -38)"><rect class="sc-d" width="8" height="1.2"/><rect class="sc-l" x="8" width="8" height="1.2"/>'
             '<text class="psc" x="0" y="-1.4">0</text><text class="psc" x="16" y="-1.4">20 m</text></g>')
    o.append('<g transform="translate(34 -36)"><path class="rose-d" d="M0,-6 L1.4,0 L0,6 L-1.4,0 Z"/><text class="psc" x="0" y="-7.4">N</text></g>')
    return f'<svg id="plan" viewBox="-40 -44 84 94" role="img" aria-label="Plan of Aldric&#39;s Hold">{o and "".join(o)}</svg>'

DEFS = """<defs>
<symbol id="tree" overflow="visible"><ellipse cx="1.4" cy="1.6" rx="3.2" ry="1.3" class="t-shade"/>
<path class="t-crown" d="M-3.1,0.3 C-3.6,-2.6 -1.6,-5 0,-4.9 C1.8,-5.1 3.6,-2.8 3.1,0.2 C2,1.2 -2,1.3 -3.1,0.3 Z"/>
<path class="t-light" d="M-1.9,-1.3 C-2,-3 -0.8,-4 0.2,-4.1"/></symbol>
<marker id="arrow-g" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0,0 L10,5 L0,10 Z" class="ah-g"/></marker>
<marker id="arrow-d" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0,0 L10,5 L0,10 Z" class="ah-d"/></marker>
<filter id="paper"><feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="4" seed="3"/>
<feColorMatrix values="0 0 0 0 0.42  0 0 0 0 0.32  0 0 0 0 0.18  0 0 0 0.16 0"/><feComposite in2="SourceGraphic" operator="in"/></filter>
</defs>"""


def frame():
    o = [f'<rect class="sheet" x="{-W - 14}" y="{TOP - 14}" width="{2 * W + 28}" height="{BOT - TOP + 28}"/>',
         f'<rect x="{-W - 14}" y="{TOP - 14}" width="{2 * W + 28}" height="{BOT - TOP + 28}" filter="url(#paper)"/>']
    ticks = []
    for x in range(-150, 151, 50):
        ticks.append(f"M{x},{TOP} v-5 M{x},{BOT} v5")
    for y in range(-150, 151, 50):
        ticks.append(f"M{-W},{y} h-5 M{W},{y} h5")
    o.append(f'<path class="ticks" d="{" ".join(ticks)}"/>')
    o.append(f'<rect class="border" x="{-W}" y="{TOP}" width="{2 * W}" height="{BOT - TOP}"/>')
    o.append(f'<rect class="border2" x="{-W - 9}" y="{TOP - 9}" width="{2 * W + 18}" height="{BOT - TOP + 18}"/>')
    return "".join(o)


def overlay():
    o = [f'<g transform="translate({W - 20} {BOT - 26})"><circle class="rose-ring" r="13"/>',
         '<path class="rose-d" d="M0,-16 L3,0 L0,16 L-3,0 Z"/><path class="rose-l" d="M0,-16 L3,0 L-3,0 Z"/>',
         '<path class="rose-d" d="M-11,0 L0,2 L11,0 L0,-2 Z"/>', '<text class="rose-n" x="0" y="-19">N</text></g>',
         f'<g transform="translate(-56 {TOP + 12})">']
    for i in range(4):
        o.append(f'<rect class="{"sc-d" if i % 2 == 0 else "sc-l"}" x="{i * 12.5}" y="0" width="12.5" height="2.6"/>')
    o.append('<text class="sc" x="0" y="-3">0</text><text class="sc" x="25" y="-3">25</text><text class="sc" x="50" y="-3">50 m</text></g>')
    return "".join(o)


def page():
    world = f'<svg id="map" viewBox="{-W - 14} {TOP - 14} {2 * W + 28} {BOT - TOP + 28}" role="img" aria-label="Draft map of Dunmere and the land round it">{DEFS}{frame()}<clipPath id="world"><rect x="{-W}" y="{TOP}" width="{2 * W}" height="{BOT - TOP}"/></clipPath><g clip-path="url(#world)">{svg()}</g>{overlay()}</svg>'
    sites = "".join(f'<li data-s="{l}"><b class="num gold">{l}</b><div><h3>{name}</h3><p>{note}</p></div></li>'
                    for l, name, at, note in SITES)
    lairs = "".join(
        f'<li data-n="{n}"><b class="num">{n}</b><div><h3>{name}</h3><p>{note}</p></div></li>' for n, kind, name, at, mouth, huts, note in LAIRS)
    tpl = (ROOT / "tools/world_map_draft.html").read_text(encoding="utf-8")
    key = "".join(f'<li data-k="{n}"><b class="num pn">{n}</b><div><h3>{name}</h3><p>{note}</p></div></li>'
                  for n, at, name, note in CASTLE_KEY)
    return tpl.replace("{{PLAN}}", castle_plan()).replace("{{CASTLE_KEY}}", key).replace("{{MAP}}", world).replace("{{LAIRS}}", lairs).replace("{{SITES}}", sites)


if __name__ == "__main__":
    OUT.write_text(page(), encoding="utf-8")
    print(OUT, OUT.stat().st_size)
