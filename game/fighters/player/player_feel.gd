class_name PlayerFeel
extends RefCounted
## What a blow does to the player's view and body: the head thrown back by a blow on the guard, the
## world lurching when the guard breaks, the kick of a hit, the shove and reel of a stagger, and the
## camera that carries all of it (step bob, shake, the guard's jolt springing home, the lean into a
## dodge or a thrust). The rules decide what happened (Fighter); this is how it feels.

const SPRINT := 6.0           # (head-bob scale only)
const REEL_SHARE := 0.45
const REEL_FADE := 0.05       # fraction of the reel left after a second
const SHOVE_FADE := 0.007     # fraction of the shove left after a second (gone in about a fifth)
const JOLT_STIFF := 260.0
const JOLT_DAMP := 22.0
const LEAN_RATE := 0.00001    # how quickly the eye follows a thrust in and out (fraction left per second)
const KICK_RATE := 0.0005     # fraction of the camera's kick left after a second
const HURT_LEG_TIME := 4.0    # a cut leg slows you for this long
const GUARD_JOLT := Vector3(-0.55, 0.3, 1.2)   # a blow on the guard throws the weapon (x: away from its side)
const GUARD_KICK := Vector2(0.06, -0.04)
const GUARD_SHAKE := 0.6
const GUARD_ROLL := 0.05
const GUARD_FLASH := 0.55
const HEAVY_BLOCK := 1.7      # a heavy blow lands on the guard this much harder
const BEHIND_BLOCK := 1.4     # and so does one from behind: the guard is twisted round to meet it
const SHIELD_KNOCK_MAX := 1.5
const BLOCK_RINGS_HEAVY := 26     # sparks off a guard that stops a heavy blow, and a light
const BLOCK_RINGS_LIGHT := 16
const BLOCK_SPARK_HEAVY := 3.0
const BLOCK_SPARK_SCALE_HEAVY := 0.82
const PARRY_JOLT := Vector3(-0.3, 0.2, 0.6)
const PARRY_KICK := Vector2(0.015, -0.012)
const PARRY_SHAKE := 0.3
const PARRY_SPARKS := 34
const PARRY_SPARK_SPEED := 4.0
const PARRY_SPARK_SCALE := 1.2
const STUMBLE_JOLT := Vector3(0.0, -0.4, 0.8)
const STUMBLE_KICK := Vector2(0.03, 0.0)
const STUMBLE_SCALE := 0.25    # seconds of stumble that make a full stumble
const STUMBLE_MAX := 1.6
const STUMBLE_LOSS := 0.2      # how much of your footing a stumble leaves you
const BROKEN_SHAKE := 0.9
const BROKEN_KICK := 0.09
const BROKEN_KICK_SIDE := 0.05
const BROKEN_JOLT := Vector3(0.3, 0.4, 1.4)
const HURT_SHAKE_HEAVY := 0.45
const HURT_SHAKE_LIGHT := 0.3
const HURT_KICK := 0.06
const HURT_KICK_SIDE := 0.05
const SHOVED_IMPACT := 0.6
const SHOVED_KICK := 0.05
const SHOVED_KICK_SIDE := 0.03
const SHOVED_DOWN := {"down": 1.0, "away": 0.75, "step": 0.3}
const SHOVED_STAGGER_POWER := 0.5
const STRIKE_LEAN_UP := 0.08     # the head goes with a blow: the camera leans along the cut
const STRIKE_LEAN_SIDE := 0.12
const HIT_BLADE_PICK := 0.55     # where along the blade steel meets steel on a guard
const BOB_STEP := 5.5
const BOB_SPEED := 1.6
const BOB_MOVING := 0.3          # metres a second before the head bobs
const BOB_AMPLITUDE := Vector2(0.02, 0.03)
const SHAKE_FADE := 1.6
const SHAKE_JITTER := 0.025
const ROLL_FADE := 0.002
const FLASH_FADE := 2.2
const SAG := 0.06                # metres the head sags while you find your feet
const SAG_TIME := 0.3
const DODGE_DIP := 0.07
const LEAN_DODGE := 0.02
const LEAN_WALK := 0.007
const LEAN_FOLLOW := 0.001

var you: Player
var jolt_v := Vector3.ZERO       # the speed of the guard's jolt, which springs it home
var block_roll := 0.0            # the head tipped by a blocked blow
var lean_z := 0.0                # the head's lean into sideways movement
var lean_in := 0.0               # metres the eye has gone forward with a thrust (Stroke.leant_in)
var last_hand := Vector3.ZERO


func _init(player: Player) -> void:
	you = player


func on_blocked(heavy: bool) -> void:
	you.gain("guard", 1.0)
	# the blow lands on your guard: the weapon is knocked back toward you and away from the side
	# it came from, your head snaps back, you give a little ground, and steel sparks
	var strength := HEAVY_BLOCK if heavy else 1.0
	if you.last_attacker and is_instance_valid(you.last_attacker):
		strength *= you.last_attacker.weapon_weight()   # a halberd or a greatsword hits the guard harder
	var side := blow_side()
	if side.z > 0.0:
		strength *= BEHIND_BLOCK
	# it lands like a hit: the head is thrown back, sight dims at the edges, the breath is knocked
	# out of you (the shove and the stun come with it: on_stumble)
	jolt_v += Vector3(side.x * GUARD_JOLT.x, GUARD_JOLT.y, GUARD_JOLT.z) * strength
	you.kick_rot += Vector2(GUARD_KICK.x, side.x * GUARD_KICK.y) * strength
	you.shake = GUARD_SHAKE * strength
	block_roll += -side.x * GUARD_ROLL * strength
	you.impact_flash = minf(1.0, GUARD_FLASH * strength)
	var at := guard_contact()
	if you.shield_on_arm:
		you.posing.shield_knock = minf(SHIELD_KNOCK_MAX, strength)
	Fx.stopped(you, at, (you.cam.global_position - at).normalized() + Vector3.UP * 0.4, you.guard_rings(), BLOCK_RINGS_HEAVY if heavy else BLOCK_RINGS_LIGHT, BLOCK_SPARK_HEAVY if heavy else 0.0, BLOCK_SPARK_SCALE_HEAVY if heavy else 1.0)
	Fx.sound(you, "thud", you.global_position + Vector3.UP * 1.2, -2.0 if heavy else -6.0)
	if heavy:
		you.voice("oof", -4.0)


func on_parried() -> void:
	you.gain("guard", 4.0)
	# a clean parry: the head barely moves; steel on steel, a bright ring and more sparks
	if you.shield_on_arm:
		you.posing.shield_punch = 1.0
	var side := blow_side()
	jolt_v += Vector3(side.x * PARRY_JOLT.x, PARRY_JOLT.y, PARRY_JOLT.z)
	you.kick_rot += Vector2(PARRY_KICK.x, side.x * PARRY_KICK.y)
	you.shake = PARRY_SHAKE
	var at := guard_contact()
	Fx.stopped(you, at, (at - you.cam.global_position).normalized() + Vector3.UP * 0.5, you.guard_rings(), PARRY_SPARKS, PARRY_SPARK_SPEED, PARRY_SPARK_SCALE)


## Rocked back on your heels: shoved, the guard pressed down toward you, the head dips; what you
## were doing with your feet is lost.
func on_stumble(t: float, push: Vector3) -> void:
	you.shove += push
	you.legs.walk_vel *= STUMBLE_LOSS
	if t >= GuardRules.BROKEN_STAGGER:
		you.reel = push * REEL_SHARE   # broken: you keep staggering back for a while, not just one shove
	jolt_v += STUMBLE_JOLT * minf(t / STUMBLE_SCALE, STUMBLE_MAX)
	you.kick_rot += STUMBLE_KICK * minf(t / STUMBLE_SCALE, STUMBLE_MAX)


## Your guard gives way (out of breath, smashed or shoved aside): the world lurches, sight dims,
## steel jars, and the breath is knocked out of you.
func on_guard_broken() -> void:
	you.shake = maxf(you.shake, BROKEN_SHAKE)
	you.impact_flash = 1.0
	you.kick_rot += Vector2(BROKEN_KICK, randf_range(-BROKEN_KICK_SIDE, BROKEN_KICK_SIDE))
	jolt_v += Vector3(randf_range(-BROKEN_JOLT.x, BROKEN_JOLT.x), BROKEN_JOLT.y, BROKEN_JOLT.z)
	Fx.sound(you, "clang" if you.guard_rings() else "knock", guard_contact(), 2.0, 0.75)
	Fx.sound(you, "thud", you.global_position + Vector3.UP * 1.2, 0.0)
	you.voice("pain", -2.0)


func on_hurt(heavy: bool, zone: String) -> void:
	you.torch_out = false   # a blow that lands knocks the torch down
	you.voice("pain" if heavy else "oof")
	if zone == "leg":
		you.legs.leg_hurt_t = HURT_LEG_TIME
	you.shake = HURT_SHAKE_HEAVY if heavy else HURT_SHAKE_LIGHT
	you.hurt_flash = 1.0
	you.kick_rot += Vector2(HURT_KICK, randf_range(-HURT_KICK_SIDE, HURT_KICK_SIDE))
	Fx.sound(you, "flesh", you.head.global_position, 2.0)


## Kicked or shoved by a heavier man: sent back (through the shove that carries you whatever you
## press) and staggered, the head knocked about.
func shoved(result: String, dir: Vector3) -> void:
	if result == "unmoved":
		you.say("Unmoved")
		return
	you.stagger(float(SHOVED_DOWN[result]), SHOVED_STAGGER_POWER)
	you.shove += dir * float(ShoveRules.SHOVE_SPEED[result])
	you.kick_rot += Vector2(SHOVED_KICK, randf_range(-SHOVED_KICK_SIDE, SHOVED_KICK_SIDE))
	you.impact_flash = maxf(you.impact_flash, SHOVED_IMPACT)


## Where the last blow came from, in camera space (x: -1 left, +1 right; z > 0 behind).
func blow_side() -> Vector3:
	if you.last_attacker == null or not is_instance_valid(you.last_attacker):
		return Vector3(1, 0, -1)
	var local := you.cam.global_transform.basis.inverse() * (you.last_attacker.global_position - you.cam.global_position)
	return Vector3(signf(local.x) if absf(local.x) > 0.05 else 0.0, 0.0, signf(local.z))


## Where steel meets steel: partway up the blade, or the middle of the shield's face.
func guard_contact() -> Vector3:
	var at := you.view.grip.global_position.lerp(you.sword.tip_point(), HIT_BLADE_PICK)
	if you.view.shield and is_instance_valid(you.view.shield):
		at = you.view.shield.to_global(you.view.shield.face)
	# both are drawn through the lens: the sparks fly from where they are seen to be
	return you.cam.global_transform * ViewHold.seen_at(you.cam.global_transform.affine_inverse() * at, you.cam.fov)


## The head goes with the blow a little: the camera leans along the cut.
func lean_with_blow() -> void:
	if you.phase == Player.Phase.STRIKE:
		var dh := you.view.grip.position - last_hand
		you.kick_rot += Vector2(dh.y * STRIKE_LEAN_UP, -dh.x * STRIKE_LEAN_SIDE)
	last_hand = you.view.grip.position


func kick_home(dt: float) -> void:
	you.kick_rot = you.kick_rot.lerp(Vector2.ZERO, 1.0 - pow(KICK_RATE, dt))


func camera_feel(dt: float) -> void:
	var spd := Vector2(you.velocity.x, you.velocity.z).length()
	if you.is_on_floor() and spd > BOB_MOVING:
		you.bob_phase += dt * (BOB_STEP + spd * BOB_SPEED)
	var amt := clampf(spd / SPRINT, 0.0, 1.0)
	var bob := Vector3(cos(you.bob_phase) * BOB_AMPLITUDE.x, abs(sin(you.bob_phase)) * BOB_AMPLITUDE.y, 0) * amt
	you.shake = max(0.0, you.shake - dt * SHAKE_FADE)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * you.shake * SHAKE_JITTER
	you.cam.position = bob + jitter
	# the guard's jolt: a stiff, damped spring back to where the hands were
	jolt_v += (-JOLT_STIFF * you.jolt - JOLT_DAMP * jolt_v) * dt
	you.jolt += jolt_v * dt
	block_roll = lerpf(block_roll, 0.0, 1.0 - pow(ROLL_FADE, dt))
	you.reel = you.reel * pow(REEL_FADE, dt)
	you.shove = you.shove * pow(SHOVE_FADE, dt)
	you.impact_flash = maxf(0.0, you.impact_flash - dt * FLASH_FADE)
	# stunned on the guard: the head sags while you find your feet
	you.cam.position.y -= SAG * clampf(you.stumble_t / SAG_TIME, 0.0, 1.0)
	var side_v := you.transform.basis.x.dot(you.velocity)
	# a dodge dips the head and leans into it
	var dodging := you.legs.dodge_t > 0.0
	you.cam.position.y -= DODGE_DIP * clampf(you.legs.dodge_t / PlayerMovement.DODGE_TIME, 0.0, 1.0)
	lean_z = lerp(lean_z, -side_v * (LEAN_DODGE if dodging else LEAN_WALK), 1.0 - pow(LEAN_FOLLOW, dt))
	you.cam.rotation.z = lean_z + block_roll
	lean_in = lerpf(lean_in, _leaning_in(), 1.0 - pow(LEAN_RATE, dt))
	you.cam.position.z -= lean_in


## How far you lean into the blow in hand: with a thrust as it is driven home and held there, and
## not at all with a cut.
func _leaning_in() -> float:
	if you.phase not in [Player.Phase.STRIKE, Player.Phase.FOLLOW] or str(you.swing.get("kind", "")) != "thrust":
		return 0.0
	return Stroke.leant_in(you.swing.keys, you.placed)
