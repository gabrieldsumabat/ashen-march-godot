"""Reports what the forge has to work with, and proves the path into the game: a MakeHuman body
made by MPFB and written as glTF. Run: blender --background --python forge/check.py -- <out.glb>"""
import sys

import addon_utils
import bpy

MPFB = "bl_ext.blender_org.mpfb"

print("FORGE blender", bpy.app.version_string)
addon_utils.enable(MPFB, default_set=True)
print("FORGE mpfb", "enabled" if addon_utils.check(MPFB)[1] else "missing")
print("FORGE operators", sorted(dir(bpy.ops.mpfb)))

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else ""
if out:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable(MPFB, default_set=True)
    bpy.ops.mpfb.create_human()
    body = bpy.context.active_object
    print("FORGE body", body.name, len(body.data.vertices), "vertices", [round(d, 3) for d in body.dimensions])
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
    print("FORGE wrote", out)
