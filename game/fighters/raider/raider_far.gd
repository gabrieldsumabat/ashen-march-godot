class_name RaiderFar
extends RefCounted
## What a man far from every player is spared (FarMen). Out of reach of every eye and not
## fighting, he is posed and moved only on his own beat, a stride as long as the frames it covers;
## his hands' grips are not worked out; and the zones he is struck on are out of the physics world,
## so moving him moves nothing there. The moment he fights, or a player comes near, he is whole again.

var man: Raider
var far := false
var due := true           # this frame is one he is posed and moved on (always, near)
var _owed := 0.0          # seconds his pose is behind
var _slot := -1           # his own beat, rolled from his dice on his first frame (FarMen.beat)


func _init(owner_man: Raider) -> void:
	man = owner_man


## One physics frame of it. eyes: where the players are.
func step(dt: float, eyes: PackedVector3Array) -> void:
	if _slot < 0:
		_slot = FarMen.beat(man.dice)
	var frame := Engine.get_physics_frames() + _slot
	var busy := man.engaged or man.dead
	if far and busy:
		_be(false)
	elif FarMen.looks(frame):
		_be(FarMen.spared(far, busy, FarMen.nearest(man.global_position, eyes)))
	due = FarMen.due(far, frame)
	if not far:
		return
	_owed += dt
	if due:
		man.ap.advance(_owed)
		_owed = 0.0


func _be(now_far: bool) -> void:
	if now_far == far:
		return
	far = now_far
	if not far and _owed > 0.0:
		man.ap.advance(_owed)
		_owed = 0.0
	man.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if far else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for zone in man.hitboxes:
		if is_instance_valid(zone):
			zone.process_mode = Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
	if man.skel and not man.dead:
		for part in man.skel.get_children():
			if part is SkeletonModifier3D:
				(part as SkeletonModifier3D).active = not far
