class_name RaiderPuppet
extends RefCounted
## A man whose mind is on another machine (co-op, RaidSync). On a guest's machine every enemy is a
## puppet of the host's man; on every machine another player's body is a puppet of that player
## (Raider.avatar_of). A puppet moves and plays what the wire says; a blow or a shove on it goes to
## where its mind is.

const FOLLOW := 14.0           # how fast he eases to where the wire says he is
const SNAP_FROM := 4.0         # metres off, he is put there at once
const LEADS_BY := 0.2          # seconds a player's body is moved ahead to where they will be by now
const STEPS_FROM := 0.6        # m/s he must go before his feet are heard
const SEEK_FROM := 0.25        # seconds a clip may drift from the host's before it is put right
const CROUCH_DROP := -0.3      # metres a crouching player's body sinks
const SWING_DONE := 0.92       # of a player's swing move, it is over
const SWING_PACE := 1.3

var man: Raider
var _net := {}                 # the last pose (PartyWire.POSE) or player state (PartyWire.PLAYER)
var _net_t := 0.0              # when it came, in game time
var _net_swing := 0            # the player's last swing begun here


func _init(raider: Raider) -> void:
	man = raider


## A man's pose from the wire (PartyWire.POSE).
func take_pose(p: Dictionary) -> void:
	_net = p
	_net_t = Fighter.now()
	man.health = float(p.get("hp", 1.0)) * man.max_health
	if man.avatar_of < 0:
		if man.body == null:
			man.body = Body.new()   # only to be seen (the HUD's figure): the host's man takes the blows
		man.body.take_shares(p.get("parts", []))
	var knows := str(p.get("pip", "unaware"))   # what the host's man knows: a blow on him unawares is a backstab here too
	man.engaged = knows != "unaware"
	man.awareness = 0.0 if knows == "unaware" else Senses.SURE


## A player's state from the wire (PartyWire.PLAYER), for that player's body.
func take_player(p: Dictionary) -> void:
	_net = p
	_net_t = Fighter.now()
	if bool(p.guard) != man.guard_up:
		man.raise_guard(bool(p.guard))
	man.guard_since = Fighter.now() - float(p.held)


func is_crouched() -> bool:
	return man.avatar_of >= 0 and bool(_net.get("crouch", false))


func in_a_swing() -> bool:
	return man.avatar_of >= 0 and int(_net.get("phase", 0)) != 0


## A player's swing as their body shows it: held back (charging) or winding up.
func swing_seen() -> Dictionary:
	if man.avatar_of < 0:
		return {}
	var phase := int(_net.get("phase", 0))
	var id := man.avatar_of * 1000000 + int(_net.get("swing", 0))
	var since := Fighter.now() - _net_t
	if phase == Player.Phase.CHARGE:
		return {"id": id, "held": float(_net.pt) + since, "reach": float(_net.reach)}
	if phase == Player.Phase.WINDUP:
		return {"id": id, "left": float(_net.windup) - float(_net.pt) - since, "reach": float(_net.reach)}
	return {}


## One frame of a puppet: eased to where the wire says, posed as it says, and heard walking.
func step(dt: float) -> void:
	man.state_t += dt
	if man.dead:
		man.corpse.settle(dt)
		return
	if _net.is_empty():
		return
	var at := Vector3(float(_net.x), float(_net.y), float(_net.z))
	if man.avatar_of >= 0:
		at += Vector3(float(_net.vx), 0.0, float(_net.vz)) * minf(Fighter.now() - _net_t, LEADS_BY)
	var before := man.global_position
	man.global_position = at if before.distance_to(at) > SNAP_FROM else before.lerp(at, 1.0 - exp(-FOLLOW * dt))
	man.rotation.y = lerp_angle(man.rotation.y, float(_net.yaw), 1.0 - exp(-FOLLOW * dt))
	man.velocity = (man.global_position - before) / maxf(dt, 0.001)
	if man.avatar_of >= 0:
		man.velocity = Vector3(float(_net.vx), 0.0, float(_net.vz))
		_avatar_pose(dt)
	else:
		_man_pose()
	_steps(dt)


## Footfalls by how fast the puppet goes (it never stands on the floor of its own accord).
func _steps(dt: float) -> void:
	var v := Vector2(man.velocity.x, man.velocity.z).length()
	if v < STEPS_FROM:
		man._stride = STEPS_FROM
		return
	man._stride += (Fighter.STEP_CADENCE + Fighter.STEP_CADENCE_PACE * v) * dt
	if man._stride >= 1.0:
		man._stride -= 1.0
		man.footfall(v)


## The clip the host's man plays, as far through it as he is; the bare state where he has no player.
func _man_pose() -> void:
	var clip := str(_net.clip)
	man.guard_up = bool(_net.g)
	var ap := man.ap
	if ap == null:
		man.state = clip
		return
	if clip == "" or not ap.has_animation(clip):
		return
	var sp := float(_net.sp)
	var anim := ap.get_animation(clip)
	var want := float(_net.t) + (Fighter.now() - _net_t) * sp
	want = fposmod(want, maxf(anim.length, 0.01)) if anim.loop_mode != Animation.LOOP_NONE else minf(want, anim.length)
	if String(ap.current_animation) != clip:
		ap.play(clip, Blend.SETTLE)
		ap.seek(want, true)
	elif absf(ap.current_animation_position - want) > SEEK_FROM:
		ap.seek(want, true)
	ap.speed_scale = sp


## A player's body: walking, running and side-stepping by how they move, their guard up, and a
## swing of their kind's own when they swing (the moves the enemy's men use).
func _avatar_pose(dt: float) -> void:
	if man.model:
		man.model.position.y = lerpf(man.model.position.y, CROUCH_DROP if is_crouched() else 0.0, 1.0 - exp(-10.0 * dt))
	var phase := int(_net.phase)
	if int(_net.swing) != _net_swing and phase >= 1:
		_net_swing = int(_net.swing)
		var pool: Array = man.T.heavy if bool(_net.heavy) and not (man.T.heavy as Array).is_empty() else man.T.light
		if not pool.is_empty():
			man.set_state(RaiderState.ATTACK)
			man.play(str(pool[0]), Blend.BRISK, SWING_PACE)
			man.loco_anim = ""
			return
	if man.state == RaiderState.ATTACK:
		if man.blows.playing().is_empty() or man.blows.done() >= SWING_DONE or (phase == 0 and man.state_t > 0.4):
			man.set_state(RaiderState.IDLE)
		else:
			return
	if man.guard_up:
		var guard := man.guard_anim()
		if man.loco_anim != guard:
			man.loco_anim = guard
			man.play(guard, Blend.BRISK)
		return
	man.play_gait()
