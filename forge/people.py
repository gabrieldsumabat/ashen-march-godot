"""Makes the people who are someone: each trader's own body, with a face that moves. A trader is
a MakeHuman person of their own age and build, put on the game's joints as the fighting man is
(body.py), with teeth and a dark mouth behind them, and with shape keys the game works the face
by: blinks, brows, a mouth that opens, smiles and sets. Hair and beards are pieces of their own.
What they wear is forged on the fighting man's shape (wardrobe.py) and hides their body under it,
so only the head, neck and hands are ever their own.

Run: blender --background --python forge/people.py -- <folder> [who,who ...]
Writes body_<who>.glb, hair_<who>.glb and beard_<who>.glb. "man" is the fighting man's beard.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import bmesh
import bpy
import numpy as np
from mathutils import Vector, kdtree

import body as body_forge
from lib import cloth, textures

# What a face can do: the shape key's name -> the MakeHuman expression units it is made of.
EXPRESSIONS = {
    "blink_l": ["eye-left-closure"], "blink_r": ["eye-right-closure"],
    "squint": ["eye-left-slit", "eye-right-slit"],
    "brow_up_l": ["eyebrows-left-up"], "brow_up_r": ["eyebrows-right-up"],
    "brow_down": ["eyebrows-left-down", "eyebrows-right-down"],
    "brow_inner": ["eyebrows-left-inner-up", "eyebrows-right-inner-up"],
    "mouth_open": ["mouth-open"], "smile": ["mouth-corner-puller"], "frown": ["mouth-depression"],
    "thin": ["mouth-compression"],
}
MOUTH = [
    ("Teeth", "teeth/teeth_base/teeth_base.mhclo", "teeth/teeth_base/teeth.png", "teeth"),
    ("Tongue", "tongue/tongue01/tongue01.mhclo", "tongue/tongue01/tongue01_diffuse.png", "tongue"),
]
CAUCASIAN = {"asian": 0.0, "caucasian": 1.0, "african": 0.0}


def _person(gender, age, muscle, weight, skin, eyes, brows="eyebrow001", hair=None, hair_rgb=None, tonsure=False, beard=None, neck_root=None):
    """gender: 0 a woman, 1 a man. age: 0.5 is twenty-five, 0.75 near sixty. hair: a MakeHuman
    hair, toned hair_rgb. beard: how full, 0 to 1 (None: clean shaven). neck_root: the height above
    which the skin between the shoulders is the neck's and shows (body.NECK_ROOT): higher for a
    thick neck, whose skin would else stand out through a collar cut for the fighting man."""
    return {"macros": {"gender": gender, "age": age, "muscle": muscle, "weight": weight, "proportions": 0.55, "height": 0.5,
                       "cupsize": 0.4, "firmness": 0.4, "race": CAUCASIAN},
            "skin": "skins/%s_diffuse.png" % skin, "eyes": "eyes/materials/%s_eye.png" % eyes,
            "brows": "eyebrows/%s/%s" % (brows, brows), "hair": hair, "hair_rgb": hair_rgb, "tonsure": tonsure, "beard": beard, "neck_root": neck_root}


PEOPLE = {
    "maud": _person(0.0, 0.8, 0.4, 0.62, "old_caucasian_female/old_lightskinned_female", "blue", brows="eyebrow003"),
    "ysolde": _person(0.0, 0.55, 0.5, 0.45, "young_caucasian_female/young_lightskinned_female", "green", brows="eyebrow005"),
    "osric": _person(1.0, 0.6, 0.92, 0.7, "middleage_caucasian_male/middleage_lightskinned_male", "brown",
                     hair="short02", hair_rgb=(0.17, 0.12, 0.085), beard=1.0, neck_root=1.51),
    "anselm": _person(1.0, 0.86, 0.3, 0.4, "old_caucasian_male/old_lightskinned_male", "grey",
                      hair="short02", hair_rgb=(0.42, 0.38, 0.33), tonsure=True),
    "brand": _person(1.0, 0.74, 0.72, 0.55, "old_caucasian_male/old_lightskinned_male", "ice",
                     hair="short03", hair_rgb=(0.5, 0.49, 0.47), beard=0.35),
}
MAN_BEARD_RGB = (0.3, 0.21, 0.14)


def toned(name, texture, rgb):
    """A material from a texture with its own colour taken out and this one put in: grey hair from
    brown, the light and dark of the strands kept."""
    m = body_forge.textured(name, texture)
    image = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image
    pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(-1, 4)
    light = pixels[:, :3].mean(axis=1)
    seen = pixels[:, 3] > 0.3
    light = light / max(1e-6, float(light[seen].mean()) if seen.any() else float(light.mean()))
    light = 0.35 + 0.65 * light ** 1.5   # the strands' light and dark kept, and deepened: dark hair is not one flat black
    pixels[:, :3] = np.clip(light[:, None] * np.array(rgb, dtype=np.float32)[None, :] * 1.25, 0.0, 1.0)
    made = bpy.data.images.new(name + "_toned", image.size[0], image.size[1], alpha=True)
    made.pixels.foreach_set(pixels.ravel())
    made.pack()
    next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image = made
    return m


def mouth_dark(teeth):
    """Something dark behind the teeth, so an open mouth is a mouth and not a hole through the head."""
    points = np.array([v.co for v in teeth.data.vertices])
    low, high = points.min(axis=0), points.max(axis=0)
    middle = (low + high) / 2.0
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=1.0)
    size = Vector(((high[0] - low[0]) * 0.46, (high[1] - low[1]) * 0.62, (high[2] - low[2]) * 0.8))
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector((middle[0], middle[1] + (high[1] - low[1]) * 0.22, middle[2])), verts=bm.verts)
    mesh = bpy.data.meshes.new("mouth")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("mouth", mesh)
    bpy.context.scene.collection.objects.link(obj)
    cloth.rigid(obj, "Head")
    dark = bpy.data.materials.new("mouth_dark")
    dark.use_nodes = True
    dark.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.03, 0.012, 0.012, 1.0)
    dark.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1.0
    obj.data.materials.append(dark)
    return obj


def tonsured(hair, body, game):
    """Shaves the crown: a monk's ring of hair is left."""
    skull = cloth.points_of(body, game, ("head",))
    top = float(skull[:, 2].max())
    middle_y = float((skull[:, 1].min() + skull[:, 1].max()) / 2.0)
    cloth.cut(hair, lambda c: c.z > top - 0.05 and math.hypot(c.x, c.y - middle_y - 0.01) < 0.085)


def beard(body, game, name, rgb, full):
    """A beard grown from the skin of the jaw, the chin and the upper lip: that skin copied and
    stood off it, in hair, ragged at its edges. It moves with the face it grows on. full: 1 a
    full beard up the cheeks to the ears, less a cropped one."""
    skull = cloth.points_of(body, game, ("head",))
    top = float(skull[:, 2].max())
    front = float(skull[:, 1].min())
    middle_y = float((skull[:, 1].min() + skull[:, 1].max()) / 2.0)
    nose, lip_top, lip_low, chin = top - 0.158, top - 0.171, top - 0.192, top - 0.222

    def grows(region, c):
        if region not in ("head", "neck") or c.y > middle_y + 0.005 or c.z < chin - 0.035:
            return False
        if abs(c.x) < 0.03 and lip_low < c.z < lip_top:
            return False   # the lips
        if c.z > lip_top:   # the moustache, under the nose only
            return abs(c.x) < 0.036 and c.z < nose and c.y < front + 0.03
        back = (c.y - front) / (middle_y - front)   # 0 at the face's front, 1 at the ear
        line = lip_top - 0.018 + (0.075 * full) * max(0.0, back - 0.25)   # up the cheek toward the ear
        return c.z < line and (c.z > chin - 0.012 or back < 0.75)

    def stands(p):
        low = min(1.0, max(0.0, (lip_low - p.z) / 0.04))
        return 0.002 + (0.003 + 0.005 * full) * low

    made = cloth.shell(body, game, name, grows, stands, smooth=1)
    cloth.wrap_uv(made, 0.03)
    colour, normal = textures.hair_strands(name, rgb, 0.5 + 0.38 * full)
    _feather(made)
    cloth.dress(made, cloth.material("beard_cut", colour, normal, roughness=0.8))
    _follow_face(made, body)
    return made


def _feather(made, rings=3):
    """Thins hair toward the edge of where it grows: each point's alpha is how many faces in from
    the edge it is, so the cut-out strands grow sparse there and the beard has no outline."""
    bm = bmesh.new()
    bm.from_mesh(made.data)
    depth = {v.index: (0 if v.is_boundary else rings) for v in bm.verts}
    for _ in range(rings):
        for e in bm.edges:
            a, b = e.verts[0].index, e.verts[1].index
            depth[a] = min(depth[a], depth[b] + 1)
            depth[b] = min(depth[b], depth[a] + 1)
    bm.free()
    layer = made.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    made.data.color_attributes.active_color = layer
    for loop in made.data.loops:
        share = depth[loop.vertex_index] / rings
        layer.data[loop.index].color = (1.0, 1.0, 1.0, 0.25 + 0.75 * share)


def _follow_face(made, body):
    """Gives something grown from the skin the skin's own expressions: each of its points moves as
    the point of skin nearest it does."""
    if not body.data.shape_keys:
        return
    blocks = body.data.shape_keys.key_blocks
    tree = kdtree.KDTree(len(body.data.vertices))
    for v in body.data.vertices:
        tree.insert(v.co, v.index)
    tree.balance()
    near = [tree.find(v.co)[1] for v in made.data.vertices]
    if made.data.shape_keys:
        made.shape_key_clear()
    made.shape_key_add(name="Basis")
    rest = [v.co.copy() for v in made.data.vertices]
    for block in blocks[1:]:
        key = made.shape_key_add(name=block.name)   # which starts as a copy of the key before it
        for i, j in enumerate(near):
            key.data[i].co = rest[i] + block.data[j].co - blocks[0].data[j].co


def make(who, out_dir):
    p = PEOPLE[who]
    face = [("Eyes", "eyes/low-poly/low-poly.mhclo", p["eyes"], "eye"),
            ("Eyebrows", p["brows"] + ".mhclo", p["brows"] + ".png", "brows_cut"),
            ("Eyelashes", "eyelashes/eyelashes01/eyelashes01.mhclo", "eyelashes/eyelashes01/eyelashes01.png", "lashes_cut")] + MOUTH
    hair = [("hair_" + who, "hair/%s/%s.mhclo" % (p["hair"], p["hair"]), "hair/%s/%s_diffuse.png" % (p["hair"], p["hair"]))] if p["hair"] else []
    usual = body_forge.NECK_ROOT
    body_forge.NECK_ROOT = p["neck_root"] or usual
    game, body, face, hair = body_forge.fitted_man(p["macros"], p["skin"], face, hair, EXPRESSIONS)
    body_forge.NECK_ROOT = usual
    armature = game.build_armature(bpy)
    pieces = []
    for part, texture, name in hair:
        part.data.materials.clear()
        part.data.materials.append(toned("hair_cut", texture, p["hair_rgb"]))
        if p["tonsure"]:
            tonsured(part, body, game)
        part.name = part.data.name = name
        pieces.append(part)
    if p["beard"] is not None:
        pieces.append(beard(body, game, "beard_" + who, p["hair_rgb"], p["beard"]))
    teeth = next(part for part, _, name in face if name == "teeth")
    dark = mouth_dark(teeth)
    bpy.ops.object.select_all(action="DESELECT")
    for part, _, _ in face:
        part.select_set(True)
    dark.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = body.data.name = "Body"
    print("FORGE %s: %d vertices, %d faces, %d expressions" % (who, len(body.data.vertices), len(body.data.polygons), len(body.data.shape_keys.key_blocks) - 1))
    for piece in [body] + pieces:
        body_forge.skin_to_game(piece, armature)
    body_forge.export([body], armature, os.path.join(out_dir, "body_%s.glb" % who))
    for piece in pieces:
        body_forge.export([piece], armature, os.path.join(out_dir, piece.name + ".glb"))


def make_man_beard(out_dir):
    """The fighting man's beard, for the men who wear one."""
    game, body, _face, _hair = body_forge.fitted_man()
    armature = game.build_armature(bpy)
    made = beard(body, game, "beard_man", MAN_BEARD_RGB, 0.8)
    body_forge.skin_to_game(made, armature)
    body_forge.export([made], armature, os.path.join(out_dir, "beard_man.glb"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    only = set(",".join(args[1:]).split(",")) - {""}
    for who in PEOPLE:
        if not only or who in only:
            make(who, args[0])
    if not only or "man" in only:
        make_man_beard(args[0])
