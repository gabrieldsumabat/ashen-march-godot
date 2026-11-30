class_name Player
extends Fighter
## First-person player. Melee flow modelled on Vermintide's feel, with Ashen March's rules:
##   LMB tap: light attack; keep tapping for a chain that alternates sides and ends in a thrust.
##   LMB hold: charge a heavy blow, release to swing (the wind-up of a light turns into the charge).
##   RMB: guard (parry if raised just in time). RMB + LMB: push, a shove that staggers;
##   keep LMB held through the push for a quick push-stab.
##   Recovery can be cancelled into guard or a dodge; the next chain blow can start during it.
##   Space: dodge sideways/back when moving that way (chained dodges get shorter), otherwise jump.
##   Shift (held): sprint. Ctrl: crouch. Q: last weapon. F1-F4: test weapons. Breath: swings, blocks
##   and pushes spend it (GuardRules).

signal shield_split   # your shield split on a blow: the raid takes it out of your kit

enum Phase { READY, WINDUP, CHARGE, STRIKE, FOLLOW, RECOVER, RECOIL, PUSH }

# on your feet
const WALK := 3.0        # a steady pace, a little under the browser version's 3.25 m/s
const RUN := 4.8         # Shift: running, 1.6 times a walk as in the browser version (hunger and thirst go twice as fast)
const CROUCH := 1.5
const SPRINT := 6.0      # (head-bob scale only)
const EYE := 1.62
const MOUSE_SENS := 0.0022
const LEG_SLOW := 0.25   # each broken or ruined leg takes this much off your pace
const STUNNED_FEET := 0.1     # how much of your pace is your own while you find your feet
const DODGE_DIST := 1.8   # metres: clear of a blow, not a leap
const DODGE_TIME := 0.3
const LAND_AFTER := 0.2        # seconds in the air before coming down counts as a landing
const HARD_LANDING := 7.5      # m/s falling: you grunt as you hit the ground
const SNEAK_NEAR := 10.0       # moving crouched this near a man who has not seen you teaches fieldcraft

# breath
const DODGE_BREATH := 6.0       # breath spent by a dodge, a jump, and each second of running
const JUMP_BREATH := 5.0
const RUN_BREATH := 4.5
const WINDED_UNTIL := 12.5      # run your breath out and you cannot run again until it is back past this
const PUSH_BREATH := 18.0   # what a push costs you (of a 50-point bar); on a guard it takes more (GuardRules)
const UNARMED_STAM := 11.0   # a rig's swing with no weapon item behind it costs as an arming sword's, by its breath
const WINDED_SWING := 1.3   # out of breath, a blow and its recovery take this much longer

# your blows
const ARM_SLOW := 0.2    # a broken or ruined right arm makes your blows this much slower
const ARM_WEAK := 0.15   # each bad arm takes this much off a blow and adds it to your recovery
const LEFT_ARM_GUARD := 0.15   # seconds longer your guard takes to come up on a bad left arm
## Each rig's blows were tuned for one weapon; another weapon on the same rig scales its harm and
## pace by its own numbers (the browser version's, in ItemDb).
const RIG_REF := {"sword": "arming_sword", "axe": "bearded_axe", "spear": "spear", "greatsword": "greatsword",
	"knife": "seax", "mace": "flanged_mace", "staff": "quarterstaff", "polearm": "halberd", "estoc": "estoc"}
const WEAR_PER_HIT := 0.003
const SHOULDER_KG := 15.0   # Shoulder: you shove as if this much heavier
const WINDUP_WEIGHT := 1.7    # drawing the blade back is slow and heavy
const STRIKE_WEIGHT := 0.9    # the cut itself is quick
const RECOVER_WEIGHT := 1.5   # and it takes a moment to bring the weight back under control

# the weapon in your hand, in view
const SHOULDER := Vector3(0.28, -0.5, 0.12)
const ARM_SHOULDER := Vector3(0.36, -0.46, 0.02)   # one-handed: the weapon arm hangs still from here, low and out to the right
const KNUCKLE_SIDE := 0.45   # one-handed: how far the knuckles lean from "on from the shoulder" toward ELBOW_R's side
## The right forearm comes from out to the side and below the hand, so the knuckles point in toward
## the middle of the view and the back of the fist faces you (as first-person melee games show it).
const ELBOW_R := Vector3(0.36, -0.23, -0.05)   # offset from the hand: the elbow travels with it
## Where the first-person arms model sits under the camera: the shoulder (in the sword idle) about
## 0.2 m below the eye, so a swing's high wind-up is within reach.
const ARMS_AT := Vector3(0.0, -1.62, 0.02)
const OFF_HAND := {"spear": 0.45, "greatsword": -0.14, "staff": 0.5, "polearm": 0.55, "estoc": -0.14}
const OFF_HAND_GUARD := {"greatsword": -0.14, "estoc": -0.14}   # where the off hand goes while blocking: it stays by the pommel (the grip above the right fist is gone)
const SHIELD_GUARD_SHIFT := Vector3(0.04, 0.05, 0.1)
const PUSH_POSE := {"pos": Vector3(0.0, -0.1, -0.68), "dir": Vector3(-0.95, 0.25, -0.15), "guardgrip": true}
const CUTS := {
	"diag_r": [  # high right down to low left
		{"pos": Vector3(0.45, 0.22, -0.16), "dir": Vector3(0.55, 0.75, 0.35)},
		{"pos": Vector3(0.05, 0.0, -0.62), "dir": Vector3(-0.2, 0.35, -1.0)},
		{"pos": Vector3(-0.42, -0.36, -0.3), "dir": Vector3(-0.8, -0.5, 0.1)}],
	"diag_l": [  # a straight backhand cut, high left down to low right: the sword keeps its angle
		# (pointing ahead, up and to the left) and travels along one line, the pommel leading
		# and the blade drawn in behind it
		{"pos": Vector3(-0.52, 0.04, -0.42), "dir": Vector3(-0.75, 0.35, -0.55)},
		{"pos": Vector3(-0.02, -0.16, -0.56), "dir": Vector3(-0.6, 0.45, -0.65)},
		{"pos": Vector3(0.52, -0.4, -0.34), "dir": Vector3(0.55, -0.35, -0.75)}],   # follow-through: the blade comes round past the hand
	"right": [
		{"pos": Vector3(0.5, 0.06, -0.18), "dir": Vector3(0.75, 0.45, 0.5)},
		{"pos": Vector3(0.08, -0.02, -0.6), "dir": Vector3(-0.1, 0.12, -1.0)},
		{"pos": Vector3(-0.45, -0.18, -0.3), "dir": Vector3(-0.95, -0.1, 0.25)}],
	"over": [  # overhead chop: raised high above the right shoulder, straight down through the centre
		{"pos": Vector3(0.16, 0.3, -0.18), "dir": Vector3(0.15, 0.85, 0.45)},
		{"pos": Vector3(0.04, 0.02, -0.46), "dir": Vector3(0.0, 0.25, -1.0)},
		{"pos": Vector3(0.02, -0.38, -0.4), "dir": Vector3(0.0, -0.85, -0.45)}],
	"left": [  # the mirror of right: a level backhand sweep from the left
		{"pos": Vector3(-0.5, 0.06, -0.18), "dir": Vector3(-0.75, 0.45, 0.5)},
		{"pos": Vector3(-0.08, -0.02, -0.6), "dir": Vector3(0.1, 0.12, -1.0)},
		{"pos": Vector3(0.45, -0.18, -0.3), "dir": Vector3(0.95, -0.1, 0.25)}],
	"left_heavy": [  # built like diag_l, wider and more level: a low sweep from the far left, the
		# pommel leading and the blade angled back behind it, coming round past the hand after the blow
		{"pos": Vector3(-0.58, 0.0, -0.4), "dir": Vector3(-0.8, 0.3, -0.5)},
		{"pos": Vector3(-0.02, -0.1, -0.6), "dir": Vector3(-0.65, 0.4, -0.65)},
		{"pos": Vector3(0.58, -0.28, -0.3), "dir": Vector3(0.65, -0.2, -0.75)}],
	"right_heavy": [  # the mirror of left_heavy: from the right shoulder, across to low left
		{"pos": Vector3(0.38, 0.12, 0.0), "dir": Vector3(0.8, 0.4, 0.55)},
		{"pos": Vector3(0.0, 0.0, -0.66), "dir": Vector3(-0.1, 0.15, -1.0)},
		{"pos": Vector3(-0.5, -0.2, -0.28), "dir": Vector3(-0.95, -0.15, 0.2)}],
	"thrust": [
		{"pos": Vector3(0.22, -0.16, -0.1), "dir": Vector3(-0.05, 0.05, -1.0)},
		{"pos": Vector3(0.06, -0.06, -0.98), "dir": Vector3(0.0, 0.02, -1.0)},
		{"pos": Vector3(0.08, -0.08, -0.88), "dir": Vector3(0.0, 0.0, -1.0)}],
}
const BACKHANDS := {"diag_l": true, "left": true, "left_heavy": true}   # backhand cuts: one grip held through the cut, wrist in line
const GRIP_SURE := 0.5   # below this the grip rule is poorly defined for a blade direction
const ROLL_RATE := 0.000001       # how quickly the weapon turns to its set angle (fraction left per second)
const SETTLE_TIME := 0.12
const WHIP := 0.45            # how far the blade lags the hand early in a cut (then whips through)
const ANTICIPATION := 0.9     # the wind-up rises past its top and settles (ease-out-back strength)
const CARRY := 0.07           # metres the follow-through carries past the end of a cut
const RECOVER_DIP := 0.06     # metres the hands drop on the way back to the ready
const COIL := 0.05            # radians the torso (and view) turns into a wind-up
const COIL_RATE := 0.0005     # how quickly it follows (fraction left per second)

# what a blow does to your view
const REEL_SHARE := 0.45
const REEL_FADE := 0.05       # fraction of the reel left after a second
const SHOVE_FADE := 0.007     # fraction of the shove left after a second (gone in about a fifth)
const JOLT_STIFF := 260.0
const JOLT_DAMP := 22.0

# what a raid sets (null or nothing in the arena)
var progress: Progress = null   # your levels, skills and talents
var mods := {}                   # what they give (Progress.mods)
var free_kg := 0.0              # load your strength makes nothing of
var full_breath := GuardRules.BREATH   # your breath at its fullest (talents add to it); starving halves it (Vitals)
var load_kg := 0.0        # what you wear and carry (Loadout.total_weight): it slows you (Burden)
var weapon_item: Item = null  # the weapon you carry; its stats scale the rig's blows
var shield_on_arm: Item = null  # the shield you carry, when your weapon leaves a hand for it (Loadout.shield_in_use)
var arena_controls := true   # F1-F4, Q and F9 restart: the combat test's keys, off in a raid
var frozen := false          # a window is open: no looking, moving or fighting
var busy := false            # binding a wound or eating: no blows, no guard
var bot := false             # the arena's bot plays you
var bot_move := Vector2.ZERO
var bot_look_at := Vector3.ZERO
var bot_has_look := false

# your body and your view
var head: Node3D
var cam: Camera3D
var hand: Node3D
var sword: Sword
var sweep: BladeSweep
var fp_shield: FPShield
var arms_rig: FPArms
var left_rest: Node3D
var left_blocks: Array[MeshInstance3D] = []   # the left forearm and fist: shown with a two-hander or a shield
var left_upper: Array[MeshInstance3D] = []    # the left upper arm: shown with both hands on the weapon
var yaw := 0.0
var pitch := 0.0

# on your feet
var crouching := false
var sprinting := false
var winded := false
var walk_vel := Vector3.ZERO
var dodge_vel := Vector3.ZERO
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_chain := 0          # consecutive dodges: each one shorter (Vermintide's dodge efficiency)
var dodge_reset := 0.0
var leg_hurt_t := 0.0
var shove := Vector3.ZERO     # knocked back by a blocked blow: it carries you whatever you press
var reel := Vector3.ZERO      # staggering backwards after a broken guard (fades over about a second)
var _guard_held := 0.0          # how long you have held your guard up for
var _turn_left := INF          # radians you may still turn this frame (in a swing, GuardRules.turn_rate)
var _tilt_left := INF
var _air_t := 0.0
var _fall_speed := 0.0
var _sneak_t := 0.0
var _breath_t := 0.0
var _second_wind := false
var _cheated := false
var _last_health := -1.0

# the swing
var weapon_id := "sword"
var model_id := "sword"   # the weapon you see in your hand (Sword kinds)
var last_weapon := ""
var wdef: Dictionary = {}
var phase := Phase.READY
var phase_t := 0.0
var phase_len := 0.0
var swing := {}
var chain_i := -1
var heavy_i := -1
var chain_reset := 0.0
var attack_held := false
var released_early := false
var buffer_t := 0.0
var hits_this_swing := 0
var ready_pose := {"pos": Vector3(0.27, -0.3, -0.42), "dir": Vector3(-0.25, 0.85, -0.35)}
var guard_pose := {"pos": Vector3(0.02, -0.12, -0.42), "dir": Vector3(-0.97, 0.22, -0.1)}
var pose_from := {}
var guard_blend := 0.0
var settle_t := 0.0               # easing out of a cancelled swing into the guard
var hitstop := 0.0
var drag := 1.0
var _roll := 0.0                  # the weapon's turn in the fist, about its blade axis (radians)
var sway := Vector2.ZERO          # weapon lag behind mouse movement
var last_hand := Vector3.ZERO
var torso := Vector2.ZERO     # the torso's turn (yaw) and lean (pitch) with the swing

# what a blow does to your view
var bob_phase := 0.0
var shake := 0.0
var jolt := Vector3.ZERO      # the guard knocked back by a blocked blow (camera space), springs home
var jolt_v := Vector3.ZERO
var block_roll := 0.0         # the head tipped by a blocked blow
var lean_z := 0.0             # the head's lean into sideways movement
var impact_flash := 0.0       # a blow on the guard dims the edges of sight, as a hit reddens them
var kick_rot := Vector2.ZERO   # camera kick (pitch, yaw), decays
var hurt_flash := 0.0


func _ready() -> void:
	display_name = "You"
	team = "player"
	fighter_ready()
	add_collider(0.34, 1.8)
	head = Node3D.new()
	head.position.y = EYE
	add_child(head)
	cam = Camera3D.new()
	cam.fov = Options.fov()
	Options.changed.connect(func() -> void: cam.fov = Options.fov())
	cam.near = 0.03
	head.add_child(cam)
	cam.make_current()
	hand = Node3D.new()
	cam.add_child(hand)
	_add_fp_arms()
	equip("sword")
	make_hitbox(self, "leg", Shapes.capsule_shape(0.24, 0.7), Transform3D(Basis(), Vector3(0, 0.4, 0)))
	make_hitbox(self, "stomach", Shapes.capsule_shape(0.26, 0.52), Transform3D(Basis(), Vector3(0, 0.98, 0)))
	make_hitbox(self, "chest", Shapes.capsule_shape(0.28, 0.56), Transform3D(Basis(), Vector3(0, 1.32, 0)))
	make_hitbox(head, "head", Shapes.ball_shape(0.14))
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _weapon_key(e: InputEvent) -> String:
	for i in Weapons.ORDER.size():
		if e.is_action_pressed("weapon_%d" % (i + 1)):
			return Weapons.ORDER[i]
	return ""


## What you call the weapon in your hand: the item's name, or the moveset's without one.
func weapon_name() -> String:
	return weapon_item.display_name() if weapon_item else str(wdef.get("name", ""))


## model: the weapon you see in your hand (ItemDb "model"); the moveset's own without one.
func equip(id: String, model := "") -> void:
	if not Weapons.ALL.has(id):
		return
	if weapon_id != id and wdef.size() > 0:
		last_weapon = weapon_id
	if sword:
		sword.queue_free()
	if sweep:
		sweep.end()
	weapon_id = id
	wdef = Weapons.ALL[id]
	ready_pose = wdef.ready
	_set_guard_pose()
	model_id = model if model != "" else str(wdef.model)
	sword = Weapons.make_model(model_id)
	hand.add_child(sword)
	_roll = 0.0
	sweep = BladeSweep.new(self, sword, wdef.reach)
	if arms_rig:
		arms_rig.weapon = sword
		_left_hand()
	sweep.eye = cam
	sweep.view_reach = float(wdef.get("view_reach", 2.2))
	phase = Phase.READY
	chain_i = -1
	heavy_i = -1
	_apply_pose(ready_pose)
	say(weapon_name())


## The shield on your arm (Loadout.shield_in_use), or null: built on your left arm in first person.
func take_up_shield(it: Item) -> void:
	if it == shield_on_arm:
		return
	if fp_shield:
		fp_shield.queue_free()
		fp_shield = null
	shield_on_arm = it
	if it and cam:
		fp_shield = FPShield.new(it)
		cam.add_child(fp_shield)
		fp_shield.pose(0.0, 0.0)
	if arms_rig:
		arms_rig.left_grip = fp_shield.grip if fp_shield else null
	_left_hand()
	_set_guard_pose()


func shield_item() -> Item:
	return shield_on_arm


## What you have learned, taken into a raid (Progress.mods): more breath and quicker breath back, a
## steadier stance on the guard, a longer riposte, strength that makes light of a load.
func take_up(p: Progress) -> void:
	progress = p
	mods = p.mods()
	full_breath = GuardRules.BREATH + float(mods.breath)
	max_stamina = full_breath
	stamina = max_stamina
	breath_back_mult = float(mods.breath_back)
	rocked_mult = float(mods.rocked)
	riposte_bonus = float(mods.riposte)
	free_kg = float(mods.free_kg)


## Points into a skill by use (Progress): you are told when it grows.
func gain(skill: String, pts: float) -> void:
	if progress == null:
		return
	var up := progress.add_skill(skill, pts)
	if up != "":
		say(up)


func parry_bonus() -> float:
	return float(mods.get("parry", 0.0))


## Hard to Kill: once a raid, a blow that would kill you leaves you on a sliver of the part it hit.
func cheats_death() -> bool:
	if _cheated or not mods.get("hard_to_kill", false) or body == null:
		return false
	_cheated = true
	for p in ["head", "chest"]:
		if float(body.hp[p]) <= 0.0:
			body.hp[p] = float(body.max_hp[p]) * 0.05
	say("You should be dead")
	return true


func seen_mult() -> float:
	return float(mods.get("seen", 1.0)) * (float(mods.get("seen_crouched", 1.0)) if crouching else 1.0)


func is_crouched() -> bool:
	return crouching


func is_player_side() -> bool:
	return true


func in_a_swing() -> bool:
	return phase != Phase.READY


func swing_seen() -> Dictionary:
	if phase != Phase.WINDUP:
		return {}
	return {"id": swing.hash(), "left": float(swing.get("windup", 0.0)) - phase_t, "reach": float(wdef.get("view_reach", 2.2))}


## A side that lets you be (Standing: friendly or sworn): your blows pass through its men, so a swing
## in a crowd never turns them on you.
func spares(other: Fighter) -> bool:
	return super(other) or (other is Raider and (other as Raider).friendly)


func on_shield_split() -> void:
	say("Your shield splits and falls away")
	take_up_shield(null)
	shield_split.emit()


## With a shield the weapon stays cocked over your shoulder while the shield takes the blows.
func _set_guard_pose() -> void:
	if wdef.is_empty():
		return
	if shield_on_arm:
		guard_pose = (wdef.ready as Dictionary).duplicate()
		guard_pose.pos = (guard_pose.pos as Vector3) + SHIELD_GUARD_SHIFT
	else:
		guard_pose = (wdef.guard as Dictionary).duplicate()
		guard_pose.guardgrip = true


## Where the left hand goes along a two-handed weapon; a shield keeps it to itself.
func _off_hand() -> float:
	return 0.0 if shield_on_arm else float(OFF_HAND.get(weapon_id, 0.0))


func _left_hand() -> void:
	if arms_rig == null:
		return
	arms_rig.off_hand_at = _off_hand()
	for m in left_blocks:
		m.visible = OFF_HAND.has(weapon_id) or shield_on_arm != null
	for m in left_upper:
		m.visible = _off_hand() != 0.0


## Arms in view: block arms hung on a character skeleton, posed by IK onto the weapon grip.
func _add_fp_arms() -> void:
	var built := CharacterModel.build("Male_Ranger")
	var root: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var ap: AnimationPlayer = built[2]
	cam.add_child(root)
	# an idle keeps the skeleton updating every frame (the IK runs after it) and adds a little life
	ap.play("mx/idle")
	root.rotation.y = PI                        # the model faces +Z; the camera looks down -Z
	root.position = ARMS_AT   # shoulders a little below the eye: the forearms rise into view from below
	root.scale = Vector3.ONE * 1.15             # first-person arms run a little long, so every grip is in reach
	# block arms (the block art style): a solid sleeve, forearm and mitten fist on each arm bone
	Blocky.hide_skins(root)
	var look: Dictionary = Blocky.LOOKS.player
	# forearm and fist only: the upper arm filled the view in blocks and swings, and a block's end
	# reads as the end of a sleeve, not a cut
	for m in Blocky.body(skel, look, ["lowerarm_r", "hand_r"]):
		_fp_block(m)
	for m in Blocky.body(skel, look, ["lowerarm_l", "hand_l"]):
		_fp_block(m)
		left_blocks.append(m)
	# with both hands on a long shaft the left arm reaches past any elbow's bend, so it is drawn
	# whole: it rises from the bottom of the view rather than starting in mid-air
	for m in Blocky.body(skel, look, ["upperarm_l"]):
		_fp_block(m)
		left_upper.append(m)
	left_rest = Node3D.new()
	left_rest.position = Vector3(-0.4, -0.95, 0.05)   # one-handed: the left arm hangs down, out of view
	cam.add_child(left_rest)
	arms_rig = FPArms.new()
	arms_rig.right_target = hand
	arms_rig.left_rest = left_rest
	arms_rig.view = cam
	arms_rig.right_shoulder = ARM_SHOULDER
	skel.add_child(arms_rig)


## A first-person arm block: no shadow, never culled (posed far from rest), and it dithers away
## within a hand's breadth of the eye (an overhead swing brings the arm past the camera).
func _fp_block(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 4.0
	var mat := (m.material_override as BaseMaterial3D).duplicate() as BaseMaterial3D
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = 0.12
	mat.distance_fade_max_distance = 0.24
	m.material_override = mat


func _unhandled_input(e: InputEvent) -> void:
	if bot or frozen:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# in a swing the blow carries you: you can turn only so far each frame (GuardRules.turn_rate)
		var sens := MOUSE_SENS * Options.look()
		var turn := clampf(-e.relative.x * sens, -_turn_left, _turn_left)
		var tilt := clampf(-e.relative.y * sens * (-1.0 if Options.invert_mouse() else 1.0), -_tilt_left, _tilt_left)
		_turn_left -= absf(turn)
		_tilt_left -= absf(tilt)
		yaw += turn
		pitch = clamp(pitch + tilt, -1.45, 1.45)
		sway += e.relative   # the weapon lags behind the turn of the head
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif arena_controls and (e.is_action_pressed("restart") or (dead and e.is_action_pressed("weapon_special"))):
		Raider.tokens.clear()
		get_tree().reload_current_scene()
		return
	if dead:
		return
	elif e.is_action_pressed("thrust"):
		thrust()
	elif e.is_action_pressed("attack"):
		press_attack()
	elif e.is_action_released("attack"):
		release_attack()
	elif e.is_action_pressed("guard"):
		cancel_into_guard()
	elif arena_controls and e.is_action_pressed("swap_last") and phase == Phase.READY and last_weapon != "":
		equip(last_weapon)
	elif arena_controls and phase == Phase.READY and _weapon_key(e) != "":
		var w := _weapon_key(e)
		if w != weapon_id:
			equip(w)
	elif e.is_action_pressed("dodge"):
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if abs(v.x) > 0.3 or v.y > 0.3:
			dodge(_wish_dir())
		elif is_on_floor() and phase != Phase.CHARGE and stamina >= JUMP_BREATH * 0.5:
			spend(JUMP_BREATH)
			velocity.y = 4.3
			_jumped()


# ------------------------------------------------------------------ actions

func press_attack() -> void:
	attack_held = true
	if dead or busy or stagger_t > 0.0 or stumble_t > 0.0:
		return
	if guard_up:
		push()
		return
	if not _start_light():
		buffer_t = 0.3


func release_attack() -> void:
	attack_held = false
	if phase == Phase.WINDUP:
		released_early = true
	elif phase == Phase.CHARGE:
		if phase_t >= 0.2:
			_release_heavy()


func cancel_into_guard() -> void:
	# recovery and follow-through can be cut short by raising the guard; doing it during a
	# wind-up or a charge is a feint, and an enemy who raised his guard to meet it is baited
	if phase in [Phase.WINDUP, Phase.CHARGE]:
		feint_at = now()
	if phase in [Phase.FOLLOW, Phase.RECOVER, Phase.WINDUP, Phase.CHARGE]:
		sweep.end()
		pose_from = _current_pose()
		phase = Phase.READY
		guard_blend = 0.3
		settle_t = SETTLE_TIME   # ease from the swing into the guard


func _can_chain() -> bool:
	return phase == Phase.FOLLOW or phase == Phase.RECOVER


func _start_light() -> bool:
	if not (phase == Phase.READY or _can_chain()):
		return false
	if phase == Phase.READY and chain_reset <= 0.0:
		chain_i = -1
		heavy_i = -1
	var chain: Array = wdef.light
	chain_i = (chain_i + 1) % chain.size()
	var speed := 0.85 if _can_chain() else 1.0  # follow-ups flow faster
	_begin_swing(chain[chain_i], false, speed)
	released_early = not attack_held
	_enter(Phase.WINDUP, swing.windup)
	return true


func _begin_swing(entry: Dictionary, heavy: bool, speed: float) -> void:
	var blow := _blow_of(entry, heavy, speed)
	speed = float(blow.speed)
	var blow_type := str(blow.type)
	var kind: String = entry.cut
	swing = {
		"kind": kind, "keys": CUTS.get(kind, []), "heavy": heavy, "dmg": blow.dmg,
		"cleave": int(entry.get("cleave", 1)) + (int(mods.get("cleave", 0)) if heavy else 0), "stagger": float(entry.get("stagger", 0.6)),
		"lunge": float(entry.get("lunge", 0.0)), "pierce": bool(entry.get("pierce", false)) or blow_type == "pierce",
		"type": "pierce" if bool(entry.get("pierce", false)) else blow_type, "pen": blow.pen,
		# weight: the blade is slow to draw back and to recover, but the cut itself is quick
		"windup": float(entry.windup) * speed * WINDUP_WEIGHT,
		# the swing covers the whole arc: a quick acceleration into the blow and a follow-through
		"strike": (float(entry.strike) * STRIKE_WEIGHT + 0.12) * speed,
		"follow": (0.1 + 0.05 * float(wdef.get("weight", 1.0))) * speed, "recover": float(entry.recover) * speed * RECOVER_WEIGHT * (1.0 + ARM_WEAK * int(blow.arms)),
	}
	if (swing.keys as Array).size() == 3:
		swing.keys = _sure_grips(swing.keys)
	swing.backhand = BACKHANDS.has(kind)
	if swing.backhand:
		swing.keys = _backhand_grips(swing.keys)
	swing.roll = _strike_roll()
	hits_this_swing = 0
	pose_from = _current_pose()
	drag = 1.0


## The blow a swing will deal: its harm, its pace, how it wounds (cut, pierce or blunt: BlowRules) and
## how much armour it ignores. The moveset's numbers, scaled by the weapon you carry and its edge, a
## bad arm, a riposte, and what you have learned (Progress.mods): harm, heavier heavies, quicker
## lights, the weapon family's skill.
func _blow_of(entry: Dictionary, heavy: bool, speed: float) -> Dictionary:
	var arms := body.arms_bad() if body else 0
	if body and body.arm_bad("right"):
		speed *= 1.0 + ARM_SLOW   # as the browser version: a ruined right arm strikes a fifth slower
	var dmg := float(entry.dmg) * (1.0 - ARM_WEAK * arms)
	var blow_type := str(wdef.get("type", "cut"))
	var pen := 0.0
	if weapon_item and RIG_REF.has(weapon_id):
		var own := weapon_item.def()
		var ref := ItemDb.def(RIG_REF[weapon_id])
		dmg *= float(own.get("dmg", ref.dmg)) / float(ref.dmg) * ItemUse.edge_share(weapon_item.condition)
		speed *= float(own.get("blow", ref.blow)) / float(ref.blow)
		blow_type = BlowRules.kind_of(own)
		pen = float(own.get("pen", 0.0))
	if riposte_t > 0.0:
		speed *= 0.7
		dmg *= 1.3 + float(mods.get("riposte", 0.0))
		riposte_t = 0.0
		say("Riposte")
	var family := str(Progress.FAMILY.get(weapon_id, ""))
	dmg *= float(mods.get("harm", 1.0)) * (float(mods.get("heavy_harm", 1.0)) if heavy else 1.0)
	speed *= (1.0 if heavy else float(mods.get("light_speed", 1.0))) * float((mods.get("swing", {}) as Dictionary).get(family, 1.0))
	return {"dmg": dmg, "speed": speed, "type": blow_type, "pen": pen, "arms": arms}


## A blow costs its breath as it falls, by the weapon (GuardRules): a heavy more than twice a light,
## less with the weapon family's skill. Winding up, holding a heavy and feinting cost nothing. False
## if you were out of breath for it.
func _pay_breath() -> bool:
	var family := str(Progress.FAMILY.get(weapon_id, ""))
	var cost := GuardRules.swing_cost(_weapon_stam(), swing.heavy) * float((mods.get("swing_breath", {}) as Dictionary).get(family, 1.0))
	gain("vigor", 0.2)
	var had := stamina >= cost
	if not had:
		say("Out of breath")
	spend(cost)
	return had


## Where the grip rule is poorly defined at a key (the blade nearly along the knuckles' reference),
## the impact's grip turned with the blade instead: the fist turns only as much as the blade does.
func _sure_grips(keys: Array) -> Array:
	var ks: Array = []
	for kk in keys:
		ks.append((kk as Dictionary).duplicate())
	var d1: Vector3 = (ks[1].dir as Vector3).normalized()
	var q1 := _hand_basis(d1, ks[1].pos as Vector3).get_rotation_quaternion()
	for i in [0, 2]:
		var di: Vector3 = (ks[i].dir as Vector3).normalized()
		if _grip_sureness(di, ks[i].pos as Vector3) < GRIP_SURE:
			ks[i].q = Quaternion(d1, di) * q1
	return ks


## A backhand: the fist takes its grip at the impact and holds it through the whole cut, turning only
## as much as the blade does, so the sword travels straight instead of wheeling. The knuckles point
## straight on from the shoulder, so the wrist stays in line with the forearm (never bent back on
## itself) and the edge on the knuckle side leads the cut. At the follow-through's end, as the blade
## comes round past the hand, the fist turns with the forearm too, so the wrist finishes in line.
func _backhand_grips(keys: Array) -> Array:
	var kb: Array = []
	var k1: Dictionary = keys[1]
	var d1: Vector3 = (k1.dir as Vector3).normalized()
	var q1 := _hand_basis(d1, k1.pos as Vector3).get_rotation_quaternion()
	var along := (k1.pos as Vector3) - SHOULDER
	var kx := along - d1 * along.dot(d1)
	if kx.length() > 0.05:
		kx = kx.normalized()
		q1 = Basis(kx, d1, kx.cross(d1).normalized()).get_rotation_quaternion()
	for kk in keys:
		var k2 := (kk as Dictionary).duplicate()
		k2.q = Quaternion(d1, (k2.dir as Vector3).normalized()) * q1
		kb.append(k2)
	var k_end: Dictionary = kb[2]
	var d2: Vector3 = (k_end.dir as Vector3).normalized()
	var along2 := (k_end.pos as Vector3) - SHOULDER
	var kx2 := along2 - d2 * along2.dot(d2)
	if kx2.length() > 0.05:
		kx2 = kx2.normalized()
		k_end.q = Basis(kx2, d2, kx2.cross(d2).normalized()).get_rotation_quaternion()
	return kb


func _release_heavy() -> void:
	Fx.sound(self, "swoosh", sword.tip_point(), 2.0, 0.8)
	_enter(Phase.STRIKE, swing.strike)


func push() -> void:
	if phase != Phase.READY or stamina < PUSH_BREATH * 0.5:
		return
	spend(PUSH_BREATH * (0.5 if mods.get("shoulder", false) else 1.0))
	pose_from = _current_pose()
	guard_up = false
	_enter(Phase.PUSH, 0.32)


func _do_push_hit() -> void:
	Fx.sound(self, "thud", global_position + facing() + Vector3.UP, -2.0)
	shake = 0.12
	for f in get_tree().get_nodes_in_group("fighters"):
		var fi := f as Fighter
		if spares(fi) or fi.dead:
			continue
		var to := fi.global_position - global_position
		to.y = 0.0
		if to.length() < 2.2 and facing().dot(to.normalized()) > 0.35:
			# weight against weight (GuardRules.shove): a lighter man goes down or is knocked back, a
			# heavier one gives a step or nothing; on a raised guard it costs him breath
			fi.take_shove(self, to.normalized())


## T or the middle button: a thrust, for a weapon that has one among its blows. It finds the
## gaps in mail and plate.
func thrust() -> void:
	if dead or busy or frozen or stagger_t > 0.0 or stumble_t > 0.0 or not (phase == Phase.READY or _can_chain()):
		return
	for entry in wdef.light:
		if str(entry.get("cut", "")) == "thrust":
			_begin_swing(entry, false, 1.0)
			released_early = true
			_enter(Phase.WINDUP, swing.windup)
			return


func dodge(dir: Vector3) -> void:
	if dead or dodge_cd > 0.0 or stagger_t > 0.0 or stumble_t > 0.0 or stamina < DODGE_BREATH * 0.5:
		return
	if phase in [Phase.WINDUP, Phase.FOLLOW, Phase.RECOVER, Phase.CHARGE]:
		sweep.end()
		pose_from = _current_pose()
		_enter(Phase.RECOVER, 0.12)
	elif phase != Phase.READY:
		return
	if dir.length() < 0.1:
		dir = -facing()
	# costs breath, and each dodge in a quick chain carries you less far
	spend(DODGE_BREATH)
	var eff: float = [1.0, 0.85, 0.7, 0.55][mini(dodge_chain, 3)]
	dodge_chain += 1
	dodge_reset = 1.2
	dodge_vel = dir.normalized() * (DODGE_DIST * eff / DODGE_TIME)   # average speed over the sidestep
	gain("vigor", 1.0)
	dodge_t = DODGE_TIME
	dodge_cd = 0.45
	iframes = 0.3 * eff
	Fx.sound(self, "swoosh", global_position + Vector3.UP, -10.0, 0.6)


func _enter(p: Phase, length: float) -> void:
	if p == Phase.STRIKE:
		if not _pay_breath():
			# out of breath: the blow and what follows it come slow, and leave you open
			length *= WINDED_SWING
			swing.follow = float(swing.follow) * WINDED_SWING
			swing.recover = float(swing.recover) * WINDED_SWING
		sweep.begin()
		if swing.get("lunge", 0.0) > 0.0:
			dodge_vel = facing() * float(swing.lunge)
		Fx.sound(self, "swoosh", sword.tip_point(), -4.0, 1.25 if not swing.heavy else 0.9)
	elif phase == Phase.STRIKE:
		sweep.end()
	phase = p
	phase_t = 0.0
	phase_len = max(length, 0.01)


# ------------------------------------------------------------------ hooks

func on_blocked(heavy: bool) -> void:
	gain("guard", 1.0)
	# the blow lands on your guard: the weapon is knocked back toward you and away from the side
	# it came from, your head snaps back, you give a little ground, and steel sparks
	var strength := 1.7 if heavy else 1.0
	if last_attacker and is_instance_valid(last_attacker):
		strength *= last_attacker.weapon_weight()   # a halberd or a greatsword hits the guard harder
	var side := _blow_side()
	if side.z > 0.0:
		strength *= 1.4   # from behind: the guard is twisted round to meet it
	# it lands like a hit: the head is thrown back, sight dims at the edges, the breath is knocked
	# out of you (the shove and the stun come with it: on_stumble)
	jolt_v += Vector3(-side.x * 0.55, 0.3, 1.2) * strength
	kick_rot += Vector2(0.06, -side.x * 0.04) * strength
	shake = 0.6 * strength
	block_roll += -side.x * 0.05 * strength
	impact_flash = minf(1.0, 0.55 * strength)
	var at := _guard_contact()
	if fp_shield:
		fp_shield.knock(strength)
		Fx.sound(self, "thud", at, 4.0 if heavy else 1.0, 0.85 if heavy else 1.0)   # wood takes it, and the boss rings
		Fx.sound(self, "clang", at, -6.0 if heavy else -9.0, 0.9)
	else:
		Fx.sparks(get_parent(), at, (cam.global_position - at).normalized() + Vector3.UP * 0.4, 26 if heavy else 16)
		Fx.sound(self, "clang", at, 3.0 if heavy else 0.0, 0.82 if heavy else 1.0)
	Fx.sound(self, "thud", global_position + Vector3.UP * 1.2, -2.0 if heavy else -6.0)
	if heavy:
		voice("oof", -4.0)


func weapon_weight() -> float:
	return float(wdef.get("weight", 1.0))


func weapon_kg() -> float:
	return float(weapon_item.def().weight) if weapon_item else super()


func carried_kg() -> float:
	return load_kg + (SHOULDER_KG if mods.get("shoulder", false) else 0.0)


## Kicked or shoved by a heavier man: sent back (through the shove that carries you whatever you
## press) and staggered, the head knocked about.
func shoved(result: String, dir: Vector3) -> void:
	if result == "unmoved":
		say("Unmoved")
		return
	stagger({"down": 1.0, "away": 0.75, "step": 0.3}[result], 0.5)
	shove += dir * float(GuardRules.SHOVE_SPEED[result])
	kick_rot += Vector2(0.05, randf_range(-0.03, 0.03))
	impact_flash = maxf(impact_flash, 0.6)


func guard_factor() -> float:
	var weapon_guard := float(weapon_item.def().get("guard", 1.0)) if weapon_item else float(wdef.get("block_cost", 1.0))
	var learned := float(mods.get("guard_cost", 1.0)) * (float(mods.get("shield_cost", 1.0)) if shield_on_arm else 1.0)
	return GuardRules.guard_of(weapon_guard, shield_def()) * learned


## What a swing of the weapon in hand costs, before light or heavy (ItemDb "stam").
func _weapon_stam() -> float:
	return float(weapon_item.def().get("stam", UNARMED_STAM)) if weapon_item else UNARMED_STAM * float(wdef.get("breath", 1.0))


func on_stumble(t: float, push: Vector3) -> void:
	# rocked back on your heels: shoved, the guard pressed down toward you, the head dips; what
	# you were doing with your feet is lost
	shove += push
	walk_vel *= 0.2
	if t >= Fighter.BROKEN_STAGGER:
		reel = push * REEL_SHARE   # broken: you keep staggering back for a while, not just one shove
	jolt_v += Vector3(0.0, -0.4, 0.8) * minf(t / 0.25, 1.6)
	kick_rot += Vector2(0.03, 0.0) * minf(t / 0.25, 1.6)


## Your guard gives way (out of breath, smashed or shoved aside): the world lurches, sight dims,
## steel jars, and the breath is knocked out of you.
func on_guard_broken() -> void:
	shake = maxf(shake, 0.9)
	impact_flash = 1.0
	kick_rot += Vector2(0.09, randf_range(-0.05, 0.05))
	jolt_v += Vector3(randf_range(-0.3, 0.3), 0.4, 1.4)
	Fx.sound(self, "clang", _guard_contact(), 2.0, 0.75)
	Fx.sound(self, "thud", global_position + Vector3.UP * 1.2, 0.0)
	voice("pain", -2.0)


func on_parried(_heavy: bool) -> void:
	gain("guard", 4.0)
	# a clean parry: a crisp knock, a bright ring, more sparks, and the head barely moves
	if fp_shield:
		fp_shield.punch()
	var side := _blow_side()
	jolt_v += Vector3(-side.x * 0.3, 0.2, 0.6)
	kick_rot += Vector2(0.015, -side.x * 0.012)
	shake = 0.3
	var at := _guard_contact()
	Fx.sparks(get_parent(), at, (at - cam.global_position).normalized() + Vector3.UP * 0.5, 34)
	Fx.sound(self, "clang", at, 4.0, 1.2)


## Where the last blow came from, in camera space (x: -1 left, +1 right; z > 0 behind).
func _blow_side() -> Vector3:
	if last_attacker == null or not is_instance_valid(last_attacker):
		return Vector3(1, 0, -1)
	var local := cam.global_transform.basis.inverse() * (last_attacker.global_position - cam.global_position)
	return Vector3(signf(local.x) if absf(local.x) > 0.05 else 0.0, 0.0, signf(local.z))


## Where steel meets steel: partway up the blade.
func _guard_contact() -> Vector3:
	if fp_shield:
		return fp_shield.contact()
	return hand.global_position.lerp(sword.tip_point(), 0.55)


func on_staggered(_t: float) -> void:
	sweep.end()
	pose_from = _current_pose()
	phase = Phase.RECOIL
	phase_t = 0.0
	phase_len = 0.4


func on_hurt(heavy: bool, zone: String) -> void:
	voice("pain" if heavy else "oof")
	if zone == "leg":
		leg_hurt_t = 4.0   # a cut leg slows you for a while
	shake = 0.45 if heavy else 0.3
	hurt_flash = 1.0
	kick_rot += Vector2(0.06, randf_range(-0.05, 0.05))
	Fx.sound(self, "flesh", head.global_position, 2.0)


func on_death(_k: Fighter) -> void:
	voice("death")
	sweep.end()
	hurt_flash = 1.0


# ------------------------------------------------------------------ per frame

func _physics_process(dt: float) -> void:
	tick_fighter(dt)
	_turn_budget(dt)
	_learn_by_living(dt)
	_winded(dt)
	dodge_cd = max(0.0, dodge_cd - dt)
	dodge_reset -= dt
	if dodge_reset <= 0.0:
		dodge_chain = 0
	buffer_t = max(0.0, buffer_t - dt)
	chain_reset = max(0.0, chain_reset - dt)
	hurt_flash = max(0.0, hurt_flash - dt * 1.5)
	sway = sway.lerp(Vector2.ZERO, 1.0 - pow(0.002, dt))
	if phase == Phase.STRIKE:
		# the head goes with the blow a little: the camera leans along the cut
		var dh := hand.position - last_hand
		kick_rot += Vector2(dh.y * 0.08, -dh.x * 0.12)
	last_hand = hand.position

	if bot and bot_has_look:
		var to := bot_look_at - head.global_position
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 1.0 - pow(0.001, dt))
		pitch = lerp(pitch, atan2(to.y, Vector2(to.x, to.z).length()), 1.0 - pow(0.001, dt))
	rotation.y = yaw
	kick_rot = kick_rot.lerp(Vector2.ZERO, 1.0 - pow(0.0005, dt))
	cam.rotation.x = pitch + kick_rot.x
	_torso(dt)
	cam.rotation.y = kick_rot.y + torso.x
	cam.rotation.x += torso.y

	if dead:
		head.position.y = lerp(head.position.y, 0.35, dt * 3.0)
		cam.rotation.z = lerp(cam.rotation.z, 1.2, dt * 2.0)
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * dt
		move_and_slide()
		return

	if not bot:
		var wants_guard := Input.is_action_pressed("guard") and phase == Phase.READY and stagger_t <= 0.0 and not frozen and not busy
		_guard_held = _guard_held + dt if wants_guard else 0.0
		# a bad left arm: the guard takes a moment longer to come up (the browser version's)
		raise_guard(wants_guard and _guard_held >= (LEFT_ARM_GUARD if body and body.arm_bad("left") else 0.0))
	_move(dt)
	_swing(dt)
	_camera_feel(dt)


func _wish_dir() -> Vector3:
	if frozen:
		return Vector3.ZERO
	var v := bot_move if bot else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (transform.basis * Vector3(v.x, 0, v.y)).limit_length(1.0)


## Hardiness grows from being hurt and living; fieldcraft from moving low and unseen near men who
## would kill you (a second at a time, within SNEAK_NEAR of one who has not seen you).
func _learn_by_living(dt: float) -> void:
	if progress == null or dead:
		return
	if _last_health >= 0.0 and health < _last_health:
		gain("hardiness", (_last_health - health) * 0.08)
	_last_health = health
	_sneak_t += dt
	if _sneak_t < 1.0:
		return
	_sneak_t = 0.0
	if not crouching:
		return
	for f in get_tree().get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.dead and not r.engaged and not r.sees_target and r.global_position.distance_to(global_position) < SNEAK_NEAR:
			gain("fieldcraft", 0.15)
			return


## What you may turn this frame: all you like at rest; in a swing, as fast as GuardRules.turn_rate
## lets the blow carry you round.
func _turn_budget(dt: float) -> void:
	var rate := GuardRules.turn_rate(_turn_kind(), _turn_part(), float(wdef.get("view_reach", 2.2)))
	_turn_left = rate * dt if rate < INF else INF
	_tilt_left = _turn_left


func _turn_kind() -> String:
	if phase == Phase.CHARGE:
		return "heavy"
	return "heavy" if swing.get("heavy", false) else "light"


func _turn_part() -> String:
	match phase:
		Phase.WINDUP, Phase.CHARGE:
			return "windup"
		Phase.STRIKE, Phase.FOLLOW:
			return "strike"
		Phase.RECOVER:
			return "recover"
	return ""


## What your feet are doing in a swing, for GuardRules.footwork: "light", "heavy", "recover" or "".
func _swing_kind() -> String:
	match phase:
		Phase.CHARGE:
			return "heavy"
		Phase.WINDUP, Phase.STRIKE, Phase.FOLLOW:
			return "heavy" if swing.get("heavy", false) else "light"
		Phase.PUSH:
			return "light"
		Phase.RECOVER:
			return "recover"
	return ""


func _move(dt: float) -> void:
	_run_or_walk()
	var felt_kg := maxf(0.0, load_kg - free_kg)   # what your load is to you, past what your strength makes nothing of
	if sprinting:
		spend(RUN_BREATH * Burden.breath(felt_kg) * dt)
		gain("vigor", 0.25 * dt)
	var target := _wish_dir() * _pace(felt_kg, dt)
	# weight has momentum: the more you carry, the longer to get going, to stop and to turn
	var rate := Burden.accel(load_kg) if target.length() > walk_vel.length() else Burden.decel(load_kg)
	if not is_on_floor():
		rate *= 0.25
	var flat: Vector3
	if dodge_t > 0.0:
		# a dodge is a fixed sidestep: just far enough to clear a blow, walking paused meanwhile
		dodge_t -= dt
		var k := clampf(dodge_t / DODGE_TIME, 0.0, 1.0)
		flat = dodge_vel * (0.4 + 1.2 * k)          # quick off the mark, settling at the end
		walk_vel = walk_vel.move_toward(Vector3.ZERO, Burden.decel(load_kg) * dt)
		if dodge_t <= 0.0:
			dodge_vel = Vector3.ZERO
	else:
		walk_vel = walk_vel.move_toward(target, rate * dt)
		flat = walk_vel + dodge_vel + shove + reel   # dodge_vel here only carries a lunge; shove and reel: knocked back
		dodge_vel = dodge_vel.move_toward(Vector3.ZERO, 26.0 * dt)
	velocity.x = flat.x
	velocity.z = flat.z
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -0.5
	else:
		velocity.y -= 14.0 * dt
	move_and_slide()
	_touch_down(dt)
	var eye := EYE - (0.55 if crouching else 0.0)
	head.position.y = lerp(head.position.y, eye, 1.0 - pow(0.0001, dt))


## Crouching, or running with Shift. Winded, as in the browser version: run your breath out and you
## walk until it is back past WINDED_UNTIL (no stutter between running and walking while Shift is
## held); Second Wind gives half of it back once a raid.
func _run_or_walk() -> void:
	crouching = (not bot) and not frozen and Input.is_action_pressed("crouch")
	var wants_run := (not bot) and not frozen and not crouching and not busy and not guard_up and phase == Phase.READY and Input.is_action_pressed("sprint") and _wish_dir().length() > 0.1
	if stamina <= 0.0 and mods.get("second_wind", false) and not _second_wind:
		_second_wind = true
		stamina = max_stamina * 0.5
		say("Second wind")
	if stamina <= 0.0:
		winded = true
	elif stamina > WINDED_UNTIL:
		winded = false
	sprinting = wants_run and not winded


## How fast you go this frame: crouched, walking or running, slowed by your load (Burden), by binding
## a wound, by bad legs, by a swing's footwork (GuardRules), by your guard, a stagger or finding
## your feet, and by a cut leg.
func _pace(felt_kg: float, dt: float) -> float:
	var speed := (CROUCH if crouching else (RUN * float(mods.get("run", 1.0)) if sprinting else WALK)) * Burden.pace(felt_kg)
	if busy:
		speed *= 0.5
	if body:
		speed *= maxf(0.4, 1.0 - LEG_SLOW * body.legs_bad())
	var backwards := _wish_dir().dot(Vector3(facing().x, 0, facing().z).normalized()) < -0.3
	speed *= GuardRules.footwork(_swing_kind(), weapon_kg(), backwards)
	if guard_up:
		speed *= 0.7
	if stagger_t > 0.0:
		speed *= 0.35
	elif stumble_t > 0.0:
		speed *= STUNNED_FEET   # finding your feet after a blow on the guard
	if leg_hurt_t > 0.0:
		leg_hurt_t -= dt
		speed *= 0.7
	return speed


## Coming down after a jump or a fall: the thump of your feet, harder the further you fell.
func _touch_down(dt: float) -> void:
	if is_on_floor():
		if _air_t >= LAND_AFTER:
			_landed(_fall_speed)
		_air_t = 0.0
		_fall_speed = 0.0
	else:
		_air_t += dt
		_fall_speed = maxf(_fall_speed, -velocity.y)


func _camera_feel(dt: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and spd > 0.3:
		bob_phase += dt * (5.5 + spd * 1.6)
	var amt := clampf(spd / SPRINT, 0.0, 1.0)
	var bob := Vector3(cos(bob_phase) * 0.02, abs(sin(bob_phase)) * 0.03, 0) * amt
	shake = max(0.0, shake - dt * 1.6)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.025
	cam.position = bob + jitter
	# the guard's jolt: a stiff, damped spring back to where the hands were
	jolt_v += (-JOLT_STIFF * jolt - JOLT_DAMP * jolt_v) * dt
	jolt += jolt_v * dt
	block_roll = lerpf(block_roll, 0.0, 1.0 - pow(0.002, dt))
	reel = reel * pow(REEL_FADE, dt)
	shove = shove * pow(SHOVE_FADE, dt)
	impact_flash = maxf(0.0, impact_flash - dt * 2.2)
	# stunned on the guard: the head sags while you find your feet
	cam.position.y -= 0.06 * clampf(stumble_t / 0.3, 0.0, 1.0)
	var side_v := transform.basis.x.dot(velocity)
	# a dodge dips the head and leans into it
	var dodging := dodge_t > 0.0
	cam.position.y -= 0.07 * clampf(dodge_t / DODGE_TIME, 0.0, 1.0)
	lean_z = lerp(lean_z, -side_v * (0.02 if dodging else 0.007), 1.0 - pow(0.001, dt))
	cam.rotation.z = lean_z + block_roll


# ------------------------------------------------------------------ the sword

func _swing(dt: float) -> void:
	if hitstop > 0.0:
		hitstop -= dt   # the blade bites and holds for a moment
		return
	phase_t += dt * (drag if phase == Phase.STRIKE else 1.0)
	if fp_shield:
		fp_shield.pose(_ease(guard_blend), dt)
	var u := clampf(phase_t / phase_len, 0.0, 1.0)
	if phase != Phase.READY:
		guard_blend = 0.0   # the guard eases up again from wherever the hands are, never snaps
		if arms_rig:
			arms_rig.off_hand_at = _off_hand()
	match phase:
		Phase.READY:
			_at_the_ready(dt)
		Phase.WINDUP:
			_winding_up(u)
		Phase.CHARGE:
			_charging()
		Phase.STRIKE:
			_striking(u)
		Phase.FOLLOW:
			_following_through(u)
		Phase.RECOVER:
			_recovering(u)
		Phase.RECOIL:
			var back := ready_pose.duplicate()
			back.pos = back.pos + Vector3(0.12, 0.1, 0.15) * sin(u * PI)
			_apply_pose(_lerp_pose(pose_from, back, _ease_out(u)))
			if u >= 1.0 and stagger_t <= 0.0:
				pose_from = _current_pose()
				_enter(Phase.RECOVER, 0.15)
		Phase.PUSH:
			_pushing(u, dt)


## At the ready, the guard coming up or down (about 0.14 s to raise), easing out of a cancelled swing;
## a blow asked for while busy comes now.
func _at_the_ready(dt: float) -> void:
	guard_blend = move_toward(guard_blend, 1.0 if guard_up else 0.0, dt * 7.0)
	var idle := ready_pose.duplicate()
	idle.pos = idle.pos + Vector3(0, sin(now() * 1.7) * 0.006, 0)
	var stand := _lerp_pose(idle, guard_pose, _ease(guard_blend))
	if settle_t > 0.0:
		settle_t -= dt
		stand = _lerp_pose(pose_from, stand, _ease(1.0 - maxf(settle_t, 0.0) / SETTLE_TIME))
	_apply_pose(stand)
	if arms_rig and OFF_HAND_GUARD.has(weapon_id) and shield_on_arm == null:
		# blocking: the off hand slides up onto the blade (half-sword) instead of reaching across
		arms_rig.off_hand_at = lerpf(OFF_HAND[weapon_id], OFF_HAND_GUARD[weapon_id], _ease(guard_blend))
	if buffer_t > 0.0 and stagger_t <= 0.0 and stumble_t <= 0.0 and not guard_up:
		buffer_t = 0.0
		_start_light()


## The wind-up: heavy to get moving, rising a touch past the top before settling into it
## (anticipation). Still held at the top, it becomes a charged heavy.
func _winding_up(u: float) -> void:
	var top := _lerp_pose(pose_from, swing.keys[0], _ease(u))
	top.pos = (pose_from.pos as Vector3).lerp(swing.keys[0].pos, _ease_back(u, ANTICIPATION * weapon_weight()))
	_apply_pose(top)
	if u < 1.0:
		return
	if attack_held and not released_early:
		var hchain: Array = wdef.heavy
		heavy_i = (heavy_i + 1) % hchain.size()
		_begin_swing(hchain[heavy_i], true, 1.0)
		_enter(Phase.CHARGE, 0.25)
	else:
		_enter(Phase.STRIKE, swing.strike)


## A heavy held back: drawn a little further (not toward the face), trembling with the strain; one
## that starts on the other side from the light wind-up it grew out of crosses low in front of the
## chest, not over the top of the view. Let go, it falls.
func _charging() -> void:
	var drawn := (swing.keys[0] as Dictionary).duplicate()
	drawn.pos = drawn.pos + Vector3(0.04, 0.05, 0.03) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.002 * minf(phase_t, 1.0)
	var e := _ease_out(minf(phase_t / 0.25, 1.0))
	var held := _lerp_pose(pose_from, drawn, e)
	if (pose_from.pos as Vector3).x * (drawn.pos as Vector3).x < 0.0:
		held.pos = (held.pos as Vector3) + Vector3(0.0, -0.3, -0.12) * sin(PI * e)
	_apply_pose(held)
	if not attack_held and phase_t >= 0.2:
		_release_heavy()


## The blow: one continuous arc, swung like a person swings: speed builds into the blow, peaks as it
## meets the target (the middle of the arc), and bleeds away through the follow-through.
func _striking(u: float) -> void:
	var k: Array = swing.keys
	var t := _swing_curve(u)
	_apply_pose(_arc(k[0], k[1], k[2], t, _whip(t)))
	for h in sweep.step(get_world_3d().direct_space_state):
		_land(h)
	if phase == Phase.STRIKE and u >= 1.0:
		_enter(Phase.FOLLOW, swing.follow)


## The weapon's momentum carries the arm on past the end of the cut, and it settles back (the window
## to chain the next blow).
func _following_through(u: float) -> void:
	var k: Array = swing.keys
	var end := _arc(k[0], k[1], k[2], 1.0)
	var on := ((k[2].pos as Vector3) - (k[1].pos as Vector3)).normalized()
	end.pos = (end.pos as Vector3) + on * CARRY * weapon_weight() * sin(u * PI)
	_apply_pose(end)
	if u >= 1.0:
		pose_from = _current_pose()
		_enter(Phase.RECOVER, swing.recover)


## Back to the ready on a natural arc (the weight drops a little on the way, not a straight line), or
## straight into the next blow if one was asked for.
func _recovering(u: float) -> void:
	var back := _lerp_pose(pose_from, ready_pose, _ease(u))
	back.pos = (back.pos as Vector3) + Vector3(0.0, -RECOVER_DIP * weapon_weight(), 0.02) * sin(u * PI)
	_apply_pose(back)
	chain_reset = 0.5
	if buffer_t > 0.0:
		buffer_t = 0.0
		_start_light()
	elif u >= 1.0:
		_enter(Phase.READY, 0.0)


## A shove with the guard; held on, it becomes the push attack.
func _pushing(u: float, dt: float) -> void:
	var t := sin(minf(u * 1.4, 1.0) * PI)
	_apply_pose(_lerp_pose(guard_pose, PUSH_POSE, t))
	if phase_t - dt < 0.08 and phase_t >= 0.08:
		_do_push_hit()
	if u < 1.0:
		return
	if attack_held:
		_begin_swing(wdef.push_attack, false, 0.8)
		_enter(Phase.STRIKE, swing.strike)
	else:
		_enter(Phase.READY, 0.0)


func _land(h: Dictionary) -> void:
	var target: Fighter = h.fighter
	if hits_this_swing >= swing.cleave:
		return
	# each body the blade passes through takes it slower and blunts it
	var falloff: float = [1.0, 0.75, 0.6, 0.5, 0.45, 0.4][mini(hits_this_swing, 5)]
	var staggers: bool = swing.stagger >= 1.0
	# a man who never saw you coming (Backstab, and your fieldcraft grows by it)
	var unaware := target is Raider and not (target as Raider).engaged and (target as Raider).awareness < Senses.SUSPECT
	var harm: float = swing.dmg * falloff * ((1.0 + float(mods.get("backstab", 0.0))) if unaware else 1.0)
	var blow := Blow.new(self, harm, h.zone)
	blow.heavy = staggers or swing.heavy
	blow.kind = str(swing.get("type", "cut"))
	blow.stagger_power = swing.stagger
	blow.pen = float(swing.get("pen", 0.0))
	var result := target.receive_blow(blow)
	var point: Vector3 = h.point
	match result:
		"hit", "guardbreak":
			hits_this_swing += 1
			var family := str(Progress.FAMILY.get(weapon_id, ""))
			if family != "":
				gain(family, 3.0 if h.zone == "head" else 1.5)
			gain("might", harm * 0.04)
			if unaware:
				gain("fieldcraft", 6.0)
			if weapon_item and weapon_item.def().get("cond", false):
				weapon_item.condition = maxf(0.05, weapon_item.condition - WEAR_PER_HIT)
			hitstop = (0.1 if swing.heavy else 0.065) * (1.0 if hits_this_swing == 1 else 0.5)
			drag = 0.55 / hits_this_swing     # the edge drags through
			shake = 0.18 if swing.heavy else 0.1
			kick_rot += Vector2(-0.015, -signf(hand.position.x) * 0.02)
			Fx.blood(get_parent(), point, (point - target.global_position - Vector3.UP).normalized() + Vector3.UP * 0.3, 26 if swing.heavy else 16)
			Fx.sound(self, Fx.blow_on(target.armor), point, 3.0 if swing.heavy else 0.0)
			if target.has_method("hitstop"):
				target.hitstop(hitstop)
			if hits_this_swing >= swing.cleave:
				sweep.end()   # the blade is stopped in the last body it can pass through
		"block", "parry", "glance":
			# steel on steel (or on plate): the blade bounces back
			sweep.end()
			hitstop = 0.06
			Fx.sound(self, "clang", point, 0.0, 0.9 if result == "parry" else 1.0)
			pose_from = _current_pose()
			shake = 0.25
			kick_rot += Vector2(0.03, 0.0)
			if result == "block" or result == "glance":
				_enter(Phase.RECOIL, 0.3)


## Where the hand is now, as a pose to swing on from: its turn with a one-handed weapon (_roll) taken
## out, since _apply_pose turns the fist by _roll again (counted twice, the weapon spun round as it
## came back).
func _current_pose() -> Dictionary:
	var b := hand.transform.basis.orthonormalized()
	if _one_hand():
		b = b * Basis(Vector3.UP, -_roll)
	return {"pos": hand.position, "dir": b.y, "q": b.get_rotation_quaternion()}


## The hand's orientation for a pose: given, or (for a key pose) the grip rule for its blade
## direction. The guard is the ready grip turned with the blade by the shortest turn.
func _pose_q(p: Dictionary) -> Quaternion:
	if p.has("q"):
		return p.q
	var d: Vector3 = (p.dir as Vector3).normalized()
	if p.get("guardgrip", false):
		var dr: Vector3 = (ready_pose.dir as Vector3).normalized()
		var x := Quaternion(dr, d) * _knuckles_for(dr, ready_pose.pos as Vector3)
		x = (x - d * x.dot(d)).normalized()
		return Basis(x, d, x.cross(d).normalized()).get_rotation_quaternion()
	return _hand_basis(d, p.pos as Vector3).get_rotation_quaternion()


func _apply_pose(p: Dictionary) -> void:
	# the hand's orientation: the grip rule at key poses, turned the shortest way between them
	# (a wrist never snaps round), so the fist goes round with the weapon and nothing more
	var hb := Basis(_pose_q(p))
	var d: Vector3 = hb.y.normalized()
	var x: Vector3 = hb.x.normalized()
	var z := x.cross(d).normalized()
	# secondary motion: lag behind the mouse, and a little bob with each step
	var spd := Vector2(velocity.x, velocity.z).length()
	var step := clampf(spd / WALK, 0.0, 1.0)
	var lag := Vector3(-sway.x, sway.y, 0.0) * 0.00045
	lag = lag.limit_length(0.05)
	var bobv := Vector3(cos(bob_phase) * 0.012, -absf(sin(bob_phase)) * 0.016, 0.0) * step
	var b := Basis(x, d, z).rotated(Vector3.UP, -sway.x * 0.0012).rotated(Vector3.RIGHT, -sway.y * 0.0009)
	# a blocked blow knocks the weapon back (jolt), tipping the blade with it
	b = b.rotated(Vector3.FORWARD, -jolt.x * 2.0).rotated(Vector3.RIGHT, jolt.z * 1.5).orthonormalized()
	_lead_edge(b, d)
	if _one_hand():
		b = b * Basis(Vector3.UP, _roll)   # the fist turns with a one-handed weapon: knuckles the way its edge faces
	hand.transform = Transform3D(b, (p.pos as Vector3) + lag + bobv + jolt)


## How well the knuckle rule is defined for a blade held at a place (1: square to the knuckles'
## reference, 0: along it).
func _grip_sureness(d: Vector3, at: Vector3) -> float:
	var c := _knuckle_ref(at).normalized()
	return (c - d * c.dot(d)).length()


## Where the knuckles point for a blade held at a place: square to the blade, along _knuckle_ref.
func _knuckles_for(d: Vector3, at: Vector3) -> Vector3:
	var ref := _knuckle_ref(at)
	var x := ref - d * ref.dot(d)
	if x.length() < 0.05:
		x = Vector3.UP.cross(d)
	if x.length() < 0.1:
		x = Vector3.RIGHT
	return x.normalized()


## The fist's frame for a blade held at a place (as _apply_pose builds it, without the sway).
func _hand_basis(d: Vector3, at: Vector3) -> Basis:
	var x := _knuckles_for(d, at)
	return Basis(x, d, x.cross(d).normalized())


## The way the knuckles lead from, for a fist at a place. One-handed, on from the shoulder the arm
## hangs from (ARM_SHOULDER), leaning partway toward the side (KNUCKLE_SIDE): the wrist nearly
## straight, and the forearm comes in from the bottom corner where it is seen joining the fist
## (straight on from the shoulder it hides behind the fist). With both hands on the weapon the
## forearm comes up from below and to the side of the view (ELBOW_R), where the two-handed grip
## holds it.
func _knuckle_ref(at: Vector3) -> Vector3:
	if not _one_hand():
		return -ELBOW_R
	return (at - ARM_SHOULDER).normalized().lerp((-ELBOW_R).normalized(), KNUCKLE_SIDE)


## One hand on the weapon (the other free, or on a shield).
func _one_hand() -> bool:
	return _off_hand() == 0.0


## The turn in the fist that points the weapon's edge (its +X) along 'dir'.
func _roll_toward(b: Basis, dir: Vector3) -> float:
	var local := b.inverse() * dir
	return atan2(-local.z, local.x)


## Set once per attack, as a swordsman sets the edge in the wind-up: the edge faces the way the
## blade travels at the moment of impact, and stays there (the wrist doesn't spin the sword
## mid-cut). A sword has two edges, so it takes the smaller turn.
func _strike_roll() -> float:
	var k: Array = swing.keys
	var d: Vector3 = (k[1].dir as Vector3).normalized()
	var v: Vector3 = (k[2].pos as Vector3) - (k[0].pos as Vector3)
	var across := v - d * v.dot(d)
	if across.length() < 0.001:
		return 0.0
	var r := _roll_toward(Basis(_pose_q(k[1])), across.normalized())
	# a sword leads with whichever edge is nearer, the smaller turn (a backhand's grip already
	# turns the knuckles, and so the edge, into the cut)
	if not _one_faced() and absf(wrapf(r, -PI, PI)) > PI * 0.5:
		r = wrapf(r + PI, -PI, PI)
	return r


## Turn the weapon about its blade: into the attack's set edge angle through the wind-up and the
## cut, back to its resting place otherwise (the sword's edge along the knuckles, the axe head
## facing away from you). b: the fist before the turn. A one-handed weapon turns the fist with it
## (_apply_pose), so the knuckles face the way its edge does and the wrist stays straight; a
## two-handed one turns in the fists.
func _lead_edge(b: Basis, d: Vector3) -> void:
	if sword == null:
		return
	var dt := get_physics_process_delta_time()
	var target := _rest_roll(b, d)
	if swing.has("roll") and phase in [Phase.WINDUP, Phase.CHARGE, Phase.STRIKE, Phase.FOLLOW]:
		target = swing.roll
	elif swing.has("roll") and phase == Phase.RECOVER:
		# eased from the cut's turn to where it rests once the hand is back, not re-aimed on the way:
		# as the blade sweeps through pointing straight ahead "away from you" swings round, and the
		# weapon with it
		var ready_b := Basis(_pose_q(ready_pose))
		target = lerp_angle(swing.roll, _rest_roll(ready_b, ready_b.y), clampf(phase_t / maxf(phase_len, 0.01), 0.0, 1.0))
	_roll = lerp_angle(_roll, target, 1.0 - pow(ROLL_RATE, dt))
	sword.rotation = Vector3(0.0, 0.0 if _one_hand() else _roll, 0.0)


## Where the weapon rests in the fist b (blade d): an axe's or a hammer's head faces away from you; a
## two-handed sword settles into whichever of its two rests is nearer (it looks the same either way
## round); any other one-handed weapon sits in its natural grip.
func _rest_roll(b: Basis, d: Vector3) -> float:
	if _one_faced():
		var fwd := Vector3.FORWARD - d * Vector3.FORWARD.dot(d)
		return _roll_toward(b, fwd.normalized()) if fwd.length() > 0.05 else 0.0
	if not _one_hand() and absf(wrapf(_roll - PI, -PI, PI)) < PI * 0.5:
		return PI
	return 0.0


## A head with one side to strike with (an axe's edge, a war hammer's face): it faces away from you at
## rest and leads the blow, where a sword or a round mace head may come round either way.
func _one_faced() -> bool:
	return weapon_id == "axe" or model_id == "hammer"


func _lerp_pose(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var q := _pose_q(a).slerp(_pose_q(b), t)
	return {"pos": (a.pos as Vector3).lerp(b.pos, t), "dir": Basis(q).y, "q": q}


## Along a cut: the hand on a curve through the three keys at t; the blade's turn at tb
## (behind t early on: the wrist lags, then whips the blade through).
func _arc(a: Dictionary, b: Dictionary, c: Dictionary, t: float, tb := -1.0) -> Dictionary:
	if tb < 0.0:
		tb = t
	var p0: Vector3 = a.pos
	var p2: Vector3 = c.pos
	var p1: Vector3 = (b.pos as Vector3) * 2.0 - (p0 + p2) * 0.5
	var pos := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
	var q: Quaternion
	if tb < 0.5:
		q = _pose_q(a).slerp(_pose_q(b), tb * 2.0)
	else:
		q = _pose_q(b).slerp(_pose_q(c), tb * 2.0 - 1.0)
	return {"pos": pos, "dir": Basis(q).y, "q": q}


## Position along the arc over the swing: velocity rises smoothly from rest, peaks a little
## before halfway (the blow lands at speed), then decelerates to a stop at the end.
func _swing_curve(x: float) -> float:
	var y := pow(clampf(x, 0.0, 1.0), 0.85)
	return y * y * y * (y * (y * 6.0 - 15.0) + 10.0)   # smootherstep


## The blade's progress through a cut for the hand's progress t: behind early, caught up by the end.
func _whip(t: float) -> float:
	return pow(clampf(t, 0.0, 1.0), 1.0 + WHIP * weapon_weight())


## Ease out with an overshoot of strength s (0 = none): goes a little past 1 and settles.
func _ease_back(t: float, s: float) -> float:
	var u := t - 1.0
	return 1.0 + (s + 1.0) * u * u * u + s * u * u


## Coil into the wind-up (the view turns toward the side the blow comes from, and up for one
## from above), unwind through the cut and a little past, settle back on recovery.
func _torso(dt: float) -> void:
	var want := Vector2.ZERO
	if swing.has("keys") and (swing.keys as Array).size() == 3 and phase in [Phase.WINDUP, Phase.CHARGE, Phase.STRIKE, Phase.FOLLOW]:
		var k: Array = swing.keys
		var travel: Vector3 = (k[2].pos as Vector3) - (k[0].pos as Vector3)
		var side := clampf(travel.x * 2.0, -1.0, 1.0)
		var drop := clampf(-travel.y * 2.0, -1.0, 1.0)
		var coil := Vector2(side, drop * 0.6) * COIL * weapon_weight()
		var u := clampf(phase_t / maxf(phase_len, 0.001), 0.0, 1.0)
		match phase:
			Phase.WINDUP, Phase.CHARGE:
				want = coil
			Phase.STRIKE:
				want = coil.lerp(-coil * 0.6, _swing_curve(u))
			Phase.FOLLOW:
				want = -coil * 0.6
	torso = torso.lerp(want, 1.0 - pow(COIL_RATE, dt))


func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


## Your own footfalls: quieter crouched, louder running; mail and plate rattle as you go.
func footfall(speed: float) -> void:
	Sounds.step(self, global_position, _harness(), speed, true, crouching)
	# and men near by may hear it (Senses): crouched barely, running far, louder in armour or water
	var wet := Sounds.surface_at(global_position) == "water"
	Raider.hear_step(get_tree(), global_position, Senses.step_heard(crouching, sprinting, Burden.pace(maxf(0.0, load_kg - free_kg)), wet) * float(mods.get("heard", 1.0)))


## What your armour sounds like as you move: "plate", "mail" or "".
func _harness() -> String:
	var kit := ""
	for slot in ["body", "legs"]:
		var it: Item = worn.get(slot)
		if it:
			var id := it.id
			if id.contains("plate") or id == "brigandine":
				kit = "plate"
			elif id.contains("mail") and kit == "":
				kit = "mail"
	return kit


## Pushing off for a jump: a scuff of the feet and the gear on you shifting.
func _jumped() -> void:
	Sounds.step(self, global_position, _harness(), 4.5, true)
	Sounds.near(self, "cloth", -14.0, 1.1, Sounds.STEPS)


## Coming down: both feet, a soft thud the harder the fall, the head dipping with it.
func _landed(fall: float) -> void:
	var k := clampf((fall - 2.0) / 6.0, 0.0, 1.0)
	Sounds.step(self, global_position, _harness(), 3.0 + 4.0 * k, true)
	Sounds.near(self, "thump", lerpf(-18.0, -6.0, k), 0.8, Sounds.STEPS)
	get_tree().create_timer(0.07).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.step(self, global_position, "", 2.0 + 3.0 * k, true))
	kick_rot += Vector2(-0.015 - 0.03 * k, 0.0)
	if fall >= HARD_LANDING:
		voice("oof", -6.0)


## Winded, you hear yourself breathe.
func _winded(dt: float) -> void:
	_breath_t -= dt
	if stamina < max_stamina * 0.15 and _breath_t <= 0.0 and not dead:
		_breath_t = 1.4
		Sounds.flat(self, "breath", -8.0)
