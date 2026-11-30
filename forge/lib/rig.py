"""The game's skeleton as the forge sees it: joint positions in Blender's axes, read from
forge/data/rig.json (written by tools/export_rig.gd)."""
import json
import os

from mathutils import Vector

DATA = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data", "rig.json")

# The joint a bone points at. Bones not listed (the head, the root, leaves) point nowhere.
POINTS_AT = {
    "pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01",
    "neck_01": "Head",
}
for _side in ("l", "r"):
    POINTS_AT.update({
        f"clavicle_{_side}": f"upperarm_{_side}", f"upperarm_{_side}": f"lowerarm_{_side}",
        f"lowerarm_{_side}": f"hand_{_side}", f"hand_{_side}": f"middle_01_{_side}",
        f"thigh_{_side}": f"calf_{_side}", f"calf_{_side}": f"foot_{_side}",
        f"foot_{_side}": f"ball_{_side}", f"ball_{_side}": f"ball_leaf_{_side}",
    })
    for _finger in ("index", "middle", "ring", "pinky", "thumb"):
        POINTS_AT[f"{_finger}_01_{_side}"] = f"{_finger}_02_{_side}"
        POINTS_AT[f"{_finger}_02_{_side}"] = f"{_finger}_03_{_side}"
        POINTS_AT[f"{_finger}_03_{_side}"] = f"{_finger}_04_leaf_{_side}"


def from_godot(p):
    """Godot (x left, y up, z forward) to Blender (x left, y back, z up)."""
    return Vector((p[0], -p[2], p[1]))


class GameRig:
    def __init__(self, path=DATA):
        with open(path, encoding="utf-8") as f:
            raw = json.load(f)
        self.names = [b["name"] for b in raw["bones"]]
        self.parent = {b["name"]: (self.names[b["parent"]] if b["parent"] >= 0 else None) for b in raw["bones"]}
        self.at = {b["name"]: from_godot(b["at"]) for b in raw["bones"]}
        self.regions = raw["regions"]   # {"order": [region], "of_bone": {bone: region}} (BodyRegions)

    def tail(self, name):
        """Where the bone points, or None."""
        target = POINTS_AT.get(name)
        return self.at[target] if target else None

    def build_armature(self, bpy, name="GameRig"):
        """An armature with the game's bones at the game's joints. Bone roll is not kept: the game
        makes its own bind poses from its own skeleton (WornMesh)."""
        data = bpy.data.armatures.new(name)
        obj = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(obj)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode="EDIT")
        made = {}
        for bone_name in self.names:
            bone = data.edit_bones.new(bone_name)
            head = self.at[bone_name]
            tail = self.tail(bone_name)
            if tail is None or (tail - head).length < 1e-4:
                tail = head + Vector((0, 0, 0.03))
            bone.head = head
            bone.tail = tail
            if self.parent[bone_name]:
                bone.parent = made[self.parent[bone_name]]
            made[bone_name] = bone
        bpy.ops.object.mode_set(mode="OBJECT")
        return obj
