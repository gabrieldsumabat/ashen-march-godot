"""Makes the people who are someone: each trader's own body, with a face that moves. A trader is
a MakeHuman person of their own age and build, put on the game's joints as the fighting man is
(body.py), with teeth and a dark mouth behind them, and with shape keys the game works the face
by: blinks, brows, a mouth that opens, smiles and sets. Hair and beards are pieces of their own.
What they wear is forged on the fighting man's shape (wardrobe.py) and hides their body under it,
so only the head, neck and hands are ever their own.

The fighting men's haircuts, beards and brows are made here too ("man"): MakeHuman's hair as it
comes or cut by us, a shaven scalp, the MakeHuman community's hair and beards
(assets/makehuman_src/packs_more, see assets/CREDITS.md), all in a pale grey the game tints to
each man's own colour (ManLook), all taking the shapes of his face (body.FACES).

Run: blender --background --python forge/people.py -- <folder> [who,who ...]   (or a man's pieces by name: hair_bowl,beard_full)
Writes body_<who>.glb, hair_<who>.glb and beard_<who>.glb; for "man" every haircut, beard and brow (MAN_*).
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
# The fighting men's haircuts: piece -> (MakeHuman's hair, how we cut it).
MAN_HAIR = {
    "hair_short": ("short02", None),
    "hair_cropped": ("short04", None),
    "hair_curly": ("short01", None),
    "hair_balding": ("short02", "balding"),
}
SHAVEN = "hair_shaven"
# Their beards: piece -> (its cut, how full 0 to 1, how much of it is hair and not skin between).
MAN_BEARDS = {
    "beard_goatee": ("goatee", 0.6, 0.88),
}
MORE = os.path.join(os.path.dirname(body_forge.PACK), "packs_more")
# What the MakeHuman community made, worn as it comes: piece -> its folder in packs_more.
MAN_HAIR_MORE = {   # piece -> (its folder in packs_more, how we cut it)
    "hair_trim": ("hair01/hair/culturalibre_hair_02", None),
    "hair_messy": ("hair01/hair/cortu_short_messy_hair", None),
    "hair_parted": ("hair01/hair/toigo_blunt_bob", None),
    "hair_page": ("hair01/hair/toigo_curled_under_bob_with_bangs", None),
    "hair_bowl": ("hair01/hair/toigo_blunt_bob_with_bangs", "bowl"),
    "hair_long": ("hair01/hair/culturalibre_hair_01", None),
}
MAN_BEARDS_MORE = {
    "beard_full": "bodyparts06/clothes/grinsegold_full_beard",
    "beard_big": "bodyparts05/clothes/grinsegold_beard_sigmund_wip",
    "beard_long": "bodyparts05/clothes/rehmanpolanski_beard_viking",
    "beard_scruffy": "bodyparts06/clothes/elvs_scruffy_beard1",
    "beard_moustache": "bodyparts05/clothes/rehmanpolanski_moustache_viking",
}
# Their brows: piece -> MakeHuman's eyebrows.
MAN_BROWS = {"brows_plain": "eyebrow001", "brows_b": "eyebrow003", "brows_c": "eyebrow005", "brows_d": "eyebrow007",
             "brows_e": "eyebrow009", "brows_f": "eyebrow011"}
BROW_BELOW_CROWN = 0.085    # a fringe is cut level here, clear of the brows
PALE = (0.58, 0.58, 0.58)   # the grey the men's hair is made in, for the game to tint
FOLLOWS_LEAST = 0.0008      # a piece keeps a face's shape only if some point of it moves this far for it


def _rise(low, high, x):
    t = min(1.0, max(0.0, (x - low) / (high - low)))
    return t * t * (3.0 - 2.0 * t)


def toned(name, texture, rgb, even_wisps=False):
    """A material from a texture with its own colour taken out and this one put in: grey hair from
    brown, the light and dark of the strands kept. even_wisps: the half-clear wisps at the hair's
    edge take the hair's middling shade, where their own may be black or pale and shows as blots."""
    m = body_forge.textured(name, texture)
    image = next(n for n in m.node_tree.nodes if n.type == "TEX_IMAGE").image
    pixels = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    pixels = pixels.reshape(-1, 4)
    light = pixels[:, :3].mean(axis=1)
    seen = pixels[:, 3] > 0.3
    light = light / max(1e-6, float(light[seen].mean()) if seen.any() else float(light.mean()))
    light = 0.35 + 0.65 * light ** 1.5   # the strands' light and dark kept, and deepened: dark hair is not one flat black
    if even_wisps:
        there = np.clip(pixels[:, 3], 0.0, 1.0) ** 2
        light = there * light + (1.0 - there) * 0.9
        pixels[:, 3] = np.clip((pixels[:, 3] - 0.4) / 0.4, 0.0, 1.0)   # and the thinnest of them go: drawn solid they are blots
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


def beard(body, game, name, rgb, full, cut="full", cover=None, least=0.0, finer=0):
    """A beard grown from the skin of the jaw, the chin and the upper lip: that skin copied and
    stood off it, in hair, ragged at its edges. It moves with the face it grows on. full: 1 a
    full beard up the cheeks to the ears, less a cropped one, 0 no more than stubble. cut: "full",
    "goatee" (the lip and the chin, joined round the mouth) or "moustache" (the lip, drooping past
    the mouth's corners). cover: how much of it is hair (default by how full). finer: how many
    times the skin's faces are cut smaller before the beard's edge is cut, for a smoother edge."""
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
        if cut != "full":
            beside = 0.028 < abs(c.x) < 0.042 and c.y < front + 0.045   # down past the mouth's corners
            if cut == "moustache":
                return beside and c.z > lip_low - 0.012
            return (beside and c.z > lip_low - 0.02) or (abs(c.x) < 0.04 and c.z < lip_low and c.y < front + 0.05)
        back = (c.y - front) / (middle_y - front)   # 0 at the face's front, 1 at the ear
        line = lip_top - 0.018 + (0.075 * full) * max(0.0, back - 0.25)   # up the cheek toward the ear
        return c.z < line and (c.z > chin - 0.012 or back < 0.75)

    def stands(p):
        low = min(1.0, max(0.0, (lip_low - p.z) / 0.04))
        return 0.002 + (0.003 + 0.005 * full) * low

    if finer:
        made = cloth.shell(body, game, name, lambda region, c: region in ("head", "neck") and c.y < middle_y + 0.02 and c.z < nose + 0.02, stands, smooth=1)
        _finer(made, finer)
        cloth.cut(made, lambda c: not grows("head", c))
    else:
        made = cloth.shell(body, game, name, grows, stands, smooth=1)
    cloth.wrap_uv(made, 0.03)
    colour, normal = textures.hair_strands(name, rgb, cover if cover is not None else 0.5 + 0.38 * full)
    _feather(made, 3 + finer)
    cloth.dress(made, cloth.material("beard_cut", colour, normal, roughness=0.8))
    _follow_face(made, body, least)
    return made


def shaven(body, game, name, rgb):
    """A scalp shaved close: the skin of the skull copied and stood a hair's breadth off it, dark
    with stubble, from the brow's hairline round above the ears and down to the nape."""
    skull = cloth.points_of(body, game, ("head",))
    top = float(skull[:, 2].max())
    middle_y = float((skull[:, 1].min() + skull[:, 1].max()) / 2.0)

    def hairline(off):
        """How high hair begins, by how far round from straight ahead (radians)."""
        if off < 1.0:
            return top - 0.062
        if off < 1.45:
            return top - 0.062 - 0.036 * (off - 1.0) / 0.45
        if off < 1.85:
            return top - 0.098
        return top - 0.098 - 0.072 * min(1.0, (off - 1.85) / 0.25)

    def off_ahead(c):
        return abs(math.atan2(-(c.y - middle_y), c.x) - math.pi / 2)

    made = cloth.shell(body, game, name, lambda region, c: region == "head" and c.z > hairline(off_ahead(c)) - 0.02, lambda p: 0.0015, smooth=1)
    _finer(made, 1)
    cloth.wrap_uv(made, 0.03)
    colour, normal = textures.hair_strands(name, rgb, 0.97)
    _fade(made, lambda c: 1.0 - _rise(hairline(off_ahead(c)) - 0.012, hairline(off_ahead(c)) + 0.004, c.z))
    cloth.dress(made, cloth.material("hair_cut", colour, normal, roughness=0.85))
    _follow_face(made, body, FOLLOWS_LEAST)
    return made


def _finer(made, cuts):
    """Cuts every face of a surface into smaller ones, so an edge cut in it runs smoother."""
    bm = bmesh.new()
    bm.from_mesh(made.data)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    bm.to_mesh(made.data)
    bm.free()


def _fade(hair, gone):
    """Trims hair along a line and not along its faces. gone(point): how much of the hair there is
    cut away, 0 to 1. Faces wholly gone are taken out; across the rest it thins to nothing, so the
    cut's edge is the line's and the strands' own."""
    mesh = hair.data
    for _ in range(2):   # smaller faces where the line crosses, or the edge steps from point to point
        bm = bmesh.new()
        bm.from_mesh(mesh)
        crossing = [e for e in bm.edges if abs(gone(e.verts[0].co) - gone(e.verts[1].co)) > 0.1]
        if crossing:
            bmesh.ops.subdivide_edges(bm, edges=crossing, cuts=2)
        bm.to_mesh(mesh)
        bm.free()
    share = [min(1.0, max(0.0, gone(v.co))) for v in mesh.vertices]
    layer = mesh.color_attributes.get("Col") or mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    mesh.color_attributes.active_color = layer
    for loop in mesh.loops:
        layer.data[loop.index].color = (1.0, 1.0, 1.0, 1.0 - share[loop.vertex_index])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    doomed = [f for f in bm.faces if all(share[v.index] >= 0.999 for v in f.verts)]
    bmesh.ops.delete(bm, geom=doomed, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(mesh)
    bm.free()


def _trim(hair, cut, top, middle_y):
    """The cuts we make in MakeHuman's hair, to how hair was worn in the middle ages. "fringe": what
    hangs over the brow and eyes is cut level above the brows, the sides left to hang. "bowl": cut level all round, above the brows
    and the ears, as round a bowl. "balding": gone from the brow back over the crown, a horseshoe
    left round the sides and the back."""
    def off_ahead(c):
        return abs(math.atan2(-(c.y - middle_y), c.x) - math.pi / 2)

    brow = top - BROW_BELOW_CROWN
    if cut == "fringe":
        _fade(hair, lambda c: 1.0 - _rise(-0.012, 0.0, c.z - (brow - 0.3 * _rise(0.75, 1.05, off_ahead(c)))))
    elif cut == "bowl":
        _fade(hair, lambda c: 1.0 - _rise(-0.008, 0.0, c.z - (brow - 0.027 * _rise(0.5, 1.2, off_ahead(c)))))
    elif cut == "balding":
        _fade(hair, lambda c: _rise(0.0, 0.02, c.z - (top - 0.055 - 0.25 * (1.0 - _rise(1.0, 1.5, off_ahead(c))))))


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


def _follow_face(made, body, least=0.0):
    """Gives something grown from the skin the skin's own expressions: each of its points moves as
    the point of skin nearest it does. least: an expression none of its points moves this far for
    is left out."""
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
        moves = [block.data[j].co - blocks[0].data[j].co for j in near]
        if max(m.length for m in moves) < least:
            continue
        key = made.shape_key_add(name=block.name)   # which starts as a copy of the key before it
        for i, move in enumerate(moves):
            key.data[i].co = rest[i] + move
    if len(made.data.shape_keys.key_blocks) == 1:
        made.shape_key_clear()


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


def _community(name, folder, kind):
    """A hair part (fitted_man) for something in packs_more: its .mhclo and the picture its
    material names."""
    at = os.path.join(MORE, folder)
    mhclo = next(f for f in os.listdir(at) if f.endswith(".mhclo"))
    texture = None
    for line in open(os.path.join(at, next(f for f in os.listdir(at) if f.endswith(".mhmat")))):
        if line.strip().startswith("diffuseTexture"):
            texture = line.split(None, 1)[1].strip()
    return (name, os.path.join(at, mhclo), os.path.join(at, texture), kind)


def make_man_looks(out_dir, only=None):
    """The fighting men's haircuts, beards and brows, each a piece of its own in a pale grey, each
    taking the shapes of the face it is worn on. only: the pieces wanted (default all of them)."""
    cuts = [(name, "hair/%s/%s.mhclo" % (hair, hair), "hair/%s/%s_diffuse.png" % (hair, hair)) for name, (hair, _) in MAN_HAIR.items()]
    cuts += [_community(name, folder, "Hair") for name, (folder, _) in MAN_HAIR_MORE.items()]
    cuts += [_community(name, folder, "Clothes") for name, folder in MAN_BEARDS_MORE.items()]
    cuts += [(name, "eyebrows/%s/%s.mhclo" % (brows, brows), "eyebrows/%s/%s.png" % (brows, brows), "Eyebrows") for name, brows in MAN_BROWS.items()]
    cuts = [row for row in cuts if only is None or row[0] in only]
    game, body, _face, hair = body_forge.fitted_man(hair_parts=cuts, expressions=body_forge.FACES, split=set(body_forge.FACES))
    armature = game.build_armature(bpy)
    skull = cloth.points_of(body, game, ("head",))
    top = float(skull[:, 2].max())
    middle_y = float((skull[:, 1].min() + skull[:, 1].max()) / 2.0)
    pieces = []
    for part, texture, name in hair:
        part.data.materials.clear()
        part.data.materials.append(toned(name.split("_")[0] + "_cut", texture, PALE, even_wisps=name.startswith("hair_")))
        if name in MAN_HAIR or name in MAN_HAIR_MORE:
            _trim(part, (MAN_HAIR.get(name) or MAN_HAIR_MORE[name])[1], top, middle_y)
        part.name = part.data.name = name
        _follow_face(part, body, FOLLOWS_LEAST)
        pieces.append(part)
    if only is None or SHAVEN in only:
        pieces.append(shaven(body, game, SHAVEN, PALE))
    for name, (cut, full, cover) in MAN_BEARDS.items():
        if only is None or name in only:
            pieces.append(beard(body, game, name, PALE, full, cut, cover, FOLLOWS_LEAST, finer=1 if cut == "full" else 2))
    for piece in pieces:
        body_forge.skin_to_game(piece, armature)
        body_forge.export([piece], armature, os.path.join(out_dir, piece.name + ".glb"))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    only = set(",".join(args[1:]).split(",")) - {""}
    for who in PEOPLE:
        if not only or who in only:
            make(who, args[0])
    pieces = {name for name in only if name.split("_")[0] in ("hair", "beard", "brows")} - {"hair_" + who for who in PEOPLE} - {"beard_" + who for who in PEOPLE}
    if not only or "man" in only or pieces:
        make_man_looks(args[0], None if not only or "man" in only else pieces)
