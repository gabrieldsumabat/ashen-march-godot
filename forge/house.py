"""Forges a timber-framed cottage: a rubble plinth, a frame of dark timbers with daub between them,
a thatched roof, a plank door, shuttered windows and a stone chimney. Every size is a parameter
(Cottage), so the same script makes the other houses of a village.

Run: blender --background --python forge/house.py -- assets/world [name]
Writes assets/world/<name>.glb. Blender's axes: x along the house, y across it (the door faces
-y), z up; the file is exported y-up for the game.
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PHOTOS = os.path.join(ROOT, "assets", "polyhaven", "tex")


# ---------------------------------------------------------------------- materials

def _photo(file):
    """A photographed texture as an (h, w, 3) array of display values."""
    img = bpy.data.images.load(os.path.join(PHOTOS, file))
    w, h = img.size
    out = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3].copy()
    bpy.data.images.remove(img)
    return out


def _image(name, rgb, colour_space="sRGB"):
    h, w, _ = rgb.shape
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.colorspace_settings.name = colour_space
    img.pixels = np.concatenate([np.clip(rgb, 0, 1), np.ones((h, w, 1))], axis=-1).astype(np.float32).ravel()
    img.pack()
    return img


def _relief(height, strength):
    """A normal map from a height picture."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.stack([-dx, -dy, np.ones_like(height)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def _material(name, colour, normal, roughness, metallic=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    shader = tree.nodes["Principled BSDF"]
    image = tree.nodes.new("ShaderNodeTexImage")
    image.image = colour
    tree.links.new(image.outputs["Color"], shader.inputs["Base Color"])
    if normal is not None:
        relief = tree.nodes.new("ShaderNodeTexImage")
        relief.image = normal
        bump = tree.nodes.new("ShaderNodeNormalMap")
        tree.links.new(relief.outputs["Color"], bump.inputs["Color"])
        tree.links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return m


def _toned(file, rgb, contrast=1.0):
    """A photograph's light and dark laid under a colour of our own."""
    grey = _photo(file).mean(axis=-1)
    light = 1.0 + (grey / grey.mean() - 1.0) * contrast
    return np.array(rgb)[None, None, :] * light[..., None]


def materials():
    """name -> (material, metres one tile of its texture covers)."""
    def photographed(name, stem, metres, roughness, tint=(1.0, 1.0, 1.0)):
        colour = _image(name, _photo(stem + "_diff.jpg") * np.array(tint)[None, None, :])
        normal = _image(name + "_n", _photo(stem + "_nor.jpg"), "Non-Color")
        return _material(name, colour, normal, roughness), metres

    planks = _photo("weathered_planks_disp.jpg").mean(axis=-1)
    plaster = _photo("clay_plaster_diff.jpg").mean(axis=-1)
    out = {
        "stone": photographed("stone", "old_stone_wall", 1.7, 0.95, (0.9, 0.88, 0.84)),
        "thatch": photographed("thatch", "thatch_roof_angled", 2.2, 1.0, (0.8, 0.74, 0.6)),
        "daub": (_material("daub", _image("daub", _toned("clay_plaster_diff.jpg", (0.74, 0.68, 0.56), 0.8)),
                           _image("daub_n", _relief(plaster, 5.0), "Non-Color"), 0.95), 1.8),
        "timber": (_material("timber", _image("timber", _toned("weathered_planks_diff.jpg", (0.2, 0.14, 0.095), 1.3)),
                             _image("timber_n", _relief(planks, 4.0), "Non-Color"), 0.85), 1.1),
        "planks": (_material("planks", _image("planks", _toned("weathered_planks_diff.jpg", (0.36, 0.27, 0.18), 1.2)),
                             _image("planks_n", _relief(planks, 4.0), "Non-Color"), 0.85), 1.0),
        "iron": (_material("iron", _image("iron", _toned("rust_coarse_01_diff.jpg", (0.09, 0.08, 0.075), 0.6)), None, 0.6, 0.8), 0.5),
        "earth": (_material("earth", _image("earth", _photo("dirt_diff.jpg") * 0.8), _image("earth_n", _photo("dirt_nor.jpg"), "Non-Color"), 1.0), 2.0),
    }
    return out


# ---------------------------------------------------------------------- building

class Builder:
    """Gathers boxes and faces, one mesh for each material."""

    def __init__(self, stuff, seed=1):
        self.stuff = stuff
        self.meshes = {name: bmesh.new() for name in stuff}
        self.uv = {name: bm.loops.layers.uv.new("uv") for name, bm in self.meshes.items()}
        self.rng = random.Random(seed)

    def box(self, stuff, size, centre, turn=None, grain=None, rough=0.0):
        """A box of a material. turn: a rotation; grain: the box's own axis (0, 1, 2) its wood's
        grain runs along; rough: degrees it is knocked out of true, as hand-built things are."""
        bm = self.meshes[stuff]
        uv = self.uv[stuff]
        tile = self.stuff[stuff][1]
        half = Vector(size) / 2.0
        turn = (turn or Matrix.Identity(3)).to_3x3()
        if rough:
            for axis in "XYZ":
                turn = turn @ Matrix.Rotation(math.radians(self.rng.uniform(-rough, rough)), 3, axis)
        shift = Vector((self.rng.random(), self.rng.random()))
        corners = [Vector((sx * half.x, sy * half.y, sz * half.z)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        faces = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))
        normals = (0, 0, 1, 1, 2, 2)
        for quad, across in zip(faces, normals):
            verts = [bm.verts.new(Vector(centre) + turn @ corners[i]) for i in quad]
            face = bm.faces.new(verts)
            flat = [a for a in (0, 1, 2) if a != across]
            if grain is not None and grain in flat:
                flat = [a for a in flat if a != grain] + [grain]   # the photographed boards run up the picture
            elif 2 in flat:
                flat = [a for a in flat if a != 2] + [2]   # up the wall is up the picture
            for loop, i in zip(face.loops, quad):
                loop[uv].uv = (corners[i][flat[0]] / tile + shift.x, corners[i][flat[1]] / tile + shift.y)

    def face(self, stuff, points, uvs):
        """One face through points, given its picture's corners in metres."""
        bm = self.meshes[stuff]
        tile = self.stuff[stuff][1]
        face = bm.faces.new([bm.verts.new(Vector(p)) for p in points])
        for loop, (u, v) in zip(face.loops, uvs):
            loop[self.uv[stuff]].uv = (u / tile, v / tile)

    def objects(self, name):
        made = []
        for stuff, bm in self.meshes.items():
            if not bm.faces:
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


class Cottage:
    """A cottage's sizes, in metres, and what stands in each wall. A wall's openings are
    (kind, along, width): "door" or "window", its middle along the wall from the wall's left end as
    you face it from outside."""
    length = 7.2          # along x
    width = 4.8           # across y
    plinth = 0.45         # the rubble footing's height
    storey = 2.15         # from the plinth to the eaves
    pitch = 50.0          # the roof's slope, degrees
    eaves = 0.55          # how far the thatch overhangs the long walls
    verge = 0.4           # and the gables
    thatch = 0.34         # its thickness
    post = 0.2            # a timber's width
    stud_gap = 1.2        # about how far apart the studs stand
    front = (("door", 2.3, 0.95), ("window", 5.2, 0.7))
    back = (("window", 2.0, 0.7),)
    left = ()
    right = (("window", 2.4, 0.6),)
    chimney = True        # a stone stack outside the left gable
    seed = 3


WALL = 0.16               # the daub's thickness
DOOR_HEIGHT = 1.85
WINDOW_SILL = 1.05        # above the plinth
WINDOW_HEIGHT = 0.75


def build(c, b):
    eave = c.plinth + c.storey
    rise = (c.width / 2.0) * math.tan(math.radians(c.pitch))
    ridge = eave + rise
    hx, hy = c.length / 2.0, c.width / 2.0
    # each wall: where its left end is as you face it from outside, the way it runs, the way out
    walls = {
        "front": (Vector((-hx, -hy, 0)), Vector((1, 0, 0)), Vector((0, -1, 0)), c.length, c.front),
        "back": (Vector((hx, hy, 0)), Vector((-1, 0, 0)), Vector((0, 1, 0)), c.length, c.back),
        "left": (Vector((-hx, hy, 0)), Vector((0, -1, 0)), Vector((-1, 0, 0)), c.width, c.left),
        "right": (Vector((hx, -hy, 0)), Vector((0, 1, 0)), Vector((1, 0, 0)), c.width, c.right),
    }
    for start, along, out, span, openings in walls.values():
        _wall(c, b, start, along, out, span, openings, eave)
    for sign in (-1.0, 1.0):
        _gable(c, b, sign * hx, sign, eave, rise)
    _roof(c, b, eave, ridge)
    if c.chimney:
        _chimney(c, b, -hx, ridge)
    b.box("earth", (c.length - 0.1, c.width - 0.1, 0.1), (0, 0, c.plinth - 0.12))


def _turned_to(along, out):
    """A rotation taking a box's x to along the wall, its y to the way out, its z up."""
    return Matrix((along, out, Vector((0, 0, 1)))).transposed()


def _wall(c, b, start, along, out, span, openings, eave):
    turn = _turned_to(along, out)
    low = c.plinth

    def at(u, z, off=0.0):
        return start + along * u + out * off + Vector((0, 0, z))

    def piece(stuff, u0, u1, z0, z1, thick, off=0.0, grain=None, rough=0.0):
        if u1 - u0 < 0.01 or z1 - z0 < 0.01:
            return
        b.box(stuff, (u1 - u0, thick, z1 - z0), at((u0 + u1) / 2.0, (z0 + z1) / 2.0, off), turn, grain=grain, rough=rough)

    holes = []
    for kind, mid, wide in openings:
        if kind == "door":
            holes.append((kind, mid - wide / 2.0, mid + wide / 2.0, 0.12, low + DOOR_HEIGHT))
        else:
            holes.append((kind, mid - wide / 2.0, mid + wide / 2.0, low + WINDOW_SILL, low + WINDOW_SILL + WINDOW_HEIGHT))
    holes.sort(key=lambda h: h[1])
    # the plinth and the daub, broken where something opens through them
    edges = [0.0]
    for _, u0, u1, z0, z1 in holes:
        edges += [u0, u1]
    edges.append(span)
    for i in range(0, len(edges), 2):
        piece("stone", edges[i] - (0.07 if i == 0 else 0.0), edges[i + 1] + (0.07 if i + 2 == len(edges) else 0.0), 0.0, low, 0.36, off=0.02)
        piece("daub", edges[i], edges[i + 1], low, eave, WALL)
    for kind, u0, u1, z0, z1 in holes:
        piece("daub", u0, u1, z1, eave, WALL)
        if kind == "window":
            piece("stone", u0, u1, 0.0, low, 0.36, off=0.02)
            piece("daub", u0, u1, low, z0, WALL)
    # the frame: sill beam, wall plate, posts at the corners and beside every opening, studs
    # between, a rail at half height, braces down from the corner posts
    t = c.post
    proud = WALL + 0.07
    for kind, u0, u1, z0, z1 in holes:
        piece("timber", u0 - t, u0, (0.12 if kind == "door" else low + t), eave - t, proud, grain=2, rough=0.4)
        piece("timber", u1, u1 + t, (0.12 if kind == "door" else low + t), eave - t, proud, grain=2, rough=0.4)
        piece("timber", u0, u1, z1, z1 + t * 0.8, proud, grain=0)
        if kind == "window":
            piece("timber", u0, u1, z0 - t * 0.7, z0, proud + 0.03, grain=0)
            for bar in (1, 2):   # bars across the opening
                mid = u0 + (u1 - u0) * bar / 3.0
                piece("timber", mid - 0.02, mid + 0.02, z0, z1, 0.04, grain=2)
            shutter = u1 + t + 0.02
            piece("planks", shutter, shutter + (u1 - u0) * 0.92, z0 - 0.02, z1 + 0.02, 0.035, off=proud / 2.0 + 0.03, grain=2, rough=1.2)
            for z in (z0 + 0.12, z1 - 0.12):
                piece("iron", shutter - 0.03, shutter + (u1 - u0) * 0.6, z - 0.018, z + 0.018, 0.012, off=proud / 2.0 + 0.055)
        else:
            _door(c, b, at, turn, u0, u1, z0, z1, proud)
    solid = [(0.0, t), (span - t, span)] + [(u0 - t, u1 + t) for _, u0, u1, _, _ in holes]
    last = 0.0
    for u0, u1, z0, z1 in sorted([(h[1], h[2], h[3], h[4]) for h in holes if h[0] == "door"] + [(span, span, 0, 0)]):
        piece("timber", last, u0, low, low + t, proud + 0.04, grain=0, rough=0.2)   # the sill beam, on the plinth
        last = u1
    piece("timber", -0.04, span + 0.04, eave - t, eave, proud + 0.02, grain=0, rough=0.2)   # the wall plate
    piece("timber", 0.0, t, low + t, eave - t, proud + 0.02, grain=2, rough=0.3)
    piece("timber", span - t, span, low + t, eave - t, proud + 0.02, grain=2, rough=0.3)
    rail = low + c.storey * 0.5
    gaps = _between(solid, span)
    for g0, g1 in gaps:
        piece("timber", g0, g1, rail - t * 0.4, rail + t * 0.4, proud, grain=0, rough=0.3)
        count = int((g1 - g0) / c.stud_gap)
        for k in range(1, count + 1):
            u = g0 + (g1 - g0) * k / (count + 1)
            piece("timber", u - t * 0.4, u + t * 0.4, low + t, eave - t, proud, grain=2, rough=0.5)
    for u, lean in ((t, 1.0), (span - t, -1.0)):   # a brace from each corner post down to the sill
        if any(u0 - 0.9 < u < u1 + 0.9 for _, u0, u1, _, _ in holes):
            continue
        reach = min(0.95, rail - low - t)
        middle = at(u + lean * reach / 2.0, low + t + reach / 2.0)
        b.box("timber", (reach * 1.42, proud, t * 0.7), middle, turn @ Matrix.Rotation(math.radians(-45.0 * lean), 3, "Y"), grain=0)


def _between(solid, span):
    """The stretches of a wall no post or opening stands in."""
    out = []
    last = 0.0
    for u0, u1 in sorted(solid):
        if u0 - last > 0.25:
            out.append((last, u0))
        last = max(last, u1)
    return out


def _door(c, b, at, turn, u0, u1, z0, z1, proud):
    """A plank door standing a little open on its hinges, its iron straps, and a stone step."""
    wide = u1 - u0
    swing = Matrix.Rotation(math.radians(-22.0), 3, "Z")   # hinged on its left jamb, opening inward
    hinge = at(u0 + 0.02, 0.0, -0.04)

    def on_door(x, z, depth=0.0):
        return hinge + turn @ (swing @ Vector((x, depth, 0))) + Vector((0, 0, z))

    b.box("planks", (wide - 0.04, 0.05, z1 - z0 - 0.04), on_door((wide - 0.04) / 2.0, (z0 + z1) / 2.0), turn @ swing, grain=2)
    for z in (z0 + 0.3, z1 - 0.3):
        b.box("iron", (wide * 0.7, 0.014, 0.05), on_door(wide * 0.36, z, 0.032), turn @ swing)
    b.box("iron", (0.03, 0.03, 0.12), on_door(wide - 0.14, (z0 + z1) / 2.0, 0.04), turn @ swing)
    b.box("stone", (wide + 0.3, 0.5, 0.14), at((u0 + u1) / 2.0, 0.05, 0.36), turn, rough=1.0)


def _gable(c, b, x, sign, eave, rise):
    """The triangle of wall under the roof at an end of the house, and its timbers."""
    hy = c.width / 2.0
    out = Vector((sign, 0, 0))
    t = c.post
    proud = WALL + 0.07
    for face_x, flip in ((x + sign * WALL / 2.0, False), (x - sign * WALL / 2.0, True)):
        points = [(face_x, -hy, eave), (face_x, hy, eave), (face_x, 0.0, eave + rise)]
        b.face("daub", points[::-1] if flip else points, [(0, 0), (c.width, 0), (hy, rise)])
    turn = _turned_to(Vector((0, 1, 0)) * sign, out)
    b.box("timber", (t * 0.9, proud, rise - 0.1), (x, 0.0, eave + (rise - 0.1) / 2.0), turn, grain=2, rough=0.3)   # the king post
    slope = math.hypot(hy, rise)
    for side in (-1.0, 1.0):   # a rafter down each slope, and a strut under it
        lean = math.atan2(rise, hy) * side
        b.box("timber", (slope, proud + 0.02, t * 0.8), (x, side * hy / 2.0, eave + rise / 2.0 - 0.06),
              Matrix.Rotation(-lean, 3, "X") @ Matrix.Rotation(math.pi / 2, 3, "Z"), grain=0)
        b.box("timber", (t * 0.7, proud, rise * 0.42), (x, side * hy * 0.5, eave + rise * 0.21), turn, grain=2, rough=0.5)
    b.box("timber", (hy * 1.0, proud, t * 0.7), (x, 0.0, eave + rise * 0.5), turn, grain=0, rough=0.3)   # the collar


def _roof(c, b, eave, ridge):
    """Thatch: a thick coat on each slope, sagging a little between the gables and never quite
    even, its eaves cut off square and its ridge capped with a roll."""
    hx = c.length / 2.0 + c.verge
    hy = c.width / 2.0
    run = hy + c.eaves
    rise_per_run = math.tan(math.radians(c.pitch))
    slope_length = run / math.cos(math.radians(c.pitch))
    across, down = 28, 12
    rng = random.Random(c.seed)
    bumps = [[rng.uniform(-0.018, 0.018) for _ in range(down + 1)] for _ in range(across + 1)]
    lift = c.thatch / math.cos(math.radians(c.pitch))
    for side in (-1.0, 1.0):
        def top(i, j):
            x = -hx + 2 * hx * i / across
            y = run * j / down
            sag = -0.07 * math.sin(math.pi * i / across) * math.sin(math.pi * min(1.0, j / down + 0.2))
            return Vector((x, side * y, ridge + 0.06 - y * rise_per_run + lift + sag + bumps[i][j]))

        def under(i, j):
            x = -hx + 2 * hx * i / across
            y = run * j / down
            return Vector((x, side * y, ridge + 0.06 - y * rise_per_run))

        for i in range(across):
            for j in range(down):
                quad = [top(i, j), top(i + 1, j), top(i + 1, j + 1), top(i, j + 1)]
                uvs = [(2 * hx * (i + di) / across, slope_length * (j + dj) / down) for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1))]
                b.face("thatch", quad if side > 0 else quad[::-1], uvs if side > 0 else uvs[::-1])
            quad = [under(i, 0), under(i, down), under(i + 1, down), under(i + 1, 0)]
            uvs = [(2 * hx * i / across, 0), (2 * hx * i / across, slope_length), (2 * hx * (i + 1) / across, slope_length), (2 * hx * (i + 1) / across, 0)]
            b.face("thatch", quad if side > 0 else quad[::-1], uvs if side > 0 else uvs[::-1])
            quad = [top(i, down), top(i + 1, down), under(i + 1, down), under(i, down)]   # the cut eave
            uvs = [(2 * hx * i / across, 0), (2 * hx * (i + 1) / across, 0), (2 * hx * (i + 1) / across, c.thatch), (2 * hx * i / across, c.thatch)]
            b.face("thatch", quad if side > 0 else quad[::-1], uvs if side > 0 else uvs[::-1])
        for i, flip in ((0, False), (across, True)):   # the verges
            for j in range(down):
                quad = [top(i, j + 1), top(i, j), under(i, j), under(i, j + 1)]
                uvs = [(slope_length * (j + 1) / down, c.thatch), (slope_length * j / down, c.thatch), (slope_length * j / down, 0), (slope_length * (j + 1) / down, 0)]
                turned = flip != (side < 0)
                b.face("thatch", quad[::-1] if turned else quad, uvs[::-1] if turned else uvs)
    # the ridge roll
    around = 8
    for i in range(across):
        for k in range(around):
            def on_roll(ii, kk):
                a = math.pi * (kk / around) - math.pi / 2.0
                x = -hx - 0.03 + (2 * hx + 0.06) * ii / across
                wobble = bumps[ii][kk % (down + 1)] * 1.5
                return Vector((x, 0.36 * math.sin(a), ridge + lift + 0.02 + 0.2 * math.cos(a) + wobble - 0.07 * math.sin(math.pi * ii / across)))
            quad = [on_roll(i, k), on_roll(i + 1, k), on_roll(i + 1, k + 1), on_roll(i, k + 1)]
            b.face("thatch", quad, [(2 * hx * (i + di) / across, 0.9 * (k + dk) / around) for di, dk in ((0, 0), (1, 0), (1, 1), (0, 1))])
    # the rafter feet under the eaves
    turn_down = math.radians(c.pitch)
    count = int(c.length / 0.75)
    for k in range(count + 1):
        x = -c.length / 2.0 + 0.1 + (c.length - 0.2) * k / count
        for side in (-1.0, 1.0):
            y = side * (hy + c.eaves * 0.45)
            b.box("timber", (0.09, c.eaves * 1.5, 0.1), (x, y, ridge + 0.0 - (hy + c.eaves * 0.45) * rise_per_run),
                  Matrix.Rotation(-turn_down * side, 3, "X"), grain=1, rough=0.5)


def _chimney(c, b, x, ridge):
    """A stone stack against the outside of a gable, narrowing as it rises past the ridge."""
    base = 1.15
    for z0, z1, wide, deep in ((0.0, 2.3, base, 0.75), (2.3, ridge - 0.4, base * 0.82, 0.62), (ridge - 0.4, ridge + 0.75, base * 0.62, 0.52)):
        b.box("stone", (deep, wide, z1 - z0), (x - deep / 2.0 - 0.02, 0.0, (z0 + z1) / 2.0), rough=0.4)
    b.box("stone", (0.64, base * 0.74, 0.1), (x - 0.28, 0.0, ridge + 0.8), rough=0.6)


HOUSES = {"cottage": Cottage}


def main(out_dir, names):
    os.makedirs(out_dir, exist_ok=True)
    stuff = materials()
    for name in names or list(HOUSES):
        plan = HOUSES[name]()
        builder = Builder(stuff, plan.seed)
        build(plan, builder)
        made = builder.objects(name)
        bpy.ops.object.select_all(action="DESELECT")
        for obj in made:
            obj.select_set(True)
            for poly in obj.data.polygons:
                poly.use_smooth = obj.name.endswith("thatch")
        path = os.path.join(out_dir, name + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_animations=False,
                                  export_image_format="AUTO")
        print("FORGE wrote %s: %d faces" % (path, sum(len(o.data.polygons) for o in made)))
        for obj in made:
            bpy.data.objects.remove(obj)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(ROOT, "assets", "world"), args[1].split(",") if len(args) > 1 else [])
