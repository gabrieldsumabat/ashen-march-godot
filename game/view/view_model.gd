class_name ViewModel
extends Node3D
## What you see of yourself: the weapon in your hands, the shield on your arm, and the arms that
## hold them. A child of the camera, at the eye.
##
## The weapon comes first. It is put where a move says (ViewMoves), each hand is on it where its
## hold seats it (ViewHold, HandSeat) with its fingers closed round the handle (FingerWrap), and
## each arm is worked back from its hand (ViewArm). Nothing here decides a grip from one frame to
## the next: a weapon's hold is settled when it is taken up, and after that the hands only follow.
##
## All of it is drawn through a lens of its own (ViewHold.VIEW_FOV), narrower than the game's
## usual view, so that hands and hilts are large and near at any field of view; none of it casts
## a shadow, there being no body in view to cast one with it.
##
## The arms are the forged body's own, and the sleeves of whatever is worn on them. Each arm
## hangs on a skeleton of its own, which is carried bodily to wherever that arm's upper arm is
## solved to be: so whatever of the shoulder and chest pulls at an arm's skin goes with the arm,
## and nothing is left stretched back to a body standing somewhere else. No clip plays on them.

const ARM_BONES: Array[String] = ["upperarm", "lowerarm", "hand", "index", "middle", "ring", "pinky", "thumb"]
const HELD_LAYER := 1 << 9     # the render layer of everything you hold and of your arms: your own torch lights it less
const TORCH_ON_HELD := 0.14    # the share of your torch's light that falls on what you hold: more, and the blade beside it glares
const NEAR_FADE := Vector2(0.1, 0.2)   # metres from the eye: an arm nearer than this dithers away

var hold := ViewHold.ONE_HAND
var grip: Node3D                # the weapon's place: the weapon is its child
var weapon: Sword
var shield_at: Node3D           # the shield's place
var shield: ShieldModel
var torch_at: Node3D            # the torch's place
var torch: Torch                # the torch in your left hand, while it is out
var torch_flame: Flame          # its flame: part of the torch, wrapped round its head
var arms := {}                  # side -> ArmBones
var solved := {}                # side -> what its arm last came to (ViewArm.solve)
var radii := ViewHold.USUAL.duplicate()

var _rig := {}                      # side -> the root of that arm's own skeleton
var _skel := {}                     # side -> that skeleton
var _meshes := {"r": [], "l": []}   # each side's arm, every piece of it
var _bone := {}                     # "hand_r" -> its number on its side's skeleton


func _init() -> void:
	for side: String in ["r", "l"]:
		var built := CharacterModel.build("Male_Ranger")
		var root: Node3D = built[0]
		var skel: Skeleton3D = built[1]
		(built[2] as AnimationPlayer).free()   # no clip plays on these arms
		root.name = "Arm" + side.to_upper()
		add_child(root)
		Blocky.hide_skins(root)
		_rig[side] = root
		_skel[side] = skel
		arms[side] = ArmBones.of_skeleton(skel, side)
		for stem in ArmBones.stems():
			_bone[stem + "_" + side] = skel.find_bone(stem + "_" + side)
	grip = Node3D.new()
	grip.name = "Grip"
	add_child(grip)
	shield_at = Node3D.new()
	shield_at.name = "ShieldAt"
	add_child(shield_at)
	torch_at = Node3D.new()
	torch_at.name = "TorchAt"
	add_child(torch_at)
	dress({})


## Puts on the arms what is worn (slot -> item id): the body's own skin, and over it the sleeves of
## whatever is on the body. Call it again when that changes.
func dress(worn: Dictionary) -> void:
	for side: String in _meshes:
		for mesh: MeshInstance3D in _meshes[side]:
			mesh.queue_free()
		(_meshes[side] as Array).clear()
	var look: Dictionary = WornLook.of(worn, "")
	var pieces: Array[String] = ["body"]
	if (look.pieces as Dictionary).has("body"):
		pieces.append(str(look.pieces.body))
	for piece in pieces:
		for side: String in _meshes:
			var mesh := arm_of(_skel[side] as Skeleton3D, piece, side)
			if piece == "body":
				# the forearm's skin is never hidden here: where it stops at a cuff is a ragged edge, and
				# this near the eye the edge and the hollow sleeve behind it are plain to see
				WornMesh.hide_regions(mesh, (look.hidden as Array).filter(func(region: String) -> bool: return region != "forearms"))
			_seen_near(mesh)
			(_meshes[side] as Array).append(mesh)
	_show_arms()


## One arm of a forged piece, cut from it: its upper arm, forearm and hand.
static func arm_of(on: Skeleton3D, piece: String, side: String) -> MeshInstance3D:
	var carries := func(bone: String) -> bool:
		return bone.ends_with("_" + side) and ARM_BONES.any(func(start: String) -> bool: return bone.begins_with(start))
	return WornMesh.part(on, piece, "arm_" + side, carries)


## Takes a weapon up in a hold: it hangs at the grip, and each hand that holds it closes on its
## handle where the hold seats it, as thick as the handle is there.
func take(taken: Sword, in_hold: String) -> void:
	if weapon and is_instance_valid(weapon) and weapon != taken:
		weapon.queue_free()
	weapon = taken
	hold = in_hold
	if taken.get_parent() != grip:
		grip.add_child(taken)
	taken.transform = Transform3D.IDENTITY
	_through_lens(taken)
	radii = ViewHold.handle_radii(hold, taken.points())
	for side: String in ViewHold.hands(hold):
		var seat: Dictionary = ViewHold.hands(hold)[side]
		_close(side, HandSeat.frame(arms[side] as ArmBones, float(radii[side]), float(seat.tilt), float(seat.turn)), float(radii[side]))
	_show_arms()


## Takes a shield on the left arm, or puts it down (null): the left hand closes on its bar.
func carry(carried: ShieldModel) -> void:
	if shield and is_instance_valid(shield) and shield != carried:
		shield.queue_free()
	shield = carried
	if carried:
		shield_at.add_child(carried)
		carried.transform = Transform3D.IDENTITY
		_through_lens(carried)
		var seat: Dictionary = ViewHold.hands(ViewHold.SHIELD).l
		_close("l", HandSeat.frame(arms.l as ArmBones, ViewHold.SHIELD_BAR_RADIUS, float(seat.tilt), float(seat.turn)), ViewHold.SHIELD_BAR_RADIUS)
	elif weapon and is_instance_valid(weapon) and ViewHold.hands(hold).has("l"):
		take(weapon, hold)   # the left hand goes back to the weapon's handle
	_show_arms()


## Takes a torch out in the left hand, lit, or puts it away (false). The torch is drawn and the
## arm that holds it is not: that hand leaves whatever it held (the weapon's handle, or the
## shield's bar, the shield slung out of sight) and goes back to it when the torch is away.
func light_torch(out: bool) -> void:
	if out == (torch != null):
		return
	if out:
		torch = Torch.new()
		torch.scale = Vector3.ONE * Torch.HELD_SCALE
		torch_at.add_child(torch)
		_through_lens(torch)
		torch_flame = Torch.flame(true)
		torch_flame.spare(HELD_LAYER, TORCH_ON_HELD)
		torch_flame.position = Torch.head()
		torch.add_child(torch_flame)
	else:
		torch.queue_free()
		torch = null
		torch_flame = null
	if shield and is_instance_valid(shield):
		shield.visible = not out
	_show_arms()


## Puts the weapon where it is this frame, and the shield, and works the arms back from them.
## placed: the weapon placed (ViewMoves), in the eye's frame. shield_place: likewise. aspect: how
## wide the view is for its height, for what counts as seen. torch_place: where the torch is, if
## it is out; lit: how far it burns (0 to 1).
func pose(placed: Dictionary, shield_place := Transform3D.IDENTITY, aspect := ViewHold.VIEW_ASPECT, torch_place := Transform3D.IDENTITY, lit := 1.0) -> void:
	grip.transform = placed.at
	solved = ViewHold.arms_on(hold, placed, radii, arms, ViewHold.VIEW_FOV, aspect)
	if torch:
		torch_at.transform = torch_place
		solved.erase("l")
		torch_flame.dim = lit
	elif shield and is_instance_valid(shield):
		shield_at.transform = shield_place
		solved["l"] = ViewHold.arm_on_shield(shield_place, arms, ViewHold.VIEW_FOV, aspect)
	for side: String in solved:
		_place(side, solved[side])


## Whether a side's arm is in use and drawn: holding the weapon or the shield. The left arm is
## not while a torch is out.
func holds(side: String) -> bool:
	if side == "l" and torch != null:
		return false
	return ViewHold.hands(hold).has(side) or (side == "l" and shield != null and is_instance_valid(shield))


func _show_arms() -> void:
	for side: String in _meshes:
		for mesh: MeshInstance3D in _meshes[side]:
			mesh.visible = holds(side)


## Closes a hand's fingers round a handle that lies in it so (HandSeat.frame).
func _close(side: String, seat: Transform3D, radius: float) -> void:
	var turns := FingerWrap.closed(arms[side] as ArmBones, seat, radius)
	for stem: String in turns:
		(_skel[side] as Skeleton3D).set_bone_pose_rotation(_bone[stem + "_" + side], turns[stem])


## Puts an arm where it was solved to be (in the eye's frame): its skeleton is carried to where its
## upper arm is, as that bone rests, and the forearm and hand are turned on from there.
func _place(side: String, arm: Dictionary) -> void:
	var skel := _skel[side] as Skeleton3D
	var bones := arms[side] as ArmBones
	var upper: Transform3D = arm.upperarm
	var root := _rig[side] as Node3D
	var below_root := (skel.get_parent() as Node3D).transform * skel.transform
	root.transform = upper * (bones.rest.upperarm as Transform3D).affine_inverse() * below_root.affine_inverse()
	var above := upper
	for stem: String in ["lowerarm", "hand"]:
		var here: Transform3D = arm[stem]
		var against := above.affine_inverse() * here
		var bone: int = _bone[stem + "_" + side]
		skel.set_bone_pose_position(bone, against.origin)
		skel.set_bone_pose_rotation(bone, against.basis.get_rotation_quaternion())
		above = here


## A piece of an arm: seen through the lens, never culled (it is posed far from where it rests),
## and it dithers away within a hand's breadth of the eye.
func _seen_near(mesh: MeshInstance3D) -> void:
	mesh.extra_cull_margin = 4.0
	_through_lens(mesh)
	for surface in mesh.mesh.get_surface_count():
		var near := mesh.get_surface_override_material(surface) as BaseMaterial3D   # this mesh's own copy (_through_lens)
		if near == null:
			continue   # skin: its own shader
		near.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		near.distance_fade_min_distance = NEAR_FADE.x
		near.distance_fade_max_distance = NEAR_FADE.y


## Draws a thing in view, every mesh of it, through the lens (ViewHold.VIEW_FOV), counted nearer
## than it is where what hides what is decided (ViewHold.DEPTH_KEPT), and without a shadow. Each
## mesh is given its own copy of a plain material, so set; skin takes both as its own settings.
## What others carry of the same weapon or body is untouched.
func _through_lens(thing: Node3D) -> void:
	var parts: Array[Node] = thing.find_children("*", "MeshInstance3D", true, false)
	if thing is MeshInstance3D:
		parts.append(thing)
	for part: MeshInstance3D in parts:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.layers = HELD_LAYER
		for surface in part.mesh.get_surface_count():
			var drawn := part.get_active_material(surface)
			if drawn is BaseMaterial3D and not (drawn as BaseMaterial3D).use_fov_override:
				var through := drawn.duplicate() as BaseMaterial3D
				through.use_fov_override = true
				through.fov_override = ViewHold.VIEW_FOV
				through.use_z_clip_scale = true
				through.z_clip_scale = ViewHold.DEPTH_KEPT
				part.set_surface_override_material(surface, through)
			elif drawn is ShaderMaterial:
				part.set_instance_shader_parameter("lens", ViewHold.VIEW_FOV)
				part.set_instance_shader_parameter("depth_kept", ViewHold.DEPTH_KEPT)
