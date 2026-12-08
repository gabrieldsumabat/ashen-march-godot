class_name RaiderOutfit
extends RefCounted
## A man's body as it is seen and struck: the rigged model and the forged body on it, dressed in
## what his kit holds (WornLook, Dresser) with his side's sash or his gang's mark; his weapon in his
## hand and his shield on his arm; a torch if he carries one; and the hit zones on his bones.

const CAPSULE := Vector2(0.34, 1.8)   # radius and height of what he stands in, before his scale
## Where a blow can land on him: bone, zone, Body part (l/r filled in), shape size, offset up the bone.
const HIT_ZONES := [
	["upperarm_", "arm", "_arm", Vector2(0.07, 0.34), 0.14],
	["lowerarm_", "arm", "_arm", Vector2(0.06, 0.3), 0.13],
	["thigh_", "leg", "_leg", Vector2(0.1, 0.46), 0.2],
	["calf_", "leg", "_leg", Vector2(0.08, 0.44), 0.2],
]

var man: Raider
var look := {}                 # the forged pieces he wears and the skin they hide (WornLook)
var dresser: Dresser           # puts them on him, and takes them off his corpse
var mark := ""                 # his gang's mark, worn on a bare head (WornDb.MARKS)
var dye := Color.WHITE         # the colour of his gang's mark and of his side's sash
var sashed := false            # he wears that sash, unless his coat carries his side's colours itself
var cloth := Color.WHITE       # the colour of his plain cloth: a gang boss's own (GangLeaders.colour), else undyed
var own := {}                  # slot -> piece: what is his alone, a gang boss's (GangLeaders.wears)
var _scale := 1.0              # how big his kind is drawn, before stand_tall
var _wore: Array = []          # the slots of the kit he was given: stripped of it he is bare, not in his kind's usual


func _init(raider: Raider) -> void:
	man = raider


## His body: a capsule to collide with, the rigged model, and on it the forged body dressed in
## what he wears.
func build(scale: float) -> void:
	man.add_collider(CAPSULE.x * scale, CAPSULE.y * scale)
	var built := CharacterModel.build()
	man.model = built[0]
	man.skel = built[1]
	man.ap = built[2]
	man.model.rotation.y = PI  # the models face +Z, we face -Z
	_scale = scale
	man.model.scale = Vector3.ONE * scale
	man.add_child(man.model)
	dresser = Dresser.new(man.skel)
	dresser.be(ManLook.of(man.speaker))
	_wore = man.kit.keys()
	redress()


## Dresses him again in what his kit now holds: called when his looks are settled (dress_as) and
## when something is taken off his body.
func redress() -> void:
	look = WornLook.of(_worn_ids(), man.side, mark, sashed, own)
	dresser.wear(look, dye, cloth)
	if man.sword:
		man.sword.visible = man.kit.has("weapon") or not _wore.has("weapon")
	if man.shield_model:
		man.shield_model.visible = man.kit.has("shield")


## Fallen and searched, he is seen in what was left on him. gear: slot -> Item, his body's.
func strip_to(gear: Dictionary) -> void:
	for slot: String in man.kit.keys():
		if not gear.has(slot):
			man.kit.erase(slot)
	for slot: String in gear:
		man.kit[slot] = gear[slot]
	redress()


## His gang's mark on a bare head and, if he is to wear one, the sash of his side, both in this
## colour.
func dress_as(gang_mark: String, colour: Color, with_sash := true, own_cloth := Color.WHITE, own_pieces := {}) -> void:
	own = own_pieces
	dresser.be(ManLook.of(man.speaker))   # his own face, hair and beard, the same wherever he is seen
	mark = gang_mark
	dye = colour
	sashed = with_sash
	cloth = own_cloth
	redress()


## Drawn this many times his kind's size (a gang's boss: GangLeaders.drawn_size). What he stands in
## and how far he reaches stay his kind's.
func stand_tall(times: float) -> void:
	man.model.scale = Vector3.ONE * _scale * times


## What he wears, as slot -> item id: his kit, or if he was never given one what his kind usually
## wears.
func _worn_ids() -> Dictionary:
	if _wore.is_empty():
		return WornDb.USUAL.get(man.kind, {})
	var out := {}
	for slot: String in man.kit:
		out[slot] = (man.kit[slot] as Item).id
	return out


## His weapon in his right hand, his fingers closed round the grip and the off hand on the shaft of
## a two-handed one; the sweep that finds what it hits; his shield, if his kit has one and his
## weapon leaves a hand for it.
func arm(weapon: String) -> void:
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	man.skel.add_child(grip)
	man.sword = Sword.new(weapon)
	man.sword.transform = Transform3D(PoseRig.SEAT, PoseRig.SEAT_AT)   # the seat the moves were solved round
	grip.add_child(man.sword)
	man.skel.add_child(GripRig.new())
	man.sweep = BladeSweep.new(man, man.sword, 0.1)
	var shield := man.shield_item()
	if shield:
		man.shield_model = ShieldModel.for_item(shield, man.shield_paint, man.shield_mark)
		ShieldModel.strap(man.skel, man.shield_model)


## Whether he has a hand to spare for a torch (TorchBearers): his weapon takes one hand and he has
## no shield on the other.
func free_hand() -> bool:
	return man.skel != null and man.shield_item() == null and RaiderRoster.forged_set(man.kit_weapon_model(), false) == "sword"


## Gives him a torch to carry in his left hand, lit. It goes out when he dies.
func carry_torch() -> void:
	if man.torch_arm or man.skel == null:
		return
	man.torch_arm = TorchArm.new()
	man.skel.add_child(man.torch_arm)
	man.died.connect(func(_who: Fighter) -> void: man.torch_arm.put_out())


## His hit zones, on his bones: each knows the Body part it is, his own left or right.
func add_hit_zones() -> void:
	_zone("Head", "head", "head", Shapes.ball_shape(0.14))
	_zone("spine_03", "chest", "chest", Shapes.capsule_shape(0.2, 0.5))
	_zone("spine_01", "stomach", "belly", Shapes.capsule_shape(0.19, 0.4))
	for s in ["l", "r"]:
		var side := "left" if s == "l" else "right"
		for z: Array in HIT_ZONES:
			var size: Vector2 = z[3]
			_zone(str(z[0]) + s, str(z[1]), side + str(z[2]), Shapes.capsule_shape(size.x, size.y), Vector3(0, float(z[4]), 0))


func _zone(bone: String, zone: String, part: String, shape: Shape3D, offset := Vector3.ZERO) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	man.skel.add_child(att)
	man.make_hitbox(att, zone, shape, Transform3D(Basis(), offset)).set_meta("part", part)
