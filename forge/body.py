"""Makes the game's naked body: a MakeHuman man reshaped onto the game's joints, skinned to the
game's bone names, with his skin, eyes, brows and lashes, each face marked with its body region.
His hair is written as a piece of its own, so a helm can take its place.

Run: blender --background --python forge/body.py -- <folder for body.glb and hair_*.glb>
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
# Parts of the head that belong to the body: (asset type, mhclo, texture, material name).
# A material named *_cut is drawn with its texture's alpha cut out (WornMesh).
FACE = [
    ("Eyes", "eyes/low-poly/low-poly.mhclo", "eyes/materials/grey_eye.png", "eye"),
    ("Eyebrows", "eyebrows/eyebrow001/eyebrow001.mhclo", "eyebrows/eyebrow001/eyebrow001.png", "brows_cut"),
    ("Eyelashes", "eyelashes/eyelashes01/eyelashes01.mhclo", "eyelashes/eyelashes01/eyelashes01.png", "lashes_cut"),
]
HAIR = [("hair_short", "hair/short02/short02.mhclo", "hair/short02/short02_diffuse.png")]
NECK_ROOT = 1.465     # above this, between the shoulders, the skin is the neck's
REGION_SLOTS = 16.0   # the body's second UV holds (region + 0.5) / REGION_SLOTS in u
MOVES = {}            # object name -> {expression: how far each of its points moves for it} (refit, add_faces)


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
    (MPFB's targets)."""
    from bl_ext.blender_org.mpfb.services.clothesservice import ClothesService
    from bl_ext.blender_org.mpfb.services.targetservice import TargetService
    import bl_ext.blender_org.mpfb as mpfb
    units_in = os.path.join(os.path.dirname(mpfb.__file__), "data", "targets", "expression", "units", "caucasian")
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
        keys = [TargetService.load_target(body, os.path.join(units_in, unit + ".target.gz"), weight=1.0, name="face_" + unit) for unit in units]
        out[body.name][name] = mixed()
        for part, fitting in fits:
            ClothesService.fit_clothes_to_human(part, body, fitting, set_parent=False)
            out[part.name][name] = np.array([part.matrix_world @ v.co for v in part.data.vertices])
        clean()
    for part, fitting in fits:
        ClothesService.fit_clothes_to_human(part, body, fitting, set_parent=False)
    return out


def add_faces(obj, kept=None):
    """Gives a refitted mesh its expressions as shape keys. kept: the indexes of the points it
    still has, if some were deleted since."""
    moves = MOVES.get(obj.name, {})
    if not moves:
        return
    obj.shape_key_add(name="Basis")
    rest = np.array([v.co for v in obj.data.vertices])
    for name, move in moves.items():
        key = obj.shape_key_add(name=name)   # which starts as a copy of the key before it, not of the rest
        if kept is not None:
            move = move[kept]
        key.data.foreach_set("co", (rest + move).astype(np.float32).ravel())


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


def fitted_man(macros=None, skin=SKIN, face_parts=FACE, hair_parts=HAIR, expressions=None):
    """The man on the game's joints, before anything is joined or written: the game rig, his body
    (skinned, regions marked, helpers gone), the parts of his face, and his hair. With no words
    said he is the man everyone wears their kit on; a trader is someone of their own (people.py),
    with expressions: {name: [MakeHuman units]} left on body and face as shape keys."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable(MPFB, default_set=True)
    MOVES.clear()
    game = GameRig()
    body, mh_rig = make_human(macros)
    face = [(add_part(body, kind, mhclo), texture, name) for kind, mhclo, texture, name in face_parts]
    hair = [(add_part(body, "Hair", mhclo), texture, name) for name, mhclo, texture in hair_parts]
    faces = face_points(body, [(part, os.path.join(PACK, row[1])) for (part, _, _), row in zip(face, face_parts)], expressions) if expressions else {}

    mh_bones = [(b.name, b.parent.name if b.parent else None,
                 mh_rig.matrix_world @ b.head_local, mh_rig.matrix_world @ b.tail_local) for b in mh_rig.data.bones]
    bone_names = [b[0] for b in mh_bones]
    transforms = fit.bone_transforms(mh_bones, game, HEAD_SCALE)

    doomed = helper_vertices(body)
    for m in list(body.modifiers):
        body.modifiers.remove(m)
    weights, moved = refit(body, bone_names, transforms, faces.get(body.name))
    fit.respread_torso(moved[:, 2], weights, game)
    write_weights(body, weights)
    body.data.materials.clear()
    body.data.materials.append(textured("skin", skin))
    mark_regions(body, weights, game, moved)
    gone = set(doomed)
    kept = [i for i in range(len(body.data.vertices)) if i not in gone]
    delete_vertices(body, doomed)
    add_faces(body, kept)

    for part, texture, name in face + hair:
        part.parent = None
        part_weights, _ = refit(part, bone_names, transforms, faces.get(part.name))
        write_weights(part, part_weights)
        add_faces(part)
        part.data.materials.clear()
        part.data.materials.append(textured("hair_cut" if name.startswith("hair_") else name, texture))
    bpy.data.objects.remove(mh_rig)
    return game, body, face, hair


def main(out_dir):
    game, body, face, hair = fitted_man()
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
