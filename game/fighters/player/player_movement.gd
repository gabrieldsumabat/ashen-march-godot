class_name PlayerMovement
extends PlayerPart
## How the player gets about: walking, running and crouching, the pace your load, wounds, a swing's
## footwork and your guard allow, momentum, dodges and jumps, the breath they cost, and the sounds
## of your feet and your lungs. The body is the player's own CharacterBody3D; this drives it.

const CROUCH := 1.5
const STUNNED_FEET := 0.1     # how much of your pace is your own while you find your feet
const DODGE_DIST := 1.8   # metres: clear of a blow, not a leap
const DODGE_TIME := 0.3
const DODGE_CHAIN_EFFICIENCY := [1.0, 0.85, 0.7, 0.55]   # each dodge in a quick chain carries you less far
const DODGE_CHAIN_WINDOW := 1.2   # seconds after a dodge in which the next counts as chained
const DODGE_COOLDOWN := 0.45
const DODGE_IFRAMES := 0.3        # seconds clear of every blow, before the chain's efficiency
const DODGE_CANCEL_TIME := 0.12   # a swing cut short for a dodge recovers for this long
const DODGE_START := 0.4          # quick off the mark, settling at the end: speed runs from START + GAIN to START
const DODGE_GAIN := 1.2
const DODGE_DECAY := 26.0         # m/s each second a lunge or dodge slows
const DODGE_VIGOR := 1.0
const LAND_AFTER := 0.2        # seconds in the air before coming down counts as a landing
const HARD_LANDING := 7.5      # m/s falling: you grunt as you hit the ground
const DODGE_BREATH := 6.0       # breath spent by a dodge, a jump, and each second of running
const JUMP_BREATH := 5.0
const RUN_BREATH := 4.5
const WINDED_UNTIL := 12.5      # run your breath out and you cannot run again until it is back past this
const BREATH_NEEDED := 0.5      # a dodge or jump needs this share of what it costs
const JUMP_SPEED := 4.3
const GRAVITY := 14.0
const ON_FLOOR_PULL := -0.5
const AIR_CONTROL := 0.25       # share of your grip on your pace you keep in the air
const CROUCH_DROP := 0.55       # metres the eye lowers crouching
const EYE_RATE := 0.0001        # fraction of the way to the eye's height left after a second
const RUN_VIGOR := 0.25
const SECOND_WIND_SHARE := 0.5
const GUARD_PACE := 0.7
const STAGGER_PACE := 0.35
const BUSY_PACE := 0.5
const LEG_PACE := 0.7
const BACKWARDS := -0.3         # facing dot a wish this far against it is backwards
const WISH_MOVING := 0.1
const FALL_SOFT := 2.0          # m/s falling that is still a soft landing
const FALL_RANGE := 6.0         # m/s more that makes a landing as hard as it gets
const BREATHING_BELOW := 0.15   # share of your breath left under which you hear yourself
const BREATHING_EVERY := 1.4
const BREATH_VOLUME := -8.0
const STEP_NEAR := 3.0          # pitch scale of a landing: 3 + 4 * hardness
const STEP_NEAR_RANGE := 4.0
const SECOND_STEP_AFTER := 0.07
const SECOND_STEP := 2.0
const SECOND_STEP_RANGE := 3.0
const JUMP_STEP := 4.5
const JUMP_CLOTH := -14.0
const JUMP_CLOTH_PITCH := 1.1
const LAND_THUMP_QUIET := -18.0
const LAND_THUMP_LOUD := -6.0
const LAND_THUMP_PITCH := 0.8
const LAND_KICK := Vector2(-0.015, 0.0)
const LAND_KICK_RANGE := 0.03
const LAND_GRUNT := -6.0
const DODGE_SWOOSH_VOLUME := -10.0
const DODGE_SWOOSH_PITCH := 0.6

var winded := false           # you ran your breath out and it is not back past WINDED_UNTIL
var walk_vel := Vector3.ZERO
var dodge_vel := Vector3.ZERO
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_chain := 0          # consecutive dodges: each one shorter (Vermintide's dodge efficiency)
var dodge_reset := 0.0
var leg_hurt_t := 0.0
var run_spent := false         # you ran your breath out and have not let go of Shift since (runs)
var second_wind := false
var air_t := 0.0
var fall_speed := 0.0
var breath_t := 0.0


## Whether you run: Shift held and moving, not winded, and Shift let go since you last ran your
## breath out. Held through being winded, it does not start you running again the moment a little
## breath is back (which only ran it out again, and kept it there).
static func runs(wants_run: bool, is_winded: bool, spent_since: bool) -> bool:
	return wants_run and not is_winded and not spent_since


func wish_dir() -> Vector3:
	if you.frozen:
		return Vector3.ZERO
	var v := you.bot_move if you.bot else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (you.transform.basis * Vector3(v.x, 0, v.y)).limit_length(1.0)


func tick_dodge_clock(dt: float) -> void:
	dodge_cd = max(0.0, dodge_cd - dt)
	dodge_reset -= dt
	if dodge_reset <= 0.0:
		dodge_chain = 0


func move(dt: float) -> void:
	_run_or_walk()
	var felt_kg := maxf(0.0, you.load_kg - you.free_kg)   # what your load is to you, past what your strength makes nothing of
	if you.sprinting:
		you.spend(RUN_BREATH * Burden.breath(felt_kg) * dt)
		you.gain("vigor", RUN_VIGOR * dt)
	var target := wish_dir() * _pace(felt_kg, dt)
	# weight has momentum: the more you carry, the longer to get going, to stop and to turn
	var rate := Burden.accel(you.load_kg) if target.length() > walk_vel.length() else Burden.decel(you.load_kg)
	if not you.is_on_floor():
		rate *= AIR_CONTROL
	var flat: Vector3
	if dodge_t > 0.0:
		# a dodge is a fixed sidestep: just far enough to clear a blow, walking paused meanwhile
		dodge_t -= dt
		var k := clampf(dodge_t / DODGE_TIME, 0.0, 1.0)
		flat = dodge_vel * (DODGE_START + DODGE_GAIN * k)          # quick off the mark, settling at the end
		walk_vel = walk_vel.move_toward(Vector3.ZERO, Burden.decel(you.load_kg) * dt)
		if dodge_t <= 0.0:
			dodge_vel = Vector3.ZERO
	else:
		walk_vel = walk_vel.move_toward(target, rate * dt)
		flat = walk_vel + dodge_vel + you.shove + you.reel   # dodge_vel here only carries a lunge; shove and reel: knocked back
		dodge_vel = dodge_vel.move_toward(Vector3.ZERO, DODGE_DECAY * dt)
	you.velocity.x = flat.x
	you.velocity.z = flat.z
	if you.is_on_floor() and you.velocity.y <= 0.0:
		you.velocity.y = ON_FLOOR_PULL
	else:
		you.velocity.y -= GRAVITY * dt
	you.move_and_slide()
	_touch_down(dt)
	var eye := Player.EYE - (CROUCH_DROP if you.crouching else 0.0)
	you.head.position.y = lerp(you.head.position.y, eye, 1.0 - pow(EYE_RATE, dt))


## Crouching, or running with Shift. Winded, as in the browser version: run your breath out and you
## walk until it is back past WINDED_UNTIL and you have let go of Shift (no stutter between running
## and walking while it is held); Second Wind gives half of it back once a raid.
func _run_or_walk() -> void:
	you.crouching = (not you.bot) and not you.frozen and Input.is_action_pressed("crouch")
	var wants_run := (not you.bot) and not you.frozen and not you.crouching and not you.busy and not you.guard_up and you.phase == Player.Phase.READY and Input.is_action_pressed("sprint") and wish_dir().length() > WISH_MOVING
	if you.stamina <= 0.0 and you.mods.get("second_wind", false) and not second_wind:
		second_wind = true
		you.stamina = you.max_stamina * SECOND_WIND_SHARE
		you.say("Second wind")
	if you.stamina <= 0.0:
		winded = true
		run_spent = true
	elif you.stamina > WINDED_UNTIL:
		winded = false
	if not Input.is_action_pressed("sprint"):
		run_spent = false
	you.sprinting = runs(wants_run, winded, run_spent)


## How fast you go this frame: crouched, walking or running, slowed by your load (Burden), by binding
## a wound, by bad legs, by a swing's footwork (SwingPace), by your guard, a stagger or finding
## your feet, and by a cut leg.
func _pace(felt_kg: float, dt: float) -> float:
	var speed := (CROUCH if you.crouching else (Player.RUN * float(you.mods.get("run", 1.0)) if you.sprinting else Player.WALK)) * Burden.pace(felt_kg)
	if you.busy:
		speed *= BUSY_PACE
	if you.body:
		speed *= you.body.pace_mult()
	var backwards := wish_dir().dot(Vector3(you.facing().x, 0, you.facing().z).normalized()) < BACKWARDS
	speed *= SwingPace.footwork(_swing_kind(), you.weapon_kg(), backwards)
	if you.guard_up:
		speed *= GUARD_PACE
	if you.stagger_t > 0.0:
		speed *= STAGGER_PACE
	elif you.stumble_t > 0.0:
		speed *= STUNNED_FEET   # finding your feet after a blow on the guard
	if leg_hurt_t > 0.0:
		leg_hurt_t -= dt
		speed *= LEG_PACE
	return speed


## What your feet are doing in a swing, for SwingPace.footwork: "light", "heavy", "recover" or "".
func _swing_kind() -> String:
	match you.phase:
		Player.Phase.CHARGE:
			return "heavy"
		Player.Phase.WINDUP, Player.Phase.STRIKE, Player.Phase.FOLLOW:
			return "heavy" if you.swing.get("heavy", false) else "light"
		Player.Phase.PUSH:
			return "light"
		Player.Phase.RECOVER:
			return "recover"
	return ""


func dodge(dir: Vector3) -> void:
	if you.dead or dodge_cd > 0.0 or you.stagger_t > 0.0 or you.stumble_t > 0.0 or you.stamina < DODGE_BREATH * BREATH_NEEDED:
		return
	if you.phase in [Player.Phase.WINDUP, Player.Phase.FOLLOW, Player.Phase.RECOVER, Player.Phase.CHARGE]:
		you.sweep.end()
		you.pose_from = you.placed
		you.swings.enter(Player.Phase.RECOVER, DODGE_CANCEL_TIME)
	elif you.phase != Player.Phase.READY:
		return
	if dir.length() < WISH_MOVING:
		dir = -you.facing()
	# costs breath, and each dodge in a quick chain carries you less far
	you.spend(DODGE_BREATH)
	var eff: float = DODGE_CHAIN_EFFICIENCY[mini(dodge_chain, DODGE_CHAIN_EFFICIENCY.size() - 1)]
	dodge_chain += 1
	dodge_reset = DODGE_CHAIN_WINDOW
	dodge_vel = dir.normalized() * (DODGE_DIST * eff / DODGE_TIME)   # average speed over the sidestep
	you.gain("vigor", DODGE_VIGOR)
	dodge_t = DODGE_TIME
	dodge_cd = DODGE_COOLDOWN
	you.iframes = DODGE_IFRAMES * eff
	Fx.sound(you, "swoosh", you.global_position + Vector3.UP, DODGE_SWOOSH_VOLUME, DODGE_SWOOSH_PITCH)


## Space with no direction held: a jump, on the ground and not in the middle of a charged blow.
func jump() -> void:
	if you.is_on_floor() and you.phase != Player.Phase.CHARGE and you.stamina >= JUMP_BREATH * BREATH_NEEDED:
		you.spend(JUMP_BREATH)
		you.velocity.y = JUMP_SPEED
		_jumped()


## Coming down after a jump or a fall: the thump of your feet, harder the further you fell.
func _touch_down(dt: float) -> void:
	if you.is_on_floor():
		if air_t >= LAND_AFTER:
			_landed(fall_speed)
		air_t = 0.0
		fall_speed = 0.0
	else:
		air_t += dt
		fall_speed = maxf(fall_speed, -you.velocity.y)


## Your own footfalls: quieter crouched, louder running; mail and plate rattle as you go.
func footfall(speed: float) -> void:
	Sounds.step(you, you.global_position, _harness(), speed, true, you.crouching)
	# and men near by may hear it (Senses): crouched barely, running far, louder in armour or water
	var wet := Sounds.surface_at(you.global_position) == "water"
	RaiderSenses.hear_step(you.get_tree(), you.global_position, Senses.step_heard(you.crouching, you.sprinting, Burden.pace(maxf(0.0, you.load_kg - you.free_kg)), wet) * float(you.mods.get("heard", 1.0)))


## What your armour sounds like as you move: "plate", "mail" or "".
func _harness() -> String:
	var kit := ""
	for slot in ["body", "legs"]:
		var it: Item = you.worn.get(slot)
		if it:
			var id := it.id
			if id.contains("plate") or id == "brigandine":
				kit = "plate"
			elif id.contains("mail") and kit == "":
				kit = "mail"
	return kit


## Pushing off for a jump: a scuff of the feet and the gear on you shifting.
func _jumped() -> void:
	Sounds.step(you, you.global_position, _harness(), JUMP_STEP, true)
	Sounds.near(you, "cloth", JUMP_CLOTH, JUMP_CLOTH_PITCH, Sounds.STEPS)


## Coming down: both feet, a soft thud the harder the fall, the head dipping with it.
func _landed(fall: float) -> void:
	var k := clampf((fall - FALL_SOFT) / FALL_RANGE, 0.0, 1.0)
	Sounds.step(you, you.global_position, _harness(), STEP_NEAR + STEP_NEAR_RANGE * k, true)
	Sounds.near(you, "thump", lerpf(LAND_THUMP_QUIET, LAND_THUMP_LOUD, k), LAND_THUMP_PITCH, Sounds.STEPS)
	you.get_tree().create_timer(SECOND_STEP_AFTER).timeout.connect(func() -> void:
		if is_instance_valid(you):
			Sounds.step(you, you.global_position, "", SECOND_STEP + SECOND_STEP_RANGE * k, true))
	you.kick_rot += Vector2(LAND_KICK.x - LAND_KICK_RANGE * k, LAND_KICK.y)
	if fall >= HARD_LANDING:
		you.voice("oof", LAND_GRUNT)


## Winded, you hear yourself breathe.
func hear_own_breath(dt: float) -> void:
	breath_t -= dt
	if you.stamina < you.max_stamina * BREATHING_BELOW and breath_t <= 0.0 and not you.dead:
		breath_t = BREATHING_EVERY
		Sounds.flat(you, "breath", BREATH_VOLUME)
