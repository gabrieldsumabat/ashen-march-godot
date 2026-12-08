"""Makes the game's naked body: a MakeHuman man reshaped onto the game's joints, skinned to the
game's bone names, with his skin, eyes and lashes, each face marked with its body region,
and with the faces he may have as shape keys (FACES). The other skins and eyes he may have are
written beside him. His hair and brows are pieces of their own (people.py), so a helm can take
his hair's place and each man has his own.

Run: blender --background --python forge/body.py -- <folder for body.glb>
Reads MakeHuman's system assets from assets/makehuman_src/pack (see assets/CREDITS.md).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import addon_utils
import bmesh
import bpy
import numpy as np
from mathutils import Vector

from lib import fit
from lib.rig import GameRig

MPFB = "bl_ext.blender_org.mpfb"
PACK = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "makehuman_src", "pack")

# The man: MakeHuman's macro sliders, 0 to 1.
MAN = {
    "gender": 1.0, "age": 0.55, "muscle": 0.68, "weight": 0.5, "proportions": 0.6, "height": 0.5,
    "cupsize": 0.5, "firmness": 0.5,
    "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
}
HEAD_SCALE = 1.0
SKIN = "skins/middleage_caucasian_male/middleage_lightskinned_male_diffuse.png"
# Parts of the head that belong to the body: (asset type, mhclo, texture, material name). His
# brows are pieces of their own, as his hair is (people.py MAN_BROWS).
# A material named *_cut is drawn with its texture's alpha cut out (WornMesh).
FACE = [
    ("Eyes", "eyes/low-poly/low-poly.mhclo", "eyes/materials/grey_eye.png", "eye"),
    ("Eyelashes", "eyelashes/eyelashes01/eyelashes01.mhclo", "eyelashes/eyelashes01/eyelashes01.png", "lashes_cut"),
]
HAIR = []   # the fighting man's haircuts are pieces of their own (people.py)
# The faces a fighting man may have, each the plain one reshaped: name -> {MakeHuman target: how
# far}. "?" stands for both sides (l and r). Each is written as two shape keys: "face_<name>", what
# shows in the opening of a hood, and "jaw_<name>", the cheeks and jaw round it, which the game
# leaves at rest under anything that closes round the jaw. The skull never changes: every haircut
# and helm fits every face.
FACES = {
    "broad": {"head/head-square": 0.6, "chin/chin-width-incr": 0.6, "chin/chin-bones-incr": 0.6, "nose/nose-width2-incr": 0.6,
              "nose/nose-width3-incr": 0.6, "cheek/?-cheek-volume-incr": 0.35, "mouth/mouth-scale-horiz-incr": 0.5,
              "eyebrows/eyebrows-trans-down": 0.3},
    "gaunt": {"cheek/?-cheek-volume-decr": 1.0, "cheek/?-cheek-bones-incr": 0.9, "cheek/?-cheek-inner-decr": 0.7, "head/head-fat-decr": 0.8,
              "chin/chin-triangle": 0.5, "nose/nose-hump-incr": 0.6, "nose/nose-width2-decr": 0.4, "eyes/?-eye-bag-incr": 0.6,
              "mouth/mouth-upperlip-volume-decr": 0.6, "mouth/mouth-lowerlip-volume-decr": 0.5},
    "hawk": {"nose/nose-curve-convex": 0.7, "nose/nose-hump-incr": 0.5, "nose/nose-scale-vert-incr": 0.35, "nose/nose-point-down": 0.5,
             "nose/nose-scale-depth-incr": 0.35, "eyebrows/eyebrows-trans-down": 0.7, "chin/chin-prominent-incr": 0.6,
             "mouth/mouth-scale-horiz-decr": 0.4, "cheek/?-cheek-bones-incr": 0.4},
    "round": {"head/head-round": 0.9, "head/head-fat-incr": 0.45, "cheek/?-cheek-volume-incr": 0.6, "nose/nose-point-up": 0.7,
              "nose/nose-scale-vert-decr": 0.5, "nose/nose-volume-incr": 0.6, "chin/chin-height-decr": 0.5, "neck/neck-double-incr": 0.4,
              "mouth/mouth-lowerlip-volume-incr": 0.4},
    "long": {"head/head-oval": 0.8, "chin/chin-height-incr": 0.6, "nose/nose-scale-vert-incr": 0.7, "mouth/mouth-upperlip-height-incr": 0.6,
             "cheek/?-cheek-volume-decr": 0.35, "mouth/mouth-scale-horiz-decr": 0.3, "nose/nose-width2-decr": 0.3},
    "heavy": {"eyebrows/eyebrows-trans-forward": 0.45, "eyebrows/eyebrows-trans-down": 0.5, "chin/chin-prognathism-incr": 0.8,
              "chin/chin-jaw-drop-incr": 0.7, "chin/chin-bones-incr": 0.5, "nose/nose-width1-incr": 0.7, "nose/nose-flaring-incr": 0.7,
              "eyes/?-eye-scale-decr": 0.5, "mouth/mouth-scale-horiz-incr": 0.6, "mouth/mouth-lowerlip-volume-incr": 0.6},
    "young": {"head/head-age-decr": 0.6, "nose/nose-volume-decr": 0.6, "nose/nose-curve-concave": 0.6, "nose/nose-point-up": 0.4,
              "eyes/?-eye-scale-incr": 0.4, "chin/chin-bones-decr": 0.7, "chin/chin-width-decr": 0.4, "mouth/mouth-upperlip-volume-incr": 0.5,
              "mouth/mouth-lowerlip-volume-incr": 0.5},
    "worn": {"head/head-age-incr": 0.8, "eyes/?-eye-bag-incr": 1.0, "mouth/mouth-angles-down": 0.8, "mouth/mouth-laugh-lines-in": 0.8,
             "nose/nose-volume-incr": 0.6, "nose/nose-point-down": 0.5, "cheek/?-cheek-trans-down": 0.7, "ears/?-ear-scale-incr": 0.6,
             "mouth/mouth-upperlip-volume-decr": 0.7, "mouth/mouth-lowerlip-volume-decr": 0.6},
    "broken": {"nose/nose-trans-in": 0.9, "nose/nose-hump-incr": 1.0, "nose/nose-compression-compress": 0.6, "nose/nose-width1-incr": 0.6,
               "chin/chin-cleft-incr": 0.9, "cheek/l-cheek-bones-incr": 0.6, "eyes/r-eye-eyefold-down": 0.6, "mouth/mouth-angles-down": 0.3,
               "chin/chin-width-incr": 0.4},
    "sharp": {"head/head-invertedtriangular": 0.8, "chin/chin-width-decr": 0.8, "chin/chin-prominent-incr": 0.5,
              "nose/nose-point-width-decr": 0.7, "nose/nose-width2-decr": 0.6, "nose/nose-scale-depth-incr": 0.4,
              "cheek/?-cheek-bones-incr": 0.7, "eyes/?-eye-corner2-up": 0.5, "mouth/mouth-cupidsbow-incr": 0.5},
}
# The skins and eyes a fighting man may have, beside those in body.glb: written as pictures of
# their own (skins/skin_<name>.png, eyes/eye_<name>.png) for the game to put on him (ManSkin).
SKINS = {"young": "skins/young_caucasian_male/young_lightskinned_male_diffuse.png",
         "fair": "skins/young_caucasian_male2/young_lightskinned_male_diffuse2.png",
         "old": "skins/old_caucasian_male/old_lightskinned_male_diffuse.png"}
EYES = ["brown", "blue", "green", "ice"]
NECK_ROOT = 1.465     # above this, between the shoulders, the skin is the neck's
REGION_SLOTS = 16.0   # the body's second UV holds (region + 0.5) / REGION_SLOTS in u
MOVES = {}            # object name -> {expression: how far each of its points moves for it} (refit, add_faces)
HEAD = {}             # the head's measure, for splitting a face into what a hood shows and the rest (fitted_man)
CHIN_BELOW_CROWN = 0.222
HOOD_OPENING = 0.8    # radians either side of straight ahead that a hood leaves bare (wardrobe.py)


def make_human(macros=None):
    from bl_ext.blender_org.mpfb.services.humanservice import HumanService
    body = HumanService.create_human(macro_detail_dict=macros or MAN)
    bpy.context.view_layer.objects.active = body
    body.shape_key_add(name="mix", from_mix=True)
    for key in list(body.data.shape_keys.key_blocks):
        if key.name != "mix":
            body.shape_key_remove(key)
    body.shape_key_remove(body.data.shape_keys.key_blocks["mix"])
    rig = HumanService.add_builtin_rig(body, "game_engine")
    return body, rig


def add_part(body, asset_type, mhclo):
    from bl_ext.blender_org.mpfb.services.humanservice import HumanService
    part = HumanService.add_mhclo_asset(os.path.join(PACK, mhclo), body, asset_type=asset_type, subdiv_levels=0,
                                        material_type="MAKESKIN")
    for m in list(part.modifiers):
        part.modifiers.remove(m)
    return part


def textured(name, texture):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes["Principled BSDF"]
    image = m.node_tree.nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(os.path.join(PACK, texture))
    m.node_tree.links.new(image.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.6
    return m


def read_weights(obj, bone_names):
    """{bone: per-vertex weight}, each vertex's weights summing to 1 (unweighted ones go to the head)."""
    index_to_name = {g.index: g.name for g in obj.vertex_groups if g.name in bone_names}
    n = len(obj.data.vertices)
    weights = {name: np.zeros(n) for name in bone_names}
    for v in obj.data.vertices:
        for g in v.groups:
            name = index_to_name.get(g.group)
            if name:
                weights[name][v.index] = g.weight
    total = sum(weights.values())
    weights["head"][total < 1e-6] = 1.0
    total = sum(weights.values())
    return {name: w / total for name, w in weights.items()}


def write_weights(obj, weights):
    """Replaces the object's vertex groups with these weights, under the game's bone names."""
    obj.vertex_groups.clear()
    for bone, w in weights.items():
        used = np.nonzero(w > 1e-4)[0]
        if len(used) == 0:
            continue
        group = obj.vertex_groups.new(name=fit.game_name(bone))
        for index in used:
            group.add([int(index)], float(w[index]), "REPLACE")


def refit(obj, bone_names, transforms, faces=None):
    """Moves a MakeHuman-fitted mesh onto the game's joints. Returns its weights and new points.
    faces: {expression: the mesh's points with that face made}, turned here into how far each
    point moves for it once on the game's joints (kept in obj["faces"] for add_faces)."""
    weights = read_weights(obj, bone_names)
    points = np.array([obj.matrix_world @ v.co for v in obj.data.vertices])
    moved = fit.skin(points, weights, transforms)
    MOVES[obj.name] = {name: fit.skin(there, weights, transforms) - moved for name, there in (faces or {}).items()}
    for v, p in zip(obj.data.vertices, moved):
        v.co = p
    obj.matrix_world.identity()
    return weights, moved


def face_points(body, parts, expressions):
    """{object name: {expression: its world points with that face made}} for the body and the parts
    fitted to it. parts: [(object, its .mhclo)]. expressions: {name: [MakeHuman expression units]}
    or {name: {"group/target": weight}} for a shape of the face (MPFB's targets; "?" is l and r)."""
    from bl_ext.blender_org.mpfb.services.clothesservice import ClothesService
    from bl_ext.blender_org.mpfb.services.targetservice import TargetService
    import bl_ext.blender_org.mpfb as mpfb
    targets_in = os.path.join(os.path.dirname(mpfb.__file__), "data", "targets")
    units_in = os.path.join(targets_in, "expression", "units", "caucasian")

    def loaded(made_of):
        if not isinstance(made_of, dict):
            return [TargetService.load_target(body, os.path.join(units_in, unit + ".target.gz"), weight=1.0, name="face_" + unit) for unit in made_of]
        keys = []
        for target, weight in made_of.items():
            for one in ([target.replace("?", "l"), target.replace("?", "r")] if "?" in target else [target]):
                keys.append(TargetService.load_target(body, os.path.join(targets_in, one + ".target.gz"), weight=weight, name="face_" + one.split("/")[1]))
        return keys

    from bl_ext.blender_org.mpfb.entities.clothes.mhclo import Mhclo
    out = {obj.name: {} for obj in [body] + [part for part, _ in parts]}
    fits = []
    for part, path in parts:
        fitting = Mhclo()
        fitting.load(path)
        fitting.clothes = part
        fits.append((part, fitting))

    def mixed():
        key = body.shape_key_add(name="read", from_mix=True)
        points = np.array([body.matrix_world @ p.co for p in key.data])
        body.shape_key_remove(key)
        return points

    rest = [v.co.copy() for v in body.data.vertices]

    def clean():
        """The face at rest again: taking a shape key off can leave what it did in the mesh."""
        if body.data.shape_keys:
            body.shape_key_clear()
        for v, p in zip(body.data.vertices, rest):
            v.co = p

    for name, units in expressions.items():
        loaded(units)
        out[body.name][name] = mixed()
        for part, fitting in fits:
            ClothesService.fit_clothes_to_human(part, body, fitting, set_parent=False)
            out[part.name][name] = np.array([part.matrix_world @ v.co for v in part.data.vertices])
        clean()
    for part, fitting in fits:
        ClothesService.fit_clothes_to_human(part, body, fitting, set_parent=False)
    return out


def _rise(low, high, x):
    t = np.clip((x - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def face_and_jaw(points):
    """How much of a face's shape each point takes as (in a hood's opening, round it): nothing on
    the skull, behind the ears or down the neck, so hair, helms and collars fit every face."""
    top, chin = HEAD["top"], HEAD["top"] - CHIN_BELOW_CROWN
    off = np.abs(np.arctan2(-(points[:, 1] - HEAD["middle_y"]), points[:, 0]) - np.pi / 2)
    z = points[:, 2]
    moves = (1.0 - _rise(top - 0.09, top - 0.07, z)) * (1.0 - _rise(1.3, 1.75, off)) * _rise(chin - 0.04, chin - 0.015, z)
    shown = (1.0 - _rise(HOOD_OPENING - 0.18, HOOD_OPENING, off)) * _rise(chin - 0.012, chin + 0.004, z)
    return moves * shown, moves * (1.0 - shown)


def add_faces(obj, kept=None, split=()):
    """Gives a refitted mesh its expressions as shape keys. kept: the indexes of the points it
    still has, if some were deleted since. split: the names that are shapes of the face (FACES),
    each written as "face_<name>" and "jaw_<name>"."""
    moves = MOVES.get(obj.name, {})
    if not moves:
        return
    obj.shape_key_add(name="Basis")
    rest = np.array([v.co for v in obj.data.vertices])
    shown, round_it = face_and_jaw(rest) if split else (None, None)
    for name, move in moves.items():
        if kept is not None:
            move = move[kept]
        parts = [("face_" + name, move * shown[:, None]), ("jaw_" + name, move * round_it[:, None])] if name in split else [(name, move)]
        for called, part in parts:
            key = obj.shape_key_add(name=called)   # which starts as a copy of the key before it, not of the rest
            key.data.foreach_set("co", (rest + part).astype(np.float32).ravel())


def helper_vertices(body):
    groups = {g.name: g.index for g in body.vertex_groups}
    helpers = {groups["HelperGeometry"], groups["JointCubes"]}
    return [v.index for v in body.data.vertices if {g.group for g in v.groups} & helpers]


def delete_vertices(obj, indices):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in indices], context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()


def mark_regions(body, weights, game, at):
    """Writes each face's region number into the second UV (the same for all its corners). at: the
    vertices' rest positions. The root of the neck counts as neck whatever bone moves it, so that
    the skin left showing inside a collar ends below the collar's edge and not raggedly in it."""
    order = game.regions["order"]
    region_of = {bone: order.index(region) for bone, region in game.regions["of_bone"].items()}
    per_region = np.zeros((len(order), len(body.data.vertices)))
    for bone, w in weights.items():
        region = region_of.get(fit.game_name(bone))
        if region is not None:
            per_region[region] += w
    layer = body.data.uv_layers.new(name="region", do_init=False)
    for poly in body.data.polygons:
        region = int(np.argmax(per_region[:, list(poly.vertices)].sum(axis=1)))
        centre = at[list(poly.vertices)].mean(axis=0)
        if order[region] == "torso" and centre[2] > NECK_ROOT and abs(centre[0]) < 0.1:
            region = order.index("neck")
        for loop in poly.loop_indices:
            layer.data[loop].uv = ((region + 0.5) / REGION_SLOTS, 0.5)


def skin_to_game(obj, armature):
    obj.parent = armature
    obj.modifiers.new("Armature", "ARMATURE").object = armature


def export(objects, armature, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    armature.select_set(True)
    options = dict(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                   export_animations=False, export_all_influences=False)
    # vertex colours carry a piece's baked shadow and dirt (cloth.shade). The file may be held for a
    # moment by whatever last read it (the game, a virus scanner): wait and try again.
    import time
    for attempt in range(8):
        try:
            bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", export_all_vertex_colors=False, **options)
            break
        except RuntimeError:
            if attempt == 7:
                raise
            time.sleep(3)
    print("FORGE wrote", path)


def fitted_man(macros=None, skin=SKIN, face_parts=FACE, hair_parts=HAIR, expressions=None, split=()):
    """The man on the game's joints, before anything is joined or written: the game rig, his body
    (skinned, regions marked, helpers gone), the parts of his face, and his hair. With no words
    said he is the man everyone wears their kit on; a trader is someone of their own (people.py),
    with expressions: {name: [MakeHuman units]} left on body and face as shape keys. split: the
    expressions that are shapes of the face (add_faces)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable(MPFB, default_set=True)
    MOVES.clear()
    game = GameRig()
    body, mh_rig = make_human(macros)
    face = [(add_part(body, kind, mhclo), texture, name) for kind, mhclo, texture, name in face_parts]
    hair = [(add_part(body, row[3] if len(row) > 3 else "Hair", row[1]), row[2], row[0]) for row in hair_parts]   # (name, mhclo, texture[, asset type])
    faces = face_points(body, [(part, os.path.join(PACK, row[1])) for (part, _, _), row in zip(face, face_parts)], expressions) if expressions else {}

    mh_bones = [(b.name, b.parent.name if b.parent else None,
                 mh_rig.matrix_world @ b.head_local, mh_rig.matrix_world @ b.tail_local) for b in mh_rig.data.bones]
    bone_names = [b[0] for b in mh_bones]
    transforms = fit.bone_transforms(mh_bones, game, HEAD_SCALE)

    doomed = helper_vertices(body)
    for m in list(body.modifiers):
        body.modifiers.remove(m)
    weights, moved = refit(body, bone_names, transforms, faces.get(body.name))
    skull = moved[weights["head"] > 0.5]
    HEAD.update(top=float(skull[:, 2].max()), middle_y=float((skull[:, 1].min() + skull[:, 1].max()) / 2.0))
    fit.respread_torso(moved[:, 2], weights, game)
    write_weights(body, weights)
    body.data.materials.clear()
    body.data.materials.append(textured("skin", skin))
    mark_regions(body, weights, game, moved)
    gone = set(doomed)
    kept = [i for i in range(len(body.data.vertices)) if i not in gone]
    delete_vertices(body, doomed)
    add_faces(body, kept, split)

    for part, texture, name in face + hair:
        part.parent = None
        part_weights, _ = refit(part, bone_names, transforms, faces.get(part.name))
        write_weights(part, part_weights)
        add_faces(part, None, split)
        part.data.materials.clear()
        part.data.materials.append(textured("hair_cut" if name.startswith("hair_") else name, texture))
    bpy.data.objects.remove(mh_rig)
    return game, body, face, hair


def write_skins(out_dir):
    import shutil
    for folder, files in (("skins", {"skin_" + name: path for name, path in SKINS.items()}),
                          ("eyes", {"eye_" + name: "eyes/materials/%s_eye.png" % name for name in EYES})):
        os.makedirs(os.path.join(out_dir, folder), exist_ok=True)
        for name, path in files.items():
            shutil.copyfile(os.path.join(PACK, path), os.path.join(out_dir, folder, name + ".png"))


def main(out_dir):
    game, body, face, hair = fitted_man(expressions=FACES, split=set(FACES))
    write_skins(out_dir)
    bpy.ops.object.select_all(action="DESELECT")
    for part, _, _ in face:
        part.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = body.data.name = "Body"

    armature = game.build_armature(bpy)
    skin_to_game(body, armature)
    low = min(v.co.z for v in body.data.vertices)
    high = max(v.co.z for v in body.data.vertices)
    print("FORGE body %d vertices, %d faces, feet at %.3f, crown at %.3f" % (len(body.data.vertices), len(body.data.polygons), low, high))
    export([body], armature, os.path.join(out_dir, "body.glb"))
    for part, _, name in hair:
        part.name = part.data.name = name
        skin_to_game(part, armature)
        export([part], armature, os.path.join(out_dir, name + ".glb"))


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1])
