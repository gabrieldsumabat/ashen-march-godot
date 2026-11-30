class_name BodyRegions
extends RefCounted
## The parts of the naked body a worn piece can hide, so skin never shows through what covers it.
## The forge marks each face of the body with its region's number (forge/body.py reads this list
## from forge/data/rig.json); the body's shader drops the faces whose bit is set in a mask.

const ORDER := ["head", "neck", "torso", "hips", "upper_arms", "forearms", "hands", "thighs", "calves", "feet"]

## The bones whose skin makes up each region, without their side ("thigh" is thigh_l and thigh_r).
const BONES := {
	"head": ["Head"],
	"neck": ["neck_01"],
	"torso": ["spine_01", "spine_02", "spine_03", "clavicle"],
	"hips": ["pelvis"],
	"upper_arms": ["upperarm"],
	"forearms": ["lowerarm"],
	"hands": ["hand", "index", "middle", "ring", "pinky", "thumb"],
	"thighs": ["thigh"],
	"calves": ["calf"],
	"feet": ["foot", "ball"],
}


## The mask with a bit set for each named region. Unknown names are ignored.
static func mask(regions: Array) -> int:
	var out := 0
	for r in regions:
		var i := ORDER.find(str(r))
		if i >= 0:
			out |= 1 << i
	return out


## The region a bone's skin belongs to, or "" (the root has none).
static func of_bone(bone: String) -> String:
	var bare := bone.trim_suffix("_l").trim_suffix("_r")
	for region: String in ORDER:
		for stem: String in BONES[region]:
			if bare == stem or bare.begins_with(stem + "_"):
				return region
	return ""
