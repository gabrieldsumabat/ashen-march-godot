"""Lays the wider world of docs/world-redesign.md into data/villages/dunmere.json: Aldric's Hold,
St Osyth's Abbey, the four bandit holds and the loot places round the village, each where the map
draft (tools/world_map_draft.py) drew it once its places were pulled in toward the green.

The village's own 25 buildings, its roads, fences and stores are left as they are in the file.
Everything this script lays carries "site": the place it belongs to; running it again takes out
whatever carries one and lays it afresh, so the file can be laid out as often as the plan changes.
What it takes out of the old village for good: the river, the open fields, the two soldiers' camps
and the old ways out.

Run: python tools/lay_out_world.py
"""
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILE = ROOT / "data/villages/dunmere.json"

HALF = 150
EDGES = {"west": -150, "east": 150, "north": -150, "south": 102}
CASTLE = (41.0, -108.7)   # the draft's castle, a little east of where the rule put it, so its ditch clears the old road
CASTLE_SCALE = 0.8
GONE_PLACES = ["south_ford", "charcoal_trail", "mill_road", "old_road", "ferry", "undercroft_tunnel", "drovers_gate", "mill_race"]
OLD_CAMPS = [(-66, 54), (74, -40)]   # the soldiers' camps of the old village: their tents, fires and stores go

out = {key: [] for key in ("roads", "ditches", "walls", "buildings", "zones", "scatter", "fences", "props", "old_props", "fires", "containers", "relief")}
places = {}


def r(v):
    return round(v, 1)


def at_castle(x, y):
    """A place of the draft's castle plan (its own metres) as a place on the ground."""
    return [r(CASTLE[0] + x * CASTLE_SCALE), r(CASTLE[1] + y * CASTLE_SCALE)]


def road(site, name, width, points):
    out["roads"].append({"name": name, "width": width, "points": [[r(x), r(y)] for x, y in points], "site": site})


def wall(site, of, points, closed=False):
    pts = [[r(x), r(y)] for x, y in points]
    out["walls"].append({"of": of, "points": pts + [pts[0]] if closed else pts, "site": site})


def ditch(site, width, points):
    out["ditches"].append({"width": width, "points": [[r(x), r(y)] for x, y in points], "site": site})


def mound(site, outline, height, bank):
    """A hill: level at its height inside the outline, falling to the ground over its bank (Relief)."""
    out["relief"].append({"kind": "mound", "outline": [[r(x), r(y)] for x, y in outline], "height": height, "bank": bank, "site": site})


def pit(site, outline, depth, bank):
    """Ground dug out: level at its depth inside the outline, its sides a cliff over its bank."""
    out["relief"].append({"kind": "pit", "outline": [[r(x), r(y)] for x, y in outline], "depth": depth, "bank": bank, "site": site})


def ramp(site, points, width, shoulder):
    """A way between the ground at its first point and at its last, level across its width."""
    out["relief"].append({"kind": "ramp", "points": [[r(x), r(y)] for x, y in points], "width": width, "shoulder": shoulder, "site": site})


def building(site, piece, bid, kind, at, faces, astride=False):
    b = {"piece": piece, "id": bid, "kind": kind, "at": [r(at[0]), r(at[1])], "faces": [r(faces[0]), r(faces[1])], "site": site}
    if astride:
        b["astride"] = True
    out["buildings"].append(b)


def zone(site, name, at, radius, glade=0.0, patrol=True):
    z = {"id": site, "name": name, "at": [r(at[0]), r(at[1])], "radius": radius, "site": site}
    if glade:
        z["glade"] = glade
    if not patrol:
        z["patrol"] = False
    out["zones"].append(z)


def prop(site, piece, at, turn=0, model=False, of=None, name=None):
    """of: the side whose thing it is, gone from the map when that side goes (HolyWar). name: what
    the raid finds it by."""
    p = {"model" if model else "piece": piece, "at": [r(at[0]), r(at[1])], "turn": turn, "site": site}
    if of:
        p["of"] = of
    if name:
        p["name"] = name
    out["props"].append(p)


def old_prop(site, kind, at, turn=0):
    out["old_props"].append({"type": kind, "at": [r(at[0]), r(at[1])], "turn": turn, "site": site})


def fire(site, kind, at, of=None):
    f = {"kind": kind, "at": [r(at[0]), r(at[1])], "site": site}
    if of:
        f["of"] = of
    out["fires"].append(f)


def inside(site, kind, bid, spot):
    out["containers"].append({"kind": kind, "in": bid, "spot": list(spot), "site": site})


def outside(site, kind, at):
    out["containers"].append({"kind": kind, "at": [r(at[0]), r(at[1])], "site": site})


def trees(site, centre, radius, count, of="trees"):
    out["scatter"].append({"of": of, "centre": list(centre), "radius": radius, "count": count, "site": site})


def ring(cx, cy, rx, ry, n):
    return [(cx + rx * math.cos(math.tau * k / n), cy + ry * math.sin(math.tau * k / n)) for k in range(n)]


def curve(p0, p1, p2, p3, n):
    pts = []
    for k in range(n + 1):
        t = k / n
        a, b, c, d = (1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t ** 3
        pts.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return pts


# ---------------------------------------------------------------------- the roads out of the village

def roads():
    road("roads", "the west road", 3.6, [(-88, 10), (-102, 9.5), (-117, 9.8), (-137, 10.2), (-150, 10.5)])
    road("roads", "the heath road", 3.6, [(88, -16), (100, -18), (118, -21.3), (137, -23), (150, -24)])
    road("roads", "the old road north", 3.0, [(4, -88), (-13.9, -104.6), (-15.8, -119.6), (4.5, -130), (8.8, -138), (10, -150)])
    road("roads", "the south road end", 3.0, [(2, 88), (4.5, 102)])
    road("roads", "the quarry track", 2.2, [(-56, -88), (-65, -89), (-78, -96), (-81, -104.5), (-94, -104.5), (-103, -107.5)])   # down the ramp into the quarry
    road("roads", "the kiln path", 1.6, [(-78, -96), (-75, -110), (-68.5, -121)])
    road("roads", "the outpost track", 1.8, [(-110, 9.7), (-109.7, 19), (-104.5, 26.5), (-104.5, 49.5)])   # square to the ditch where it crosses
    road("roads", "the lodge ride", 1.6, [(-110, 9.7), (-112, -12), (-111, -30), (-104, -39.5)])
    road("roads", "the burners' ride", 1.4, [(-104, -39.5), (-112, -52), (-122, -65.5)])
    road("roads", "the combe track", 1.8, [(116, -21), (112.5, -30.6), (106, -43.6), (106, -50)])
    road("roads", "the farm lane", 2.0, [(4.5, 80), (18.5, 71.6), (31.1, 66.3)])
    road("roads", "the farm gate", 1.8, [(31.1, 66.3), (31.1, 80)])
    road("roads", "the camp track", 2.0, [(61, -6), (63.5, 20), (66, 42), (74, 50.5), (88, 53), (100, 55), (100, 70)])   # round the abbey's wall, and square to the camp's ditch
    places.update({"west_road": [-145, 10.4], "heath_road": [145, -23.6], "north_road": [9.6, -145], "south_road": [4.2, 97]})


# ---------------------------------------------------------------------- Aldric's Hold

def castle():
    s = "castle"
    upper = [at_castle(*p) for p in ((-22, -30), (2, -36), (24, -30), (30, -14), (24, -0.5), (-18, -0.5), (-26, -14))]
    lower = [at_castle(*p) for p in ((-24, 8.6), (26, 8.6), (30, 22), (18, 42), (-12, 44), (-28, 26))]
    wall(s, "curtain", upper, closed=True)
    wall(s, "curtain", lower, closed=True)
    moat = ring(42.6, -106.75, 35.5, 38.25, 28)
    ditch(s, 5.0, moat + [moat[0]])
    mound(s, ring(42.6, -106.75, 40.0, 42.75, 48), 6.0, 12.0)   # the hill it stands on: the castle and its ditch are its level top; its foot stops short of the mayor's yard
    ditch(s, 3.2, [(7.2, -105.45), (78.0, -105.45)])
    for corner in (upper[6], upper[1], upper[3], upper[0]):
        prop(s, "curtain_tower", corner)
    for x, y in (lower[5], lower[2], (39.2, -74.0), (52.8, -74.9)):
        prop(s, "round_tower", (x, y))
    road(s, "the castle road", 3.4, [(6, -58), (5.3, -62.5), (24.6, -62.3), (40, -62), (46, -64.5), (46, -74.5), (46, -85), (42, -96), (41, -101.8), (41, -110.7), (41, -118)])
    road(s, "the postern path", 1.6, [(4.5, -130), (9, -125.3), (21.5, -125.3), (25.5, -125.3)])   # square to the ditch where it crosses
    building(s, "gatehouse", "castle_gate", "gatehouse", (46, -74.5), (46, -64), astride=True)
    building(s, "gatehouse", "castle_inner_gate", "gatehouse", (41, -110.7), (41, -100), astride=True)
    building(s, "keep", "castle_keep", "keep", (51, -126.5), (41, -126.5))
    building(s, "hall", "castle_hall", "castle", (34, -129), (34, -118))
    building(s, "chapel", "castle_chapel", "chapel", (54, -114.5), (54, -125))
    building(s, "store", "castle_kitchen", "castle", (29, -115.5), (37, -115.5))
    building(s, "stables", "castle_stables", "stables", (25.5, -92.5), (35, -92.5))
    building(s, "smithy", "castle_smithy", "smithy", (56, -96.5), (46, -96.5))
    building(s, "store", "castle_granary", "castle", (55.5, -86.5), (46, -86.5))
    building(s, "longhouse", "castle_lodgings", "castle", (34.5, -81.5), (34.5, -91))
    zone(s, "Aldric's Hold", (42.6, -106), 40, glade=44, patrol=False)
    prop(s, "well", (37.5, -120.5), 30)
    prop(s, "cart", (49.5, -90), 200)
    for at in ((43.6, -79), (48.4, -79), (38.6, -99.2), (43.4, -99.2), (44.2, -123.8), (44.2, -129.2)):
        fire(s, "brazier", at)
    old_prop(s, "hay", (30.5, -86), 20)
    inside(s, "coffer", "castle_keep", (-0.8, -0.8))
    inside(s, "chest", "castle_keep", (0.8, -0.8))
    inside(s, "armoury", "castle_keep", (-0.85, 0.2))
    inside(s, "armoury", "castle_keep", (0.85, 0.2))
    inside(s, "rack", "castle_keep", (0.0, -0.85))
    inside(s, "chest", "castle_keep", (-0.85, 0.8))
    inside(s, "chest", "castle_hall", (-0.9, -0.82))
    inside(s, "desk", "castle_hall", (-0.9, 0.82))
    inside(s, "sack", "castle_hall", (0.9, 0.82))
    inside(s, "barrel", "castle_hall", (-0.35, 0.86))
    inside(s, "altar", "castle_chapel", (-0.71, 0.0))
    inside(s, "chest", "castle_chapel", (-0.9, -0.8))
    inside(s, "barrel", "castle_kitchen", (0.86, 0.5))
    inside(s, "sack", "castle_kitchen", (-0.5, 0.84))
    inside(s, "crate", "castle_kitchen", (0.5, 0.84))
    inside(s, "sack", "castle_stables", (0.8, -0.6))
    inside(s, "crate", "castle_stables", (-0.6, -0.6))
    inside(s, "toolbox", "castle_smithy", (0.2, -0.82))
    inside(s, "rack", "castle_smithy", (0.6, -0.82))
    inside(s, "crate", "castle_smithy", (-0.15, -0.82))
    inside(s, "sack", "castle_granary", (-0.5, 0.84))
    inside(s, "sack", "castle_granary", (-0.8, -0.6))
    inside(s, "barrel", "castle_granary", (0.86, 0.5))
    inside(s, "barrel", "castle_granary", (0.86, -0.5))
    inside(s, "crate", "castle_granary", (0.5, 0.84))
    inside(s, "chest", "castle_lodgings", (0.86, 0.78))
    inside(s, "sack", "castle_lodgings", (-0.86, 0.78))
    inside(s, "sack", "castle_lodgings", (-0.86, -0.7))
    inside(s, "rack", "castle_lodgings", (0.3, -0.8))
    outside(s, "rack", (49.6, -79.5))
    outside(s, "crate", (51.5, -92))
    outside(s, "woodpile", (32.5, -112))
    places.update({"castle_gate": [46, -68.5], "castle_ward": [46, -82], "garrison_gate": [46, -79.5], "garrison_inner": [41, -98.5], "garrison_keep": [43.2, -126.5]})


# ---------------------------------------------------------------------- St Osyth's Abbey

def abbey():
    s = "abbey"
    wall(s, "precinct", [(70, -8), (137, -8), (137, 44), (70, 44)], closed=True)
    road(s, "the abbey road", 2.6, [(60, -9), (63, -4.5), (66, -2.8), (82, -2.8)])
    building(s, "gatehouse", "abbey_gate", "gatehouse", (69.6, -2.8), (60, -2.8), astride=True)
    building(s, "abbey_church", "abbey_church", "chapel", (105, -0.5), (105, 10))
    building(s, "hall", "abbey_dorter", "abbey", (119.5, 14.5), (109, 14.5))
    building(s, "hall", "abbey_frater", "abbey", (103, 27), (103, 17))
    building(s, "stone_house", "abbey_cellarer", "abbey", (90, 12), (97, 12))
    building(s, "store", "abbey_stores", "abbey", (90, 22.5), (97, 22.5))
    building(s, "barn", "abbey_barn", "barn", (78.5, 31), (88, 31))
    building(s, "stone_house", "abbey_infirmary", "infirmary", (103.6, 37), (103.6, 30))
    building(s, "stone_house", "sacristy", "chapel", (124.5, -1.5), (124.5, 8))   # kept locked: the sacristan's book is in it (MapDb "locks")
    zone("abbey_church", "The Abbey Church", (105, 10.5), 12, patrol=False)   # the cloister before its doors: where its holders stand and the fight is fought
    zone(s, "St Osyth's Abbey", (103.5, 18), 37, glade=40, patrol=False)
    prop(s, "well", (97.5, 17.5), 10)
    prop(s, "cross", (133.5, 3), 0)
    for k in range(6):
        prop(s, "grave", (127 + 2.2 * (k % 3), 8 + 3.2 * (k // 3)), 90 + (k * 7) % 11 - 5)
    for at in ((74.5, -5.4), (74.5, -0.2), (112.2, 5.4), (114.6, 5.4)):
        fire(s, "brazier", at)
    inside(s, "altar", "abbey_church", (-0.87, 0.0))
    inside(s, "chest", "abbey_church", (-0.92, -0.8))
    inside(s, "desk", "abbey_church", (-0.92, 0.8))
    inside(s, "coffer", "abbey_dorter", (-0.9, -0.82))
    inside(s, "chest", "abbey_dorter", (0.9, 0.82))
    inside(s, "desk", "abbey_dorter", (-0.9, 0.82))
    inside(s, "barrel", "abbey_frater", (-0.35, 0.86))
    inside(s, "crate", "abbey_frater", (0.35, 0.86))
    inside(s, "sack", "abbey_frater", (0.9, 0.82))
    inside(s, "barrel", "abbey_cellarer", (0.86, 0.8))
    inside(s, "barrel", "abbey_cellarer", (0.6, 0.82))
    inside(s, "chest", "abbey_cellarer", (-0.7, -0.8))
    inside(s, "barrel", "abbey_stores", (0.86, 0.5))
    inside(s, "sack", "abbey_stores", (-0.5, 0.84))
    inside(s, "crate", "abbey_stores", (0.5, 0.84))
    inside(s, "crate", "abbey_barn", (0.5, -0.8))
    inside(s, "sack", "abbey_barn", (0.86, 0.8))
    inside(s, "sack", "abbey_barn", (0.45, 0.3))
    inside(s, "medchest", "abbey_infirmary", (0.86, 0.8))
    inside(s, "medchest", "abbey_infirmary", (0.86, -0.7))
    inside(s, "chest", "abbey_infirmary", (-0.7, -0.8))
    inside(s, "desk", "sacristy", (-0.7, -0.75))
    inside(s, "chest", "sacristy", (0.75, -0.75))
    outside(s, "herbpatch", (100, 12))
    outside(s, "herbpatch", (110, 18))
    outside(s, "herbpatch", (130.5, 30))
    outside(s, "remains", (84, 2.5))
    outside(s, "woodpile", (86.5, 38))
    places.update({"abbey": [103.5, 16], "abbey_house": [105, -0.5], "abbey_gate": [64, -3.4], "abbey_court": [80, 3.5], "preceptor": [105, 7], "quartermaster": [95.6, 14.2]})


# ---------------------------------------------------------------------- the Sultan's camp

def sultan_camp():
    """The Sultan's men's camp on the heath south of the abbey: a ring ditch, a fence of stakes inside
    it with one way in, facing the abbey; tents round a fire, the store tent, the Emir's pavilion
    and his standard before it. What is theirs ("of") goes when they go."""
    s = "sultan_lines"   # not "_camp": a camp is a place the Duke's guards make for
    side = "mamluks"
    x, y = 100.0, 79.0
    moat = ring(x, y, 19, 19, 24)
    ditch(s, 3.0, moat + [moat[0]])
    wall(s, "stakes", ring(x, y, 14.5, 14.5, 8), closed=True)
    zone(s, "The Sultan's Camp", (x, y), 21, glade=23, patrol=False)
    prop(s, "pavilion", (x, y + 9), 180, of=side)
    prop(s, "standard", (x - 2.4, y + 5.2), 180, of=side)
    prop(s, "store_tent", (x - 9.6, y + 1), 90, of=side, name="sultan_stores")
    for at, turn in (((x + 8.5, y - 6), 250), ((x + 10.5, y + 1.5), 270), ((x + 8, y + 8.5), 300), ((x - 8, y + 9), 60), ((x - 8.5, y - 7), 110), ((x + 5.5, y - 10.5), 200)):
        prop(s, "tent", at, turn, of=side)
    fire(s, "fire", (x, y - 1), of=side)
    fire(s, "brazier", (x - 1.9, y - 13), of=side)
    fire(s, "brazier", (x + 1.9, y - 13), of=side)
    outside(s, "coffer", (x + 2.3, y + 5.6))
    outside(s, "rack", (x + 6, y - 2.5))
    outside(s, "medchest", (x + 6.5, y + 5))
    outside(s, "crate", (x - 9.5, y + 5.5))
    outside(s, "sack", (x - 10.5, y - 3.5))
    outside(s, "barrel", (x - 5.5, y + 6))
    outside(s, "chest", (x + 4.5, y - 7))
    places.update({"sultan_lines": [x, y - 1.5], "sultan_gate": [x, y - 12], "sultan_way": [x, y - 23.5], "emir": [x, y + 4.6], "dragoman": [x - 6.2, y + 1], "sultan_stores": [x - 9.6, y + 1]})


# ---------------------------------------------------------------------- the four holds

def rock_woods():
    """The quarry: a bowl cut four metres into the ground, rock faces standing round its floor, one
    ramp down into it from the east, and a cave in its north face where the band's leader sits."""
    s = "rock_woods"
    deep = 4.0
    face = [(-87, -99), (-92, -95), (-102, -93), (-116, -94), (-124, -99), (-127, -108), (-126, -118), (-122, -126), (-114, -130),
            (-98, -130), (-90, -126), (-86, -118), (-86, -110)]   # clockwise from the south of the way in, so every face looks in
    wall(s, "rock", face)
    pit(s, [(-85, -97), (-91, -93), (-102, -91), (-117, -92), (-126, -98), (-129, -108), (-128, -119), (-123.5, -127.5), (-115, -132),
            (-112, -132), (-112, -139), (-100, -139), (-100, -132), (-97, -132), (-88.5, -127.5), (-84, -118.5), (-84, -110)], deep, 1.0)
    ramp(s, [(-81, -104.5), (-94, -104.5)], 4.5, 1.0)
    building(s, "cave", "rock_cave", "hold", (-106, -134), (-106, -120))
    building(s, "store", "rock_shed", "hold", (-93.5, -113.5), (-104, -113.5))
    building(s, "hovel", "rock_hut", "hold", (-118, -108), (-108, -108))
    zone(s, "Rock Woods", (-106, -112), 27, glade=31, patrol=False)
    fire(s, "fire", (-106, -111))
    for at, turn in (((-119, -101), 20), ((-109, -99), 75), ((-100, -99.5), 140)):
        prop(s, "rock_09", at, turn, model=True)
    prop(s, "cart_wreck", (-99, -110), 60)
    inside(s, "hoard", "rock_cave", (0.0, -0.75))
    inside(s, "chest", "rock_cave", (-0.8, -0.6))
    inside(s, "sack", "rock_cave", (0.8, -0.6))
    inside(s, "barrel", "rock_cave", (0.85, 0.3))
    inside(s, "rack", "rock_cave", (-0.85, 0.3))
    inside(s, "crate", "rock_shed", (0.5, 0.84))
    inside(s, "sack", "rock_shed", (-0.5, 0.84))
    inside(s, "toolbox", "rock_shed", (0.86, -0.5))
    inside(s, "chest", "rock_hut", (0.8, -0.7))
    inside(s, "sack", "rock_hut", (-0.8, -0.7))
    outside(s, "woodpile", (-112, -103))
    outside(s, "crate", (-101, -115))
    places.update({"rock_woods": [-106, -114], "rock_woods_gate": [-80.5, -104.5], "rock_woods_house": [-106, -134.5]})


def forest_camp():
    s = "forest_camp"
    x, y = 105.9, -65.6
    building(s, "longhouse", "forest_hut", "hold", (97.5, -70), (107, -70))   # the band's main house: its leader sits in it
    building(s, "burnt_hovel", "forest_ruin", "hold", (113.9, -71.6), (105, -71.6))
    building(s, "hovel", "forest_store", "hold", (112, -56), (112, -46))
    zone(s, "The Forest Camp", (x, y), 15, glade=15, patrol=False)
    fire(s, "fire", (x - 2, y + 4))
    for at, turn in (((98, -58.5), 250), ((106.5, -77), 180), ((115.5, -64), 100)):
        prop(s, "lean_to", at, turn)
    outside(s, "hoard", (x + 5, y + 2.5))
    outside(s, "crate", (x - 2.5, y + 4.5))
    outside(s, "sack", (x + 1.5, y - 5))
    outside(s, "barrel", (x - 3.5, y - 4))
    outside(s, "rack", (x + 7, y - 2.5))
    inside(s, "chest", "forest_hut", (0.8, -0.7))
    inside(s, "sack", "forest_hut", (-0.8, -0.7))
    inside(s, "sack", "forest_store", (0.8, -0.7))
    inside(s, "crate", "forest_store", (-0.8, -0.7))
    places.update({"forest_camp": [x + 1.5, y + 0.5], "forest_camp_gate": [106, -51.5], "forest_camp_house": [97.5, -70]})


def outpost():
    s = "outpost"
    x, y = -104.5, 57.2
    side = 14.0
    wall(s, "palisade", [(x - side, y - side), (x + side, y - side), (x + side, y + side), (x - side, y + side)], closed=True)
    moat = ring(x, y, 25, 25, 24)
    ditch(s, 4.0, moat + [moat[0]])
    for sx in (-1, 1):
        for sy in (-1, 1):
            prop(s, "palisade_tower", (x + sx * side, y + sy * side), 0)
    building(s, "tower", "outpost_tower", "hold", (x, y + 2.3), (x, y - 20))
    building(s, "longhouse", "outpost_hall", "hold", (x - 8.5, y - 4.5), (x, y - 4.5))
    building(s, "hovel", "outpost_hut", "hold", (x + 9.5, y + 8.5), (x, y + 8.5))
    zone(s, "The Fortified Outpost", (x, y), 22, glade=29, patrol=False)
    fire(s, "fire", (x + 7.5, y - 7))
    fire(s, "brazier", (x - 2.2, y - side + 1.6))
    fire(s, "brazier", (x + 2.2, y - side + 1.6))
    inside(s, "hoard", "outpost_tower", (0.0, -0.7))
    inside(s, "rack", "outpost_tower", (-0.7, -0.65))
    inside(s, "chest", "outpost_tower", (0.7, -0.65))
    inside(s, "crate", "outpost_hall", (0.86, 0.78))
    inside(s, "sack", "outpost_hall", (-0.86, 0.78))
    inside(s, "barrel", "outpost_hall", (-0.86, -0.7))
    inside(s, "sack", "outpost_hut", (0.8, -0.7))
    inside(s, "crate", "outpost_hut", (-0.8, -0.7))
    outside(s, "rack", (x + 10.5, y - 10))
    outside(s, "woodpile", (x - 9, y + 10))
    places.update({"outpost": [x, y - 6.5], "outpost_gate": [x, y - 21], "outpost_house": [x - 8.5, y - 4.5]})


def refugee_camp():
    s = "refugee_camp"
    x, y = -45.0, 74.5
    building(s, "longhouse", "refugee_hut", "hold", (-56.5, 81), (-46, 81))   # the band's main house: its leader sits in it
    zone(s, "The Refugee Camp", (x, y), 16, glade=17, patrol=False)
    for at, turn in (((-51.5, 66), 30), ((-56, 71), 200), ((-47, 85.5), 120), ((-40, 82), 300)):
        old_prop(s, "tent", at, turn)
    prop(s, "cart", (-29.5, 66), 100)
    prop(s, "cart", (-30, 77.5), 80)
    prop(s, "cart_wreck", (-33, 85), 150)
    fire(s, "fire", (-45.5, 73.5))
    outside(s, "hoard", (-40.5, 76.5))
    outside(s, "crate", (-49.5, 70.5))
    outside(s, "sack", (-50, 78.5))
    outside(s, "barrel", (-43, 79))
    outside(s, "rack", (-41, 70))
    inside(s, "chest", "refugee_hut", (0.8, -0.7))
    inside(s, "sack", "refugee_hut", (-0.8, -0.7))
    inside(s, "crate", "boathouse", (-0.6, -0.6))
    inside(s, "sack", "boathouse", (0.6, -0.6))
    places.update({"refugee_camp": [-46.5, 76], "refugee_camp_gate": [-41.5, 63.5], "refugee_camp_house": [-56.5, 81]})


# ---------------------------------------------------------------------- the loot places

def mayor():
    s = "mayor"
    wall(s, "yard", [(-30, -80), (-4, -80), (-4, -54), (-30, -54)], closed=True)
    road(s, "the mayor's lane", 2.0, [(5, -66.5), (-4, -65), (-13, -64.5)])
    building(s, "hall", "mayor_house", "hall", (-17, -73.7), (-17, -54))
    building(s, "stables", "mayor_stables", "stables", (-26, -61.6), (-17, -61.6))
    building(s, "hovel", "mayor_lodge", "cottage", (-9, -59.2), (-17, -59.2))
    zone(s, "The Mayor's House", (-17, -67), 17, glade=19)
    fire(s, "brazier", (-7.5, -67.2))
    inside(s, "coffer", "mayor_house", (-0.9, -0.82))
    inside(s, "chest", "mayor_house", (0.9, -0.82))
    inside(s, "desk", "mayor_house", (-0.9, 0.82))
    inside(s, "sack", "mayor_house", (0.9, 0.82))
    inside(s, "barrel", "mayor_house", (-0.35, 0.86))
    inside(s, "sack", "mayor_stables", (0.8, -0.6))
    inside(s, "crate", "mayor_stables", (-0.6, -0.6))
    inside(s, "chest", "mayor_lodge", (0.8, -0.7))
    outside(s, "woodpile", (-13.5, -56.5))
    outside(s, "crate", (-20.5, -66.5))


def inn():
    s = "inn"
    wall(s, "yard", [(-106, -33.4), (-82, -33.4), (-82, -7.4), (-106, -7.4)], closed=True)
    road(s, "the inn yard lane", 2.0, [(-78, 8.8), (-78, -4), (-78.5, -11.5), (-84, -12.5), (-90, -13)])
    building(s, "hall", "inn_house", "inn", (-94, -2.4), (-94, 10))
    building(s, "longhouse", "inn_rooms", "inn", (-102, -19), (-92, -19))
    building(s, "stables", "inn_stables", "stables", (-92, -29.4), (-92, -20))
    building(s, "hovel", "inn_brewhouse", "inn", (-85.5, -20), (-93, -20))
    zone(s, "The West Road Inn", (-94, -17), 18, glade=20)
    prop(s, "cart", (-88.5, -9.5), 250)
    fire(s, "brazier", (-90.2, 2.8))
    inside(s, "chest", "inn_house", (-0.9, -0.82))
    inside(s, "desk", "inn_house", (-0.9, 0.82))
    inside(s, "sack", "inn_house", (0.9, 0.82))
    inside(s, "crate", "inn_house", (0.35, 0.86))
    inside(s, "barrel", "inn_house", (-0.35, 0.86))
    inside(s, "chest", "inn_rooms", (0.86, 0.78))
    inside(s, "sack", "inn_rooms", (-0.86, 0.78))
    inside(s, "sack", "inn_rooms", (-0.86, -0.7))
    inside(s, "sack", "inn_stables", (0.8, -0.6))
    inside(s, "crate", "inn_stables", (-0.6, -0.6))
    inside(s, "barrel", "inn_brewhouse", (0.8, -0.7))
    inside(s, "barrel", "inn_brewhouse", (-0.8, -0.7))
    outside(s, "woodpile", (-103.5, -10))


def west_bar():
    s = "west_bar"
    building(s, "hovel", "west_bar_house", "toll", (-122, 4.2), (-122, 13))
    zone(s, "The West Bar", (-122, 6.5), 8)
    prop(s, "fence_broken", (-126, 13.3), 90)
    fire(s, "brazier", (-118.2, 6.8))
    inside(s, "chest", "west_bar_house", (0.8, -0.7))
    inside(s, "rack", "west_bar_house", (-0.8, -0.7))
    outside(s, "crate", (-126.5, 5))


def lodge():
    s = "lodge"
    building(s, "longhouse", "lodge_house", "lodge", (-97, -48), (-97, -38))
    building(s, "kennels", "lodge_kennels", "kennels", (-86.5, -47), (-86.5, -38))
    zone(s, "The Forester's Lodge", (-95, -45.5), 13, glade=14)
    inside(s, "rack", "lodge_house", (0.3, -0.8))
    inside(s, "chest", "lodge_house", (0.86, 0.78))
    inside(s, "barrel", "lodge_house", (-0.86, -0.7))
    inside(s, "sack", "lodge_house", (-0.86, 0.78))
    inside(s, "crate", "lodge_kennels", (-0.6, -0.6))
    outside(s, "woodpile", (-101.5, -43.5))
    outside(s, "remains", (-91, -53.5))


def burners():
    s = "burners"
    building(s, "hovel", "burners_hut", "burners", (-126, -74), (-116, -74))
    building(s, "burnt_hovel", "burners_ruin", "burners", (-133, -65), (-123, -65))
    zone(s, "The Charcoal Burners' Huts", (-127, -71), 12, glade=12)
    prop(s, "clamp", (-117, -79), 0)
    prop(s, "clamp", (-136.5, -76.5), 40)
    inside(s, "sack", "burners_hut", (0.8, -0.7))
    inside(s, "crate", "burners_hut", (-0.8, -0.7))
    inside(s, "remains", "burners_ruin", (0.3, 0.2))
    outside(s, "woodpile", (-121.5, -76))
    outside(s, "woodpile", (-131, -78))
    outside(s, "cache", (-139, -69))


def hermit():
    s = "hermit"
    building(s, "hovel", "hermit_cell", "hermit", (-58.4, -105.7), (-48, -105.7))
    zone(s, "The Hermit's Cell", (-55, -104), 9, glade=8)
    prop(s, "cross", (-48.2, -100.2), 20)
    inside(s, "medchest", "hermit_cell", (0.8, -0.7))
    inside(s, "desk", "hermit_cell", (-0.8, -0.7))
    outside(s, "cache", (-46.6, -101.8))
    outside(s, "herbpatch", (-61, -99))
    outside(s, "herbpatch", (-53, -110.5))


def sheepfold():
    s = "sheepfold"
    fold = ring(-34, -89.3, 7.5, 7.5, 8)
    wall(s, "yard", fold[1:] + [fold[0]])
    building(s, "hovel", "shepherd_hut", "sheepfold", (-22, -89.3), (-30, -89.3))
    zone(s, "The Sheepfold", (-30, -89.3), 12, glade=13)
    inside(s, "chest", "shepherd_hut", (0.8, -0.7))
    inside(s, "sack", "shepherd_hut", (-0.8, -0.7))
    outside(s, "sack", (-36, -91))
    outside(s, "crate", (-32.5, -86))
    outside(s, "remains", (-27, -95.5))


def lime_kiln():
    s = "lime_kiln"
    building(s, "hovel", "kiln_shed", "kiln", (-62, -127), (-72, -127))
    zone(s, "The Lime Kiln", (-66.5, -127), 9, glade=9)
    prop(s, "kiln", (-71.5, -130), 250)
    inside(s, "toolbox", "kiln_shed", (0.8, -0.7))
    inside(s, "chest", "kiln_shed", (-0.8, -0.7))
    outside(s, "sack", (-68, -126))
    outside(s, "crate", (-74.5, -125.5))


def windmill():
    s = "windmill"
    prop(s, "windmill", (31, 54), 20)
    building(s, "hovel", "miller_house", "mill", (41.5, 58), (33, 58))
    zone(s, "The Windmill", (37, 58), 11, glade=12)
    inside(s, "chest", "miller_house", (0.8, -0.7))
    inside(s, "sack", "miller_house", (-0.8, -0.7))
    outside(s, "sack", (26, 57.5))
    outside(s, "sack", (33, 60))
    outside(s, "crate", (35.5, 50.5))


def farm():
    s = "farm"
    wall(s, "yard", [(11, 72.3), (49, 72.3), (49, 96.3), (11, 96.3)], closed=True)
    building(s, "longhouse", "farm_house", "farm", (21, 79), (21, 90))
    building(s, "barn", "farm_barn", "barn", (37.5, 90.3), (37.5, 80))
    building(s, "hovel", "farm_byre", "farm", (26.5, 91), (26.5, 82))
    zone(s, "Southfield Farm", (30, 84.5), 21, glade=23)
    old_prop(s, "hay", (43.5, 77.5), 0)
    old_prop(s, "hay", (44.5, 82.5), 40)
    prop(s, "cart", (35.5, 77), 20)
    inside(s, "chest", "farm_house", (0.86, 0.78))
    inside(s, "sack", "farm_house", (-0.86, 0.78))
    inside(s, "barrel", "farm_house", (-0.86, -0.7))
    inside(s, "sack", "farm_barn", (0.86, 0.8))
    inside(s, "sack", "farm_barn", (0.45, 0.3))
    inside(s, "crate", "farm_barn", (0.5, -0.8))
    inside(s, "barrel", "farm_byre", (0.8, -0.7))
    inside(s, "sack", "farm_byre", (-0.8, -0.7))
    outside(s, "woodpile", (14, 84))
    outside(s, "cache", (46.5, 93.5))


def wagons():
    s = "wagons"
    zone(s, "The Waylaid Wagons", (113, -20), 9)
    prop(s, "cart", (109, -24), 15)
    prop(s, "cart_wreck", (116.5, -16.5), 215)
    old_prop(s, "gallows", (121.5, -27), 100)
    outside(s, "crate", (107, -25.5))
    outside(s, "crate", (111.5, -25))
    outside(s, "chest", (118.5, -15))
    outside(s, "sack", (114, -15))
    outside(s, "remains", (112.5, -16.5))
    outside(s, "remains", (119.5, -24.5))


def cellar():
    s = "cellar"
    prop(s, "cellar_hatch", (-38, -9.4), 180)
    zone("alehouse", "The Alehouse", (-38, -4), 9)
    places.update({"cellar": [-38, -9.4]})


def woods():
    s = "woods"
    trees(s, (-73, 44), 20, 36)
    trees(s, (74, -38), 20, 38)
    trees(s, (58, 46), 13, 16)
    trees(s, (0, 0), 62, 46)
    trees(s, (-106, -50), 25, 70)
    trees(s, (-128, -72), 15, 26)
    trees(s, (105, -75), 26, 80)
    trees(s, (-55, -108), 18, 40)
    trees(s, (-132, -22), 16, 26)
    trees(s, (-20, -122), 16, 24)
    trees(s, (92, -112), 18, 30)
    trees(s, (128, -52), 16, 26)
    trees(s, (-75, 84), 14, 20)
    trees(s, (76, 76), 20, 40)
    trees(s, (132, 72), 18, 34)
    trees(s, (-134, 86), 14, 20)
    trees(s, (0, -24), 142, 300, of="scrub")
    for at, turn in (((-78, 40), 0), ((68, 34), 90), ((-36, -66), 35), ((-60, -116), 10), ((96, -84), 60)):
        prop(s, "dead_tree_trunk" if turn == 35 else "tree_stump_01", at, turn, model=True)


# ---------------------------------------------------------------------- writing it into the village's file

def near(p, q, reach):
    return math.hypot(p[0] - q[0], p[1] - q[1]) < reach


def lay():
    laid = json.loads(FILE.read_text(encoding="utf-8"))
    for key in out:
        laid[key] = [e for e in laid.get(key, []) if "site" not in e]
    laid["half"] = HALF
    laid["edges"] = EDGES
    laid.pop("streams", None)
    laid["fields"] = []
    laid["places"] = {name: at for name, at in laid["places"].items() if name in ("boss", "osric")}
    laid["zones"] = [z for z in laid["zones"] if z["id"] not in ("west_camp", "east_camp")]
    for key in ("old_props", "fires", "containers"):
        laid[key] = [e for e in laid[key] if "at" not in e or not any(near(e["at"], camp, 12) for camp in OLD_CAMPS)]
    laid["scatter"] = []
    laid["props"] = [p for p in laid["props"] if p.get("model") not in ("tree_stump_01", "dead_tree_trunk")]
    moved = {(-80, 62): [-72, 66], (26, 78): [33, 76], (-22, -58): [-36, -58], (-24, -52): [-34, -50], (80, 22): [66, 22], (62, 70): [62, 66], (30, -70): [18, -52], (34, -62): [30, -52]}
    for c in laid["containers"]:
        if "at" in c and tuple(c["at"]) in moved:
            c["at"] = moved[tuple(c["at"])]
    for build in (roads, castle, abbey, sultan_camp, rock_woods, forest_camp, outpost, refugee_camp, mayor, inn, west_bar, lodge, burners, hermit,
                  sheepfold, lime_kiln, windmill, farm, wagons, cellar, woods):
        build()
    for key in out:
        laid.setdefault(key, []).extend(out[key])
    laid["places"].update(places)
    FILE.write_text(written(laid), encoding="utf-8", newline="\n")
    print(FILE, {key: len(laid[key]) for key in out})


def written(laid):
    """The file as it is kept: a line to each road, building, prop and store."""
    lines = ["{"]
    keys = list(laid)
    for i, key in enumerate(keys):
        value = laid[key]
        comma = "," if i < len(keys) - 1 else ""
        if isinstance(value, list) and value and isinstance(value[0], (dict, list)):
            lines.append('\t"%s": [' % key)
            lines.extend("\t\t%s%s" % (json.dumps(e), "," if n < len(value) - 1 else "") for n, e in enumerate(value))
            lines.append("\t]" + comma)
        elif isinstance(value, dict) and len(value) > 4:
            lines.append('\t"%s": {' % key)
            names = list(value)
            lines.extend('\t\t%s: %s%s' % (json.dumps(n), json.dumps(value[n]), "," if k < len(names) - 1 else "") for k, n in enumerate(names))
            lines.append("\t}" + comma)
        else:
            lines.append('\t"%s": %s%s' % (key, json.dumps(value), comma))
    lines.append("}")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    lay()
