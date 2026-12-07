"""Forges the buildings of a village. The timber-framed ones: a rubble plinth, a frame of dark
timbers with daub between them, thatch, plank doors, shuttered windows, a stone chimney. The stone
ones: thick rubble walls with dressed corners and arched openings, slates or battlements, coped
gables. Any of them whole or burnt, and with what stands inside. Every size is a parameter
(Cottage), and each other building is the cottage with its sizes, walls, openings and insides
changed (HOUSES).

Run: blender --background --python forge/house.py -- assets/world [name]
(or "sizes" for the name: only assets/world/pieces.json, each building's footprint, is written)
Writes assets/world/<name>.gltf and .bin, and into assets/world/tex the pictures every house
shares. Blender axes: x along the house, y across it (the door faces -y), z up; the file is
exported y-up for the game.
"""
import json
import math
import os
import random
import sys
import time

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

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


def _blotches(shape, size, seed):
    """Soft blotches about size pixels across that meet themselves at the picture's edges."""
    h, w = shape
    spectrum = np.fft.fft2(np.random.default_rng(seed).standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    out = np.fft.ifft2(spectrum * np.exp(-(fx ** 2 + fy ** 2) * size ** 2 * 20.0)).real
    return out / out.std()


def materials():
    """name -> (material, metres one tile of its texture covers)."""
    def photographed(name, stem, metres, roughness, tint=(1.0, 1.0, 1.0), greyed=0.0):
        photo = _photo(stem + "_diff.jpg")
        photo = photo * (1.0 - greyed) + photo.mean(axis=-1, keepdims=True) * greyed
        colour = _image(name, photo * np.array(tint)[None, None, :])
        normal = _image(name + "_n", _photo(stem + "_nor.jpg"), "Non-Color")
        return _material(name, colour, normal, roughness), metres

    planks = _photo("weathered_planks_disp.jpg").mean(axis=-1)
    plaster = _photo("clay_plaster_diff.jpg").mean(axis=-1)
    # limewashed unevenly, and crazed in patches where the clay has dried and moved
    cracks = np.exp(-(_blotches(plaster.shape, 36.0, 11) / 0.022) ** 2) * np.clip(_blotches(plaster.shape, 130.0, 12) - 0.2, 0.0, 1.0)
    daub = _toned("clay_plaster_diff.jpg", (0.76, 0.69, 0.56), 1.0)
    daub *= ((1.0 + 0.1 * _blotches(plaster.shape, 90.0, 7) + 0.05 * _blotches(plaster.shape, 14.0, 8)) * (1.0 - 0.45 * cracks))[..., None]
    plaster = plaster - 0.25 * cracks
    out = {
        "stone": photographed("stone", "old_stone_wall", 1.7, 0.95, (1.0, 0.98, 0.94), 0.35),
        "thatch": photographed("thatch", "thatch_roof_angled", 2.2, 1.0, (0.94, 0.87, 0.7)),
        "daub": (_material("daub", _image("daub", daub),
                           _image("daub_n", _relief(plaster, 5.0), "Non-Color"), 0.95), 1.8),
        "timber": (_material("timber", _image("timber", _toned("weathered_planks_diff.jpg", (0.2, 0.14, 0.095), 1.3)),
                             _image("timber_n", _relief(planks, 4.0), "Non-Color"), 0.85), 1.1),
        "planks": (_material("planks", _image("planks", _toned("weathered_planks_diff.jpg", (0.36, 0.27, 0.18), 1.2)),
                             _image("planks_n", _relief(planks, 4.0), "Non-Color"), 0.85), 1.0),
        "iron": (_material("iron", _image("iron", _toned("rust_coarse_01_diff.jpg", (0.09, 0.08, 0.075), 0.6)), None, 0.6, 0.8), 0.5),
        "blocks": photographed("blocks", "medieval_blocks_05", 2.0, 0.9, (0.9, 0.89, 0.86), 0.55),
        "flags": photographed("flags", "rock_tile_floor", 1.8, 0.9, (0.85, 0.83, 0.8)),
        "slate": (_material("slate", _image("slate", _toned("rock_tile_floor_diff.jpg", (0.3, 0.32, 0.36), 1.1)),
                            _image("slate_n", _photo("rock_tile_floor_nor.jpg"), "Non-Color"), 0.7), 1.3),
        "earth": (_material("earth", _image("earth", _photo("dirt_diff.jpg") * 0.8), _image("earth_n", _photo("dirt_nor.jpg"), "Non-Color"), 1.0), 2.0),
        "rock": (_material("rock", _image("rock", _photo("rock_boulder_dry_diff.jpg") * np.array((0.78, 0.76, 0.72))[None, None, :]), None, 1.0), 3.2),
    }
    return out


def weathering(c):
    """stuff -> what weather and years have done to its colour at a place on the house: a tint
    for a point, laid over the material's own picture (which repeats, as weathering does not)."""
    low = c.plinth
    eave = low + c.storey
    rise = (c.width / 2.0) * math.tan(math.radians(c.pitch))
    burnt = c.burnt

    def soot(p):
        """How black the fire that took the roof left a place: from the top of the wall down."""
        if not burnt:
            return 0.0
        reach = 1.7 + 0.8 * noise.noise(Vector((p.x * 0.9, p.y * 0.9, 4.0)))
        return min(1.0, max(0.0, 1.0 - (eave - p.z) / reach)) ** 0.7

    def daub(p):
        damp_reach = 0.8 + 0.35 * noise.noise(Vector((p.x * 1.1, p.y * 1.1, 0.3)))
        damp = max(0.0, 1.0 - (p.z - low) / damp_reach)   # rising from the ground, and splashed
        drip = max(0.0, 1.0 - (eave - p.z) / 0.4) if p.z <= eave else 0.0   # under the eaves
        blotch = noise.noise(p * 0.8)
        streak = max(0.0, noise.noise(Vector((p.x * 3.5, p.y * 3.5, p.z * 0.3))))   # runs down the wall
        light = 0.95 - 0.3 * damp - 0.1 * drip + 0.03 * blotch - 0.09 * streak
        light *= 1.0 - 0.7 * soot(p)
        return (light, light * (1.0 - 0.03 * damp), light * (1.0 - 0.16 * damp - 0.05 * streak))

    def stone(p):
        damp = max(0.0, 1.0 - p.z / 0.6)
        light = (0.94 - 0.2 * damp + 0.05 * noise.noise(p * 0.9)) * (1.0 - 0.45 * soot(p))
        return (light * (1.0 - 0.08 * damp), light, light * (1.0 - 0.12 * damp))   # green where it stays wet

    def thatch(p):
        down = min(1.0, max(0.0, (eave + rise - p.z) / (rise + 0.5)))   # 0 at the ridge, 1 at the eaves
        patch = noise.noise(Vector((p.x * 0.5, p.y * 0.7, p.z * 0.7)))
        fine = noise.noise(Vector((p.x * 2.1, p.y * 2.0, p.z * 2.0)))
        light = 0.93 + 0.07 * patch + 0.04 * fine - 0.14 * down * down
        return (light, light, light)

    def charred(p):
        dark = 1.0 - 0.58 * soot(p)
        return (dark, dark, dark)

    def slate(p):
        light = 0.82 + 0.16 * noise.noise(p * 2.6) + 0.08 * noise.noise(Vector((p.x * 0.4, p.y * 0.5, p.z * 0.5)))
        return (light, light, light)

    out = {"daub": daub, "stone": stone, "blocks": stone, "thatch": thatch, "slate": slate}
    if burnt:
        out.update({"timber": charred, "planks": charred})
    return out


FINE = 0.4   # a weathered face is cut no coarser than this, so its tint has somewhere to change
WHOLE = ("slate",)   # but a slate is tinted as it is: one stone, one colour, near enough

# A tint is written as the eye reads it (0.5 is half as bright) and stored as light, which the game multiplies by.


# ---------------------------------------------------------------------- building

class Builder:
    """Gathers boxes and faces, one mesh for each material. What must move in the game (a door on
    its hinges) is gathered apart, as a part: boxes made while one is open (hang) go into it,
    and it is written out as a thing of its own, placed and turned as it hangs."""

    def __init__(self, stuff, seed=1, tints=None):
        self.stuff = stuff
        self.tints = tints or {}
        self.meshes = {name: bmesh.new() for name in stuff}
        self.uv = {name: bm.loops.layers.uv.new("uv") for name, bm in self.meshes.items()}
        self.rng = random.Random(seed)
        self.parts = {}     # name -> [where it hangs (a 4x4), {stuff: its mesh}, {stuff: that mesh's uv}]
        self.hanging = None

    def hang(self, name, hung):
        """Opens a part called name, hung at a place and turn (a 4x4); None closes it. A door's
        name ends in how far it opens and which way: "_m95" 95 degrees to the right as you look
        down on it, "_p100" 100 to the left."""
        self.hanging = name
        if name:
            self.parts[name] = [hung, {}, {}]

    def _into(self, stuff):
        if not self.hanging:
            return self.meshes[stuff], self.uv[stuff]
        _, meshes, uvs = self.parts[self.hanging]
        if stuff not in meshes:
            meshes[stuff] = bmesh.new()
            uvs[stuff] = meshes[stuff].loops.layers.uv.new("uv")
        return meshes[stuff], uvs[stuff]

    def box(self, stuff, size, centre, turn=None, grain=None, rough=0.0):
        """A box of a material. turn: a rotation; grain: the box's own axis (0, 1, 2) its wood's
        grain runs along; rough: degrees it is knocked out of true, as hand-built things are."""
        bm, uv = self._into(stuff)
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

    def prism(self, stuff, front, back):
        """A three-sided block: a triangle of wall, front face to back face."""
        bm = self.meshes[stuff]
        uv = self.uv[stuff]
        tile = self.stuff[stuff][1]
        f = [bm.verts.new(Vector(p)) for p in front]
        k = [bm.verts.new(Vector(p)) for p in back]
        for verts in ((f[0], f[1], f[2]), (k[2], k[1], k[0]), (f[0], k[0], k[1], f[1]), (f[1], k[1], k[2], f[2]), (f[2], k[2], k[0], f[0])):
            face = bm.faces.new(verts)
            for loop in face.loops:
                loop[uv].uv = ((loop.vert.co.x + loop.vert.co.y) / tile, loop.vert.co.z / tile)

    def _finished(self, bm, stuff, name, moved=None):
        """A gathered mesh as an object: weathered, and if it is a part's, set in that part's own frame."""
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if stuff in self.tints:
            for _ in range(0 if stuff in WHOLE else 8):
                long = [e for e in bm.edges if e.calc_length() > FINE]
                if not long:
                    break
                bmesh.ops.subdivide_edges(bm, edges=long, cuts=1, use_grid_fill=True)
            tint = bm.loops.layers.float_color.new("Color")
            for face in bm.faces:
                for loop in face.loops:
                    loop[tint] = tuple(min(1.0, max(0.0, v)) ** 2.2 for v in self.tints[stuff](loop.vert.co)) + (1.0,)
        if moved is not None:
            bmesh.ops.transform(bm, matrix=moved.inverted(), verts=bm.verts)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        if stuff in self.tints:
            mesh.color_attributes.active_color = mesh.color_attributes["Color"]
            mesh.color_attributes.render_color_index = 0
        mesh.materials.append(self.stuff[stuff][0])
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj

    def objects(self, name):
        made = [self._finished(bm, stuff, "%s_%s" % (name, stuff)) for stuff, bm in self.meshes.items() if bm.faces]
        for part, (hung, meshes, _) in self.parts.items():
            hinge = bpy.data.objects.new(part, None)
            hinge.matrix_world = hung
            bpy.context.scene.collection.objects.link(hinge)
            made.append(hinge)
            for stuff, bm in meshes.items():
                leaf = self._finished(bm, stuff, "%s_%s" % (part, stuff), hung)
                leaf.parent = hinge
                made.append(leaf)
        return made


class Cottage:
    """A cottage's sizes, in metres, and what stands in each wall. A wall's openings are
    (kind, along, width) or (kind, along, width, height), its middle along the wall from the wall's
    left end as you face it from outside. kind: "door"; "window"; "gate" (two tall leaves, for a
    cart); "bay" (a wide way in with nothing hung in it)."""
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
    chimney = True        # a stone stack outside the left gable, and its hearth inside
    roof = "thatch"       # or "slate", or "flat" (a walk behind battlements)
    burnt = False         # its roof burnt off: charred timbers standing over blackened walls
    inside = "home"       # "home", "store", "stalls", "barn", "church", "hall", "smithy", "burnt", "bare"
    walls = "timber"      # or "stone": thick masonry, arched openings (see _stone_wall for their kinds)
    masonry = "stone"     # what a stone wall is laid in: "stone" (rubble) or "blocks" (dressed)
    floor = "earth"       # or "flags"
    buttresses = False    # stone piers against the long walls
    bellcote = False      # a little arch for a bell on the right gable
    wheel = False         # a mill wheel against the right gable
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
    stone = c.walls == "stone"
    for start, along, out, span, openings in walls.values():
        (_stone_wall if stone else _wall)(c, b, start, along, out, span, openings, eave)
    if c.roof not in ("flat", "rock"):
        for sign in (-1.0, 1.0):
            (_stone_gable if stone else _gable)(c, b, sign * hx, sign, eave, rise)
    if c.roof == "flat":
        _battlements(c, b, walls, eave)
    elif c.roof == "rock":
        _rock_over(c, b, eave)
    elif c.burnt:
        _burnt_roof(c, b, eave, ridge)
        if c.roof == "slate":
            _slates(c, b, eave, ridge, True)
    elif c.roof == "thatch":
        _roof(c, b, eave, ridge)
    else:
        _slates(c, b, eave, ridge, False)
    if c.chimney:
        _chimney(c, b, -hx, ridge)
    if c.bellcote:
        _bellcote(b, hx, eave + rise + 0.45)
    if c.wheel:
        _wheel(b, hx + STONE / 2.0 + 0.55, 0.0, 1.9, 1.8)
    b.box(c.floor, (c.length - 0.1, c.width - 0.1, 0.1), (0, 0, FLOOR - 0.05))
    _inside(c, b, eave, rise)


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
    for opening in openings:
        kind, mid, wide = opening[:3]
        if kind == "window":
            holes.append((kind, mid - wide / 2.0, mid + wide / 2.0, low + WINDOW_SILL, low + WINDOW_SILL + WINDOW_HEIGHT))
        else:
            tall = DOOR_HEIGHT if kind == "door" else opening[3] if len(opening) > 3 else 2.3
            holes.append((kind, mid - wide / 2.0, mid + wide / 2.0, 0.12, low + min(tall, c.storey - c.post - 0.1)))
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
        piece("timber", u0 - t, u0, (low + t if kind == "window" else 0.12), eave - t, proud, grain=2, rough=0.4)
        piece("timber", u1, u1 + t, (low + t if kind == "window" else 0.12), eave - t, proud, grain=2, rough=0.4)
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
        elif kind == "door":
            _door(c, b, at, turn, u0, u1, z0, z1, proud)
        elif kind == "gate":
            _gate(b, at, turn, u0, u1, z0, z1)
    solid = [(0.0, t), (span - t, span)] + [(u0 - t, u1 + t) for _, u0, u1, _, _ in holes]
    last = 0.0
    for u0, u1, z0, z1 in sorted([(h[1], h[2], h[3], h[4]) for h in holes if h[0] != "window"] + [(span, span, 0, 0)]):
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


FLOOR = 0.12              # the floor inside, level with the doorstep so a man walks in without a climb
STONE = 0.55              # a stone wall's thickness
BASE = 0.3                # its dressed footing course
STONE_TALL = {"door": 2.0, "window": 1.4, "gate": 2.6, "arch": 2.2, "slit": 1.1}
STONE_SILL = {"door": 0.12, "gate": 0.12, "arch": 0.12, "window": 1.4, "slit": 1.5}


def _stone_wall(c, b, start, along, out, span, openings, eave):
    """A masonry wall. Its openings are (kind, along, width[, height[, sill]]): "door" and
    "window" under a pointed arch, "gate" (leaves hung in it) and "arch" (open) under a round one,
    "slit" under a lintel. Each is dressed with cut stone, and so are the wall's corners."""
    turn = _turned_to(along, out)
    wall = c.masonry

    def at(u, z, off=0.0):
        return start + along * u + out * off + Vector((0, 0, z))

    def piece(stuff, u0, u1, z0, z1, thick, off=0.0, rough=0.0):
        if u1 - u0 < 0.01 or z1 - z0 < 0.01:
            return
        b.box(stuff, (u1 - u0, thick, z1 - z0), at((u0 + u1) / 2.0, (z0 + z1) / 2.0, off), turn, rough=rough)

    holes = []
    for opening in openings:
        kind, mid, wide = opening[:3]
        tall = opening[3] if len(opening) > 3 else STONE_TALL[kind]
        sill = opening[4] if len(opening) > 4 else STONE_SILL[kind]
        rise = 0.0 if kind == "slit" else wide * (0.5 if kind in ("gate", "arch") else 0.55 if kind == "door" else 0.8)
        holes.append((kind, mid - wide / 2.0, mid + wide / 2.0, sill, sill + tall, max(0.0, min(rise, eave - sill - tall - 0.4))))
    holes.sort(key=lambda h: h[1])
    edges = [0.0] + [e for h in holes for e in (h[1], h[2])] + [span]
    spans = [(edges[i], edges[i + 1]) for i in range(0, len(edges), 2)]
    for u0, u1 in spans:
        piece(wall, u0, u1, 0.0, eave, STONE)
        piece(wall if wall == "rock" else "blocks", u0 - (0.05 if u0 == 0.0 else 0.0), u1 + (0.05 if u1 == span else 0.0), 0.0, BASE, STONE + 0.1)
    for kind, u0, u1, z0, z1, rise in holes:
        if z0 > 0.2:
            piece(wall, u0, u1, 0.0, z0, STONE)
            piece("blocks", u0, u1, 0.0, BASE, STONE + 0.1)
        piece(wall, u0, u1, z1 + rise, eave, STONE)
        if rise > 0.0:
            _arch(b, wall, at, turn, u0, u1, z1, rise, kind in ("door", "window"))
        else:
            piece("blocks", u0 - 0.15, u1 + 0.15, z1, z1 + 0.2, STONE + 0.06)
        if kind != "slit":   # the jambs: cut stones, long and short by turns
            z, k = z0, 0
            while z < z1 - 0.05:
                long = 0.32 if k % 2 else 0.2
                piece("blocks", u0 - long, u0, z, min(z + 0.3, z1), STONE + 0.06)
                piece("blocks", u1, u1 + long, z, min(z + 0.3, z1), STONE + 0.06)
                z += 0.3
                k += 1
        if kind == "window":
            piece("blocks", u0 - 0.1, u1 + 0.1, z0 - 0.14, z0, STONE + 0.14)
            if u1 - u0 > 0.4:
                for bar in (1, 2):
                    mid = u0 + (u1 - u0) * bar / 3.0
                    piece("iron", mid - 0.014, mid + 0.014, z0, z1 + rise * 0.55, 0.028)
        elif kind == "door":
            _door(c, b, at, turn, u0, u1, z0, z1, STONE)
        elif kind == "gate":
            _gate(b, at, turn, u0, u1, z0, z1)
    if wall == "stone":   # the corners
        for k in range(int(eave / 0.32)):
            long = 0.55 if k % 2 else 0.32
            piece("blocks", -0.03, long, k * 0.32, k * 0.32 + 0.3, STONE + 0.06)
            piece("blocks", span - long, span + 0.03, k * 0.32, k * 0.32 + 0.3, STONE + 0.06)
    if c.buttresses and span == c.length:   # down the long walls, between the windows
        for u0, u1 in spans[1:-1]:
            if u1 - u0 < 1.5:
                continue
            mid = (u0 + u1) / 2.0
            piece("blocks", mid - 0.3, mid + 0.3, 0.0, eave * 0.55, 0.7, off=STONE / 2.0 + 0.33)
            piece("blocks", mid - 0.27, mid + 0.27, eave * 0.55, eave * 0.82, 0.42, off=STONE / 2.0 + 0.2)
            b.box("blocks", (0.6, 0.5, 0.1), at(mid, eave * 0.55 + 0.1, STONE / 2.0 + 0.5), turn @ Matrix.Rotation(math.radians(-32.0), 3, "X"))


def _arch(b, wall, at, turn, u0, u1, z1, rise, pointed):
    """The wall round the head of an opening, and the ring of cut stones that carries it:
    pointed (two arcs struck from the far jambs) or round."""
    wide = u1 - u0
    mid = (u0 + u1) / 2.0
    steps = 6

    def height(u):
        if pointed:
            reach = (u1 - u) if u <= mid else (u - u0)
            return rise * math.sqrt(max(0.0, wide * wide - reach * reach)) / (wide * 0.866)
        return rise * math.sqrt(max(0.0, 1.0 - ((u - mid) / (wide / 2.0)) ** 2))

    for corner, far in ((u0, mid), (u1, mid)):
        ring = [(corner + (far - corner) * i / steps, z1 + height(corner + (far - corner) * i / steps)) for i in range(steps + 1)]
        for a, c2 in zip(ring, ring[1:]):
            fan = [(corner, z1 + rise), a, c2]
            b.prism(wall, [at(u, z, STONE / 2.0) for u, z in fan], [at(u, z, -STONE / 2.0) for u, z in fan])
            du, dz = c2[0] - a[0], c2[1] - a[1]
            long = math.hypot(du, dz)
            if long < 0.02:
                continue
            away = (-dz / long, du / long) if du > 0.0 else (dz / long, -du / long)
            b.box("blocks", (long + 0.03, STONE + 0.06, 0.22), at((a[0] + c2[0]) / 2.0 + away[0] * 0.11, (a[1] + c2[1]) / 2.0 + away[1] * 0.11),
                  turn @ Matrix.Rotation(-math.atan2(dz, du), 3, "Y"))


def _stone_gable(c, b, x, sign, eave, rise):
    """The stone triangle at an end of the house, carried up past the roof and coped."""
    hy = c.width / 2.0 + 0.12
    top = eave + rise + 0.45
    b.prism(c.masonry, [(x + sign * STONE / 2.0, y, z) for y, z in ((-hy, eave), (hy, eave), (0.0, top))],
            [(x - sign * STONE / 2.0, y, z) for y, z in ((-hy, eave), (hy, eave), (0.0, top))])
    slope = math.hypot(hy, top - eave)
    for side in (-1.0, 1.0):
        lean = math.atan2(top - eave, hy) * side
        b.box("blocks", (slope + 0.25, STONE + 0.12, 0.14), (x, side * hy / 2.0, (eave + top) / 2.0 + 0.1),
              Matrix.Rotation(-lean, 3, "X") @ Matrix.Rotation(math.pi / 2, 3, "Z"))


def _slates(c, b, eave, ridge, holed):
    """A roof of stone slates in lapped courses on boards, no two the same width. holed: after
    a fire, only what did not slide off with the rafters, most of it near the eaves."""
    pitch = math.radians(c.pitch)
    run = c.width / 2.0 + c.eaves
    slope = run / math.cos(pitch)
    hx = c.length / 2.0 - STONE / 2.0 + 0.03
    rng = random.Random(c.seed + 9)
    show, long = 0.3, 0.56
    for side in (-1.0, 1.0):
        def on_slope(x, down, above, side=side):
            return Vector((x, side * (down * math.cos(pitch) + above * math.sin(pitch)), ridge - down * math.sin(pitch) + above * math.cos(pitch)))

        if not holed:
            b.box("planks", (2 * hx, slope, 0.03), on_slope(0.0, slope / 2.0, 0.04), Matrix.Rotation(-pitch * side, 3, "X"), grain=0)
        for course in range(int(slope / show) + 1):
            foot = slope - course * show
            reach = min(long, foot)
            if reach < 0.15:
                continue
            x = -hx
            while x < hx - 0.01:
                wide = min(rng.uniform(0.26, 0.48), hx - x)
                down = foot + rng.uniform(-0.012, 0.015) - reach / 2.0
                gone = holed and noise.noise(Vector((x * 0.3, down * 0.45, side * 3.0 + c.seed))) > -0.3 + 0.5 * down / slope
                if not gone:
                    b.box("slate", (wide - 0.008, reach, 0.028), on_slope(x + wide / 2.0, down, 0.1),
                          Matrix.Rotation(-(pitch - math.radians(3.5)) * side, 3, "X"), rough=0.5)
                x += wide
    if not holed:
        b.box("blocks", (2 * hx, 0.3, 0.12), (0.0, 0.0, ridge + 0.14))


def _battlements(c, b, walls, eave):
    """A flat roof to walk on, a little below the wall top, and merlons standing on the wall."""
    if not c.burnt:
        b.box("flags", (c.length - STONE, c.width - STONE, 0.14), (0.0, 0.0, eave - 0.62))
    for start, along, out, span, _ in walls.values():
        turn = _turned_to(along, out)
        count = max(2, int(span / 1.35))
        for k in range(count):
            middle = start + along * (span * (k + 0.5) / count) + Vector((0, 0, eave))
            b.box(c.masonry, (0.78, STONE, 0.75), middle + Vector((0, 0, 0.375)), turn)
            b.box("blocks", (0.84, STONE + 0.06, 0.08), middle + Vector((0, 0, 0.79)), turn)


def _rock_over(c, b, eave):
    """The living rock over a cave: a roof of slabs, the hill heaped on it and down its sides and
    back, so only its mouth shows."""
    b.box("rock", (c.length + 2.4, c.width + 2.0, 1.2), (0.0, 0.6, eave + 0.6), rough=1.5)
    b.box("rock", (c.length * 0.8, c.width * 0.8, 1.1), (b.rng.uniform(-0.5, 0.5), 1.0, eave + 1.6), rough=3.0)
    for side in (-1.0, 1.0):
        for k in range(3):
            deep = c.width / 3.0
            b.box("rock", (2.2 + 0.5 * k, deep + 0.3, eave * (0.75 + 0.12 * k)), (side * (c.length / 2.0 + 0.9), -c.width / 2.0 + deep * (k + 0.5), eave * (0.75 + 0.12 * k) / 2.0), rough=4.0)
    b.box("rock", (c.length + 3.0, 2.6, eave + 0.8), (0.0, c.width / 2.0 + 1.1, (eave + 0.8) / 2.0), rough=2.0)
    for side in (-1.0, 1.0):   # the lips of the mouth
        b.box("rock", (1.5, 1.3, eave + 0.3), (side * (c.length / 2.0 - 0.4), -c.width / 2.0 - 0.3, (eave + 0.3) / 2.0), rough=5.0)


def _bellcote(b, x, apex):
    """Two little piers and a cap on a gable's point, a bell hung between them."""
    for side in (-1.0, 1.0):
        b.box("blocks", (STONE, 0.28, 1.0), (x, side * 0.42, apex + 0.4))
    b.box("blocks", (STONE + 0.1, 1.3, 0.16), (x, 0.0, apex + 0.98))
    b.box("blocks", (STONE + 0.1, 0.7, 0.16), (x, 0.0, apex + 1.14))
    b.box("blocks", (STONE, 1.2, 0.2), (x, 0.0, apex - 0.02))
    b.box("iron", (0.26, 0.3, 0.34), (x, 0.0, apex + 0.5))
    b.box("timber", (0.1, 0.62, 0.08), (x, 0.0, apex + 0.72), grain=1)


def _wheel(b, x, y, z, radius):
    """An undershot mill wheel on its axle: two rims, their spokes, and the paddles between."""
    b.box("timber", (1.5, 0.26, 0.26), (x - 0.2, y, z), grain=0)
    for rim in (-0.33, 0.33):
        for n in range(16):
            turn = math.tau * (n + 0.5) / 16
            b.box("timber", (0.1, radius * 0.41, 0.13), (x + rim, y + radius * math.cos(turn), z + radius * math.sin(turn)),
                  Matrix.Rotation(turn + math.pi / 2, 3, "X"), grain=1)
        for n in range(4):
            b.box("timber", (0.08, radius * 2.0, 0.1), (x + rim, y, z), Matrix.Rotation(math.pi * n / 4, 3, "X"), grain=1)
    for n in range(16):
        turn = math.tau * n / 16
        b.box("planks", (0.76, 0.04, 0.42), (x, y + (radius - 0.12) * math.cos(turn), z + (radius - 0.12) * math.sin(turn)),
              Matrix.Rotation(turn - math.pi / 2, 3, "X"), grain=0)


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
    """A plank door shut on its hinges, its iron straps, and a stone step. The door is a part of
    its own, hung on its left jamb to open inward."""
    wide = u1 - u0
    swing = Matrix.Identity(3)
    hinge = at(u0 + 0.02, 0.0, -0.04)
    b.hang("door%d_m95" % len(b.parts), Matrix.Translation(hinge) @ turn.to_4x4())

    def on_door(x, z, depth=0.0):
        return hinge + turn @ (swing @ Vector((x, depth, 0))) + Vector((0, 0, z))

    b.box("planks", (wide - 0.04, 0.05, z1 - z0 - 0.04), on_door((wide - 0.04) / 2.0, (z0 + z1) / 2.0), turn @ swing, grain=2)
    for z in (z0 + 0.3, z1 - 0.3):
        b.box("iron", (wide * 0.7, 0.014, 0.05), on_door(wide * 0.36, z, 0.032), turn @ swing)
    b.box("iron", (0.03, 0.03, 0.12), on_door(wide - 0.14, (z0 + z1) / 2.0, 0.04), turn @ swing)
    b.hang(None, None)
    b.box("stone", (wide + 0.3, 0.5, 0.14), at((u0 + u1) / 2.0, 0.05, 0.36), turn, rough=1.0)


def _gate(b, at, turn, u0, u1, z0, z1):
    """Two tall plank leaves shut on the jambs, each a part of its own, opening outward."""
    wide = (u1 - u0) / 2.0 - 0.02
    tall = z1 - z0 - 0.06
    for hinge_u, way, opens in ((u0 + 0.01, 1.0, "p100"), (u1 - 0.01, -1.0, "m100")):
        swing = Matrix.Identity(3)
        hinge = at(hinge_u, 0.0, 0.06)
        b.hang("gate%d_%s" % (len(b.parts), opens), Matrix.Translation(hinge) @ turn.to_4x4())

        def on_leaf(x, z, depth=0.0, swing=swing, hinge=hinge, way=way):
            return hinge + turn @ (swing @ Vector((x * way, depth, 0))) + Vector((0, 0, z))

        b.box("planks", (wide, 0.05, tall), on_leaf(wide / 2.0, (z0 + z1) / 2.0), turn @ swing, grain=2)
        for z in (z0 + 0.35, (z0 + z1) / 2.0, z1 - 0.35):
            b.box("planks", (wide - 0.08, 0.035, 0.13), on_leaf(wide / 2.0, z, -0.04), turn @ swing, grain=0)
        for z in (z0 + 0.35, z1 - 0.35):
            b.box("iron", (wide * 0.75, 0.014, 0.06), on_leaf(wide * 0.39, z, 0.032), turn @ swing)
        b.hang(None, None)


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
    across, down = 40, 12
    rng = random.Random(c.seed)
    bumps = [[rng.uniform(-0.018, 0.018) for _ in range(down + 1)] for _ in range(across + 1)]
    lift = c.thatch / math.cos(math.radians(c.pitch))
    for side in (-1.0, 1.0):
        # the eave is cut by eye with a knife and the verge is bundles laid end on: neither is straight
        reach = [run + 0.07 * noise.noise(Vector((i * 0.21, side * 5.0, c.seed))) + rng.uniform(-0.03, 0.03) for i in range(across + 1)]
        ends = [[rng.uniform(-0.035, 0.035) for _ in range(down + 1)] for _ in range(2)]

        def along(i, j, ends=ends):
            return -hx + 2 * hx * i / across + (ends[0][j] if i == 0 else ends[1][j] if i == across else 0.0)

        def top(i, j, reach=reach, along=along):
            y = reach[i] * j / down
            sag = -0.07 * math.sin(math.pi * i / across) * math.sin(math.pi * min(1.0, j / down + 0.2))
            worn = 0.3 * lift if j == down else 0.08 * lift if j == down - 1 else 0.0   # the top edge of the eave is rounded off
            return Vector((along(i, j), side * y, ridge + 0.06 - y * rise_per_run + lift - worn + sag + bumps[i][j]))

        def under(i, j, reach=reach, along=along):
            y = reach[i] * j / down
            return Vector((along(i, j), side * y, ridge + 0.06 - y * rise_per_run))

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


def _burnt_roof(c, b, eave, ridge):
    """What a fire leaves of a roof: charred rafters, some burnt short and some fallen, the purlins
    that tied them, and as much of the ridge pole as still hangs between the gables."""
    hy = c.width / 2.0
    rise = ridge - eave
    slope = math.hypot(hy, rise)
    rng = random.Random(c.seed + 5)
    count = int(c.length / 0.9)
    for k in range(count + 1):
        x = -c.length / 2.0 + 0.1 + (c.length - 0.2) * k / count
        for side in (-1.0, 1.0):
            fate = rng.random()
            if fate < 0.2:
                continue
            keep = 1.0 if fate > 0.55 else rng.uniform(0.4, 0.85)   # how far up from the eave it still reaches
            lean = math.atan2(rise, hy) * side
            b.box("timber", (slope * keep, 0.12, 0.13), (x, side * hy * (1.0 - keep / 2.0), eave + rise * keep / 2.0 + 0.05),
                  Matrix.Rotation(-lean, 3, "X") @ Matrix.Rotation(math.pi / 2, 3, "Z"), grain=0, rough=1.5)
    for side in (-1.0, 1.0):
        b.box("timber", (c.length + 0.3, 0.1, 0.1), (0.0, side * hy * 0.62, eave + rise * 0.38 + 0.15), grain=0, rough=0.5)
    b.box("timber", (c.length * 0.6, 0.14, 0.14), (-c.length * 0.2, 0.0, ridge + 0.03), grain=0, rough=0.8)


def _chimney(c, b, x, ridge):
    """A stone stack against the outside of a gable, narrowing as it rises past the ridge."""
    base = 1.15
    for z0, z1, wide, deep in ((0.0, 2.3, base, 0.75), (2.3, ridge - 0.4, base * 0.82, 0.62), (ridge - 0.4, ridge + 0.75, base * 0.62, 0.52)):
        b.box("stone", (deep, wide, z1 - z0), (x - deep / 2.0 - 0.02, 0.0, (z0 + z1) / 2.0), rough=0.4)
    b.box("stone", (0.64, base * 0.74, 0.1), (x - 0.28, 0.0, ridge + 0.8), rough=0.6)


def _inside(c, b, eave, rise):
    """The timbers overhead, the hearth, and whatever the building is kept for (Cottage.inside)."""
    floor = FLOOR
    thick = STONE if c.walls == "stone" else WALL
    ix, iy = c.length / 2.0 - thick / 2.0, c.width / 2.0 - thick / 2.0
    hy = c.width / 2.0
    slope = math.hypot(hy, rise)
    ties = max(1, round(c.length / 2.4) - 1)
    for n in range(ties):
        x = -c.length / 2.0 + c.length * (n + 1) / (ties + 1)
        b.box("timber", (0.2, c.width - 0.05, 0.22), (x, 0.0, eave - (0.8 if c.roof == "flat" else 0.11)), grain=1, rough=0.3)   # a tie beam
        if c.burnt or c.roof == "flat":
            continue
        for side in (-1.0, 1.0):
            lean = math.atan2(rise, hy) * side
            b.box("timber", (slope, 0.14, 0.14), (x, side * hy / 2.0, eave + rise / 2.0 - 0.12),
                  Matrix.Rotation(-lean, 3, "X") @ Matrix.Rotation(math.pi / 2, 3, "Z"), grain=0)
    if c.chimney:
        _fireplace(b, -ix, floor, eave, rise)
    elif c.inside == "home":   # no chimney: a fire on a stone in the floor, its smoke left to find the thatch
        b.box("stone", (0.9, 0.9, 0.07), (-ix + 1.3, 0.0, floor + 0.035), rough=2.0)
        _logs(b, -ix + 1.3, floor + 0.07)
    {"home": _home, "store": _store, "stalls": _stalls, "barn": _barn, "church": _church, "hall": _hall, "smithy": _smithy,
     "burnt": _wreck, "bare": lambda *_: None}[c.inside](c, b, floor, ix, iy, eave)


def _logs(b, x, z):
    for turn, y, up in ((18.0, -0.05, 0.05), (-25.0, 0.08, 0.05), (80.0, 0.0, 0.13)):
        b.box("timber", (0.09, 0.55, 0.09), (x, y, z + up), Matrix.Rotation(math.radians(turn), 3, "Z"), grain=1, rough=4.0)


def _fireplace(b, x0, floor, eave, rise):
    """A hearth stone, stone cheeks, a mantel beam and a hood rising into the gable."""
    b.box("stone", (0.95, 1.8, 0.08), (x0 + 0.475, 0.0, floor + 0.04), rough=0.5)
    b.box("stone", (0.08, 1.0, 1.15), (x0 + 0.04, 0.0, floor + 0.575))
    for side in (-1.0, 1.0):
        b.box("stone", (0.5, 0.32, 1.15), (x0 + 0.25, side * 0.62, floor + 0.575), rough=0.5)
    b.box("timber", (0.58, 1.75, 0.2), (x0 + 0.29, 0.0, floor + 1.25), grain=1, rough=0.4)
    b.box("stone", (0.44, 1.45, eave - floor - 1.35), (x0 + 0.22, 0.0, (eave + floor + 1.35) / 2.0), rough=0.3)
    b.box("stone", (0.36, 1.0, rise * 0.45), (x0 + 0.18, 0.0, eave + rise * 0.225), rough=0.3)
    _logs(b, x0 + 0.32, floor + 0.08)


def _shelves(b, x, y, floor, wide, heights):
    for z in heights:
        b.box("planks", (wide, 0.24, 0.035), (x, y - 0.12, floor + z), grain=0, rough=0.5)
        for sx in (-wide * 0.36, wide * 0.36):
            b.box("timber", (0.04, 0.18, 0.09), (x + sx, y - 0.09, floor + z - 0.062), grain=1)


def _table(b, x, y, floor, long=1.6):
    """A board on four legs, and a bench down each side of it."""
    b.box("planks", (long, 0.8, 0.05), (x, y, floor + 0.76), grain=0, rough=0.4)
    for sx in (-long / 2.0 + 0.12, long / 2.0 - 0.12):
        for sy in (-0.3, 0.3):
            b.box("timber", (0.08, 0.08, 0.735), (x + sx, y + sy, floor + 0.3675), grain=2, rough=1.0)
    for side in (-1.0, 1.0):
        b.box("planks", (long - 0.1, 0.28, 0.045), (x, y + side * 0.7, floor + 0.45), grain=0, rough=0.6)
        for sx in (-long / 2.0 + 0.2, long / 2.0 - 0.2):
            b.box("planks", (0.045, 0.26, 0.43), (x + sx, y + side * 0.7, floor + 0.215), grain=2)


def _chest(b, x, y, floor):
    b.box("planks", (0.9, 0.45, 0.4), (x, y, floor + 0.2), grain=0)
    b.box("planks", (0.94, 0.49, 0.06), (x, y, floor + 0.43), grain=0, rough=0.5)
    for sx in (-0.3, 0.3):
        b.box("iron", (0.05, 0.5, 0.47), (x + sx, y, floor + 0.235))
    b.box("iron", (0.08, 0.02, 0.1), (x, y - 0.235, floor + 0.34))


def _home(c, b, floor, ix, iy, eave):
    """What a family lives among: a table and benches, a bed with a straw pallet, a chest,
    shelves, a stool by the fire."""
    _table(b, c.length * 0.15, -0.2, floor)
    bx, by = ix - 1.05, iy - 0.55   # the bed, in the back corner far from the door
    for side in (-1.0, 1.0):
        b.box("planks", (1.9, 0.04, 0.3), (bx, by + side * 0.45, floor + 0.3), grain=0, rough=0.3)
    b.box("planks", (0.04, 0.94, 0.85), (bx + 0.95, by, floor + 0.425), grain=2)
    b.box("planks", (0.04, 0.94, 0.5), (bx - 0.95, by, floor + 0.25), grain=2)
    b.box("thatch", (1.84, 0.84, 0.16), (bx, by, floor + 0.4), rough=0.8)   # a pallet of straw
    b.box("daub", (0.3, 0.6, 0.1), (bx + 0.72, by, floor + 0.52), rough=3.0)   # a bolster
    _chest(b, bx - 1.75, iy - 0.3, floor)
    _shelves(b, -c.length * 0.21, iy, floor, 1.4, (1.15, 1.6))
    sx0, sy0 = -ix + 1.4, -0.95
    b.box("planks", (0.34, 0.34, 0.04), (sx0, sy0, floor + 0.42), grain=0, rough=3.0)
    for dx in (-0.12, 0.12):
        for dy in (-0.12, 0.12):
            b.box("timber", (0.05, 0.05, 0.4), (sx0 + dx, sy0 + dy, floor + 0.2), grain=2, rough=4.0)


def _store(c, b, floor, ix, iy, eave):
    """Goods laid up: shelves down the back wall, crates stacked at one end, sacks heaped at the
    other, a chest, a table to count on."""
    for x in (-c.length * 0.25, c.length * 0.05):
        _shelves(b, x, iy, floor, 2.0, (0.6, 1.1, 1.6))
    x = -ix + 0.45
    for row in range(3):   # crates against the left wall, some stacked two high
        y = -iy + 0.6 + row * 0.95
        size = b.rng.uniform(0.6, 0.8)
        b.box("planks", (size, size, size), (x, y, floor + size / 2.0), grain=0, rough=3.0)
        if row != 1:
            top = b.rng.uniform(0.45, 0.6)
            b.box("planks", (top, top, top), (x, y, floor + size + top / 2.0), grain=1, rough=6.0)
    for n in range(7):   # sacks
        b.box("daub", (0.55, 0.36, 0.24), (ix - 0.5 - (n % 2) * 0.3, -iy + 0.5 + (n % 4) * 0.42, floor + 0.12 + (n // 4) * 0.23),
              Matrix.Rotation(b.rng.uniform(-0.5, 0.5), 3, "Z"), rough=5.0)
    _chest(b, ix - 1.0, iy - 0.3, floor)
    _table(b, 0.3, -0.5, floor, 1.4)


def _stalls(c, b, floor, ix, iy, eave):
    """A stall behind each open bay: plank partitions out from the back wall, a manger along it,
    straw underfoot."""
    bays = sorted((o[1] - o[2] / 2.0, o[1] + o[2] / 2.0) for o in c.front if o[0] == "bay")
    if not bays:
        return
    deep = min(2.6, c.width * 0.5)
    edges = [bays[0][0] - 0.25] + [(a[1] + n[0]) / 2.0 for a, n in zip(bays, bays[1:])] + [bays[-1][1] + 0.25]
    for u in edges:
        b.box("planks", (0.05, deep, 1.35), (-c.length / 2.0 + u, iy - deep / 2.0, floor + 0.675), grain=1, rough=0.6)
        b.box("timber", (0.12, 0.12, 1.5), (-c.length / 2.0 + u, iy - deep, floor + 0.75), grain=2, rough=0.8)
    for u0, u1 in zip(edges, edges[1:]):
        mid = -c.length / 2.0 + (u0 + u1) / 2.0
        b.box("planks", (u1 - u0 - 0.1, 0.4, 0.26), (mid, iy - 0.22, floor + 0.78), grain=0, rough=0.5)   # the manger
        b.box("thatch", (u1 - u0 - 0.2, 0.3, 0.12), (mid, iy - 0.22, floor + 0.9), rough=2.0)
        b.box("thatch", ((u1 - u0) * 0.8, deep * 0.7, 0.08), (mid, iy - deep * 0.5, floor + 0.04), rough=1.5)


def _barn(c, b, floor, ix, iy, eave):
    """A loft across one end with a ladder up to it, hay on the loft and heaped under it."""
    x0 = c.length * 0.12
    b.box("planks", (ix - x0, c.width - 0.4, 0.05), ((ix + x0) / 2.0, 0.0, eave + 0.03), grain=1, rough=0.2)
    for n in range(4):
        b.box("thatch", (b.rng.uniform(1.2, 1.9), b.rng.uniform(1.2, 1.8), b.rng.uniform(0.5, 0.9)),
              (ix - 1.0 - (n % 2) * 1.5, -iy + 1.2 + (n // 2) * 2.4, eave + 0.4), Matrix.Rotation(b.rng.uniform(0, 1.5), 3, "Z"), rough=5.0)
    for size, at in (((2.4, 2.0, 0.9), (-ix + 1.5, iy - 1.3, 0.45)), ((1.7, 1.5, 0.7), (-ix + 1.4, iy - 1.3, 1.2)), ((1.6, 1.3, 0.6), (-ix + 1.2, -iy + 1.1, 0.3))):
        b.box("thatch", size, (at[0], at[1], floor + at[2]), Matrix.Rotation(b.rng.uniform(0, 1.5), 3, "Z"), rough=5.0)
    reach = eave + 0.5 - floor   # the ladder
    lean = math.radians(16.0)
    for side in (-0.22, 0.22):
        b.box("timber", (0.06, 0.06, reach / math.cos(lean)), (x0 - math.tan(lean) * reach / 2.0, -iy + 1.0 + side, floor + reach / 2.0),
              Matrix.Rotation(lean, 3, "Y"), grain=2)
    for n in range(1, 9):
        z = reach * n / 9.0
        b.box("timber", (0.04, 0.5, 0.04), (x0 - math.tan(lean) * (reach - z), -iy + 1.0, floor + z), grain=1)


ALTAR_STEP = 0.08         # a floor raised 0.1 m or more is a step no walker in the game climbs (MapRules.platforms)


def _church(c, b, floor, ix, iy, eave):
    """An altar on its step at the east end, benches either side of the way up to it, a font by
    the door. The step is low enough to walk onto."""
    b.box("flags", (2.6, c.width - 1.2, ALTAR_STEP), (-ix + 1.3, 0.0, floor + ALTAR_STEP / 2.0))
    b.box("blocks", (0.8, 1.7, 0.95), (-ix + 0.9, 0.0, floor + ALTAR_STEP + 0.475))
    b.box("blocks", (0.95, 1.9, 0.1), (-ix + 0.9, 0.0, floor + ALTAR_STEP + 1.0))
    x = -ix + (3.6 if c.length <= 14.0 else 5.0)   # a long church keeps room to walk round its altar
    while x < ix - 2.6:
        for side in (-1.0, 1.0):
            y = side * (iy * 0.5 + 0.35)
            b.box("planks", (0.3, iy - 0.9, 0.05), (x, y, floor + 0.45), grain=1, rough=0.6)
            for end in (-1.0, 1.0):
                b.box("planks", (0.28, 0.05, 0.43), (x, y + end * (iy - 1.1) / 2.0, floor + 0.215), grain=2)
        x += 1.15
    b.box("blocks", (0.42, 0.42, 0.7), (ix - 1.3, iy - 1.0, floor + 0.35))   # the font
    b.box("blocks", (0.72, 0.72, 0.3), (ix - 1.3, iy - 1.0, floor + 0.85), Matrix.Rotation(math.pi / 4, 3, "Z"))


def _hall(c, b, floor, ix, iy, eave):
    """Long tables down both sides for the household, chests against the far wall."""
    for side in (-1.0, 1.0):
        for x in (-c.length * 0.14, c.length * 0.2):
            _table(b, x, side * iy * 0.5, floor, 3.0)
    for x in (ix - 0.9, ix - 2.2):
        _chest(b, x, iy - 0.3, floor)
    _shelves(b, 0.0, iy, floor, 2.2, (1.2, 1.7))


def _smithy(c, b, floor, ix, iy, eave):
    """By the forge: the anvil on its block, a quenching trough, a bench with iron on it."""
    ax, ay = -ix + 1.9, -0.2
    b.box("timber", (0.42, 0.42, 0.55), (ax, ay, floor + 0.275), grain=2, rough=2.0)
    b.box("iron", (0.5, 0.15, 0.13), (ax, ay, floor + 0.615))
    b.box("iron", (0.2, 0.09, 0.07), (ax + 0.33, ay, floor + 0.645))
    b.box("iron", (0.24, 0.2, 0.05), (ax, ay, floor + 0.525))
    b.box("planks", (1.1, 0.45, 0.42), (-ix + 1.6, iy - 0.4, floor + 0.21), grain=0, rough=0.5)   # the trough
    bx, by = ix - 0.5, 0.2
    b.box("planks", (0.7, 1.9, 0.06), (bx, by, floor + 0.85), grain=1, rough=0.4)
    for sy in (-0.85, 0.85):
        for sx in (-0.27, 0.27):
            b.box("timber", (0.08, 0.08, 0.82), (bx + sx, by + sy, floor + 0.41), grain=2, rough=1.0)
    for n in range(5):
        b.box("iron", (0.04, b.rng.uniform(0.4, 0.9), 0.03), (bx + b.rng.uniform(-0.2, 0.2), by + b.rng.uniform(-0.5, 0.5), floor + 0.9),
              Matrix.Rotation(b.rng.uniform(-0.5, 0.5), 3, "Z"))


def _wreck(c, b, floor, ix, iy, eave):
    """What came down when the roof burnt: charred timbers lying where they fell. They are a part
    of their own ("loose"): the game lets a man walk through what lies loose on a floor, where a
    shin-high bar he cannot step over would hold him fast."""
    b.hang("loose", Matrix.Identity(4))
    for _ in range(max(4, int(c.length * 0.9))):
        long = b.rng.uniform(0.9, 2.4)
        turn = Matrix.Rotation(b.rng.uniform(0, math.pi), 3, "Z") @ Matrix.Rotation(b.rng.uniform(-0.25, 0.25), 3, "Y")
        b.box("timber", (long, 0.12, 0.12), (b.rng.uniform(-ix + 1.6, ix - 1.2), b.rng.uniform(-iy + 0.9, iy - 0.9), floor + b.rng.uniform(0.08, 0.3)), turn, grain=0)
    b.hang(None, None)


class Hovel(Cottage):
    """One room, one window, no chimney: the poorest house of a village."""
    length = 5.4
    width = 4.2
    storey = 2.05
    pitch = 48.0
    front = (("door", 1.6, 0.9), ("window", 3.9, 0.6))
    back = ()
    right = (("window", 2.1, 0.55),)
    chimney = False
    seed = 11


class Longhouse(Cottage):
    """A well-off family's house: half as long again, a door front and back."""
    length = 10.6
    width = 5.4
    storey = 2.25
    front = (("window", 1.5, 0.7), ("door", 3.6, 1.0), ("window", 6.4, 0.7), ("window", 8.9, 0.7))
    back = (("window", 2.2, 0.7), ("door", 6.6, 0.95), ("window", 8.8, 0.7))
    right = (("window", 2.7, 0.6),)
    seed = 17


class Barn(Cottage):
    length = 11.0
    width = 7.0
    storey = 2.9
    pitch = 47.0
    eaves = 0.6
    stud_gap = 1.5
    front = (("gate", 5.5, 2.6, 2.5),)
    back = (("door", 8.8, 0.95),)
    right = ()
    chimney = False
    inside = "barn"
    seed = 23


class Stables(Cottage):
    length = 12.4
    width = 5.6
    storey = 2.4
    front = (("bay", 1.9, 2.2, 2.0), ("bay", 5.0, 2.2, 2.0), ("bay", 8.1, 2.2, 2.0), ("door", 10.9, 1.0))
    back = (("window", 3.0, 0.6), ("window", 9.0, 0.6))
    right = ()
    chimney = False
    inside = "stalls"
    seed = 29


class Store(Cottage):
    length = 8.4
    width = 5.2
    storey = 2.3
    front = (("door", 4.2, 1.1),)
    back = (("window", 2.0, 0.5), ("window", 6.4, 0.5))
    right = ()
    chimney = False
    inside = "store"
    seed = 31


class Kennels(Cottage):
    """Low, with an open run beside the door."""
    length = 6.6
    width = 4.4
    storey = 1.95
    pitch = 45.0
    front = (("door", 1.3, 0.9), ("bay", 4.3, 2.4, 1.5))
    back = ()
    right = ()
    chimney = False
    inside = "bare"
    seed = 37


class Boathouse(Cottage):
    """Open at one gable, for a boat to be drawn in."""
    length = 7.6
    width = 6.0
    storey = 2.5
    front = (("door", 1.5, 0.95),)
    back = ()
    right = (("bay", 3.0, 3.4, 2.2),)
    chimney = False
    inside = "bare"
    seed = 41


class StoneHouse(Cottage):
    """A house of stone under slates: a priest's, a reeve's, a miller's."""
    walls = "stone"
    roof = "slate"
    floor = "flags"
    plinth = 0.19
    length = 8.0
    width = 5.6
    storey = 2.9
    pitch = 45.0
    eaves = 0.25
    front = (("door", 2.4, 1.0, 1.85), ("window", 5.6, 0.55, 0.9, 1.3))
    back = (("window", 2.0, 0.55, 0.9, 1.3), ("window", 6.0, 0.55, 0.9, 1.3))
    left = ()
    right = (("window", 2.8, 0.5, 0.9, 1.3),)
    seed = 51


class Chapel(StoneHouse):
    length = 12.0
    width = 6.4
    storey = 4.3
    pitch = 52.0
    front = (("window", 2.0, 0.55, 1.9, 1.5), ("window", 5.0, 0.55, 1.9, 1.5), ("window", 8.0, 0.55, 1.9, 1.5), ("door", 10.3, 1.2, 2.0))
    back = (("window", 1.7, 0.55, 1.9, 1.5), ("window", 4.6, 0.55, 1.9, 1.5), ("window", 7.5, 0.55, 1.9, 1.5), ("window", 10.4, 0.55, 1.9, 1.5))
    left = (("window", 3.2, 0.95, 2.2, 1.5),)
    right = ()
    chimney = False
    buttresses = True
    bellcote = True
    inside = "church"
    seed = 53


class Hall(StoneHouse):
    """A lord's hall: tall, long, a great door and a hearth."""
    length = 14.0
    width = 7.6
    storey = 4.0
    pitch = 48.0
    front = (("window", 2.0, 0.6, 1.6, 1.4), ("door", 5.0, 1.5, 2.2), ("window", 8.5, 0.6, 1.6, 1.4), ("window", 11.5, 0.6, 1.6, 1.4))
    back = (("window", 3.0, 0.6, 1.6, 1.4), ("window", 7.0, 0.6, 1.6, 1.4), ("window", 11.0, 0.6, 1.6, 1.4))
    right = (("window", 3.8, 0.8, 1.9, 1.5),)
    buttresses = True
    inside = "hall"
    seed = 57


class Smithy(StoneHouse):
    """Open to the yard under one wide arch, the forge against the chimney."""
    length = 7.6
    width = 5.6
    storey = 3.1
    pitch = 42.0
    front = (("arch", 2.7, 3.0, 1.5), ("window", 6.3, 0.5, 0.9, 1.3))
    back = (("door", 5.6, 1.0, 1.85),)
    right = ()
    floor = "earth"
    inside = "smithy"
    seed = 59


class Mill(StoneHouse):
    length = 7.2
    width = 6.0
    storey = 4.6
    pitch = 48.0
    front = (("door", 1.8, 1.0, 1.9), ("window", 5.0, 0.5, 1.0, 1.4))
    back = (("window", 3.6, 0.5, 1.0, 1.4),)
    right = ()
    chimney = False
    wheel = True
    inside = "store"
    seed = 61


class Tower(StoneHouse):
    """A watch tower: one door, arrow slits, battlements."""
    length = 7.0
    width = 7.0
    storey = 9.0
    pitch = 0.0
    roof = "flat"
    front = (("slit", 1.5, 0.14, 1.1, 5.2), ("door", 3.5, 1.1, 2.0), ("slit", 5.5, 0.14, 1.1, 5.2))
    back = (("slit", 2.2, 0.14, 1.1, 2.2), ("slit", 4.8, 0.14, 1.1, 5.6))
    left = (("slit", 3.5, 0.14, 1.1, 4.0),)
    right = (("slit", 2.2, 0.14, 1.1, 5.6), ("slit", 4.8, 0.14, 1.1, 2.2))
    chimney = False
    inside = "bare"
    seed = 67


class Gatehouse(Tower):
    """A way through under a tower, its gates hung on the outer arch."""
    length = 8.0
    width = 6.0
    storey = 6.6
    front = (("slit", 1.2, 0.14, 1.1, 3.4), ("gate", 4.0, 3.0, 2.6), ("slit", 6.8, 0.14, 1.1, 3.4))
    back = (("arch", 4.0, 3.0, 2.6),)
    left = ()
    right = ()
    seed = 71


class Keep(Tower):
    """A great tower: eleven metres square, three storeys of thick wall, the last place to fall."""
    length = 11.0
    width = 11.0
    storey = 14.0
    front = (("slit", 2.0, 0.14, 1.1, 5.6), ("door", 5.5, 1.3, 2.1), ("slit", 9.0, 0.14, 1.1, 5.6), ("slit", 5.5, 0.14, 1.1, 9.6))
    back = (("slit", 3.0, 0.14, 1.1, 3.0), ("slit", 8.0, 0.14, 1.1, 8.0))
    left = (("slit", 3.5, 0.14, 1.1, 5.0), ("slit", 7.5, 0.14, 1.1, 9.5))
    right = (("slit", 3.5, 0.14, 1.1, 9.5), ("slit", 7.5, 0.14, 1.1, 5.0))
    seed = 73


class AbbeyChurch(Chapel):
    """An abbey's church: a long aisleless nave, tall lancets, a bellcote over its west gable."""
    length = 22.0
    width = 8.4
    storey = 6.2
    front = (("window", 2.5, 0.6, 2.6, 1.8), ("window", 6.0, 0.6, 2.6, 1.8), ("window", 9.5, 0.6, 2.6, 1.8), ("window", 13.0, 0.6, 2.6, 1.8), ("door", 19.0, 1.5, 2.2))
    back = (("window", 2.5, 0.6, 2.6, 1.8), ("window", 6.0, 0.6, 2.6, 1.8), ("window", 9.5, 0.6, 2.6, 1.8), ("window", 13.0, 0.6, 2.6, 1.8), ("window", 16.5, 0.6, 2.6, 1.8), ("door", 20.0, 1.0, 1.9))
    left = (("window", 4.2, 1.1, 3.0, 1.8),)
    seed = 79


class Cave(StoneHouse):
    """A cave in a quarry's face: rough rock for walls, the hill over it, one mouth."""
    length = 10.0
    width = 8.0
    storey = 2.9
    plinth = 0.12
    pitch = 0.0
    roof = "rock"
    masonry = "rock"
    floor = "earth"
    front = (("arch", 5.0, 3.4, 2.1),)
    back = ()
    left = ()
    right = ()
    chimney = False
    inside = "bare"
    seed = 83


def burnt(plan):
    """The same building after a fire: its roof gone and whatever stood in it with it."""
    return type("Burnt" + plan.__name__, (plan,), {"burnt": True, "inside": "burnt", "seed": plan.seed + 100})


HOUSES = {"cottage": Cottage, "hovel": Hovel, "longhouse": Longhouse, "barn": Barn, "stables": Stables, "store": Store,
          "kennels": Kennels, "boathouse": Boathouse, "stone_house": StoneHouse, "chapel": Chapel, "hall": Hall, "smithy": Smithy,
          "mill": Mill, "tower": Tower, "gatehouse": Gatehouse}
HOUSES.update({"burnt_" + name: burnt(HOUSES[name]) for name in list(HOUSES)})
HOUSES.update({"keep": Keep, "abbey_church": AbbeyChurch, "cave": Cave})   # never burnt: no village has a ruin of these


def main(out_dir, names):
    os.makedirs(out_dir, exist_ok=True)
    sizes = {}
    for name, plan in HOUSES.items():   # each wall is told as it is built: from its left end as you face it from outside
        sizes[name] = {
            "length": plan.length, "width": plan.width, "height": plan.plinth + plan.storey, "burnt": plan.burnt,
            "stone": plan.walls == "stone", "thick": STONE if plan.walls == "stone" else WALL, "roofed": not plan.burnt, "chimney": plan.chimney,
            "openings": {side: [[o[0], o[1], o[2]] for o in getattr(plan, side)] for side in ("front", "back", "left", "right")},
        }
    with open(os.path.join(out_dir, "pieces.json"), "w", encoding="utf-8") as book:   # what a layout needs to know of each piece
        json.dump(sizes, book, indent="	")
    if names == ["sizes"]:
        return
    stuff = materials()
    for name in names or list(HOUSES):
        plan = HOUSES[name]()
        builder = Builder(stuff, plan.seed, weathering(plan))
        build(plan, builder)
        write(builder.objects(name), out_dir, name, smooth=("thatch",))


def write(made, out_dir, name, smooth=()):
    """Writes objects out as one piece of the world, <name>.gltf, and clears them away. smooth:
    the endings of the names of those to be shaded round."""
    bpy.ops.object.select_all(action="DESELECT")
    for obj in made:
        obj.select_set(True)
        for poly in (obj.data.polygons if obj.data else ()):
            poly.use_smooth = obj.name.endswith(tuple(smooth)) if smooth else False
    path = os.path.join(out_dir, name + ".gltf")
    for attempt in range(6):   # the shared pictures are rewritten each time, and a scanner may be holding one
        try:
            bpy.ops.export_scene.gltf(filepath=path, export_format="GLTF_SEPARATE", export_texture_dir="tex", use_selection=True, export_yup=True,
                                      export_animations=False, export_image_format="AUTO", export_vertex_color="ACTIVE")
            break
        except RuntimeError:
            if attempt == 5:
                raise
            time.sleep(1.5)
    print("FORGE wrote %s: %d faces" % (path, sum(len(o.data.polygons) for o in made if o.data)))
    for obj in made:
        bpy.data.objects.remove(obj)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    main(args[0] if args else os.path.join(ROOT, "assets", "world"), args[1].split(",") if len(args) > 1 else [])
