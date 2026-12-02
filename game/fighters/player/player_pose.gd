class_name PlayerPose
extends RefCounted
## Where the player's weapon, shield, torch and arms are in view. A move (ViewMoves, Stroke) says
## where the weapon is placed; this adds what the body does on top (a step's bob, a blow's jolt),
## places the shield on the guard and the torch in the left hand, and turns the torso into a
## blow. The swing decides which move; this puts it on screen.

const TORCH_UP := 4.5         # a torch comes up in a little under a quarter of a second
const TORCH_DOWN := 9.0       # and is out of the way of a blow or a guard in half that
const SHIELD_PUNCH := 0.14    # metres your shield goes out to meet a blow in a parry
const SHIELD_KNOCK := 0.07    # metres a blow knocks it back toward you
const SHIELD_TIP := 0.12      # radians a blow tips it
const SHIELD_PUNCH_RATE := 5.0   # how quickly the shield comes back from a parry, per second
const SHIELD_KNOCK_RATE := 6.0
const SHIELD_ABOVE_FALLBACK := 0.37
const TORCH_DOWN_GUARD := 0.05   # a torch is out of the way once the guard is this far up
const COIL := 0.05            # radians the torso (and view) turns into a wind-up
const COIL_RATE := 0.0005     # how quickly it follows (fraction left per second)
const COIL_UNWIND := 0.6      # how far the torso unwinds the other way through the cut
const COIL_DROP := 0.6        # how much of a blow's drop lifts or lowers the view
const COIL_REACH := 2.0       # what a blow's travel is scaled by to make the turn of the view
const STEP_BOB := Vector3(0.0085, 0.0115, 0.0)   # metres the weapon bobs with a step, across and down
const TORCH_BOB := 1.4        # the torch bobs this much more than the weapon
const JOLT_TURN := 2.0        # how far a jolt turns the weapon across, and
const JOLT_PITCH := 1.5       # and tips it up
const FALLBACK_SCREEN := Vector2(16, 9)
const IDLE_SWAY := 0.004      # metres the weapon sways at the ready
const IDLE_SWAY_RATE := 1.7
const RECOIL_SHIFT := Vector3(0.08, 0.06, 0.1)   # how far a recoil throws the weapon back

var you: Player
var shield_punch := 0.0          # your shield out to meet a blow (a parry), 1 easing to 0
var shield_knock := 0.0          # your shield knocked back by a blow, easing to 0


func _init(player: Player) -> void:
	you = player


## A stance of the hold your weapon is in (ViewMoves): the weapon placed.
func stance(called: String) -> Dictionary:
	return ViewMoves.stance(you.hold, called)


## Where your weapon is on guard. Behind a shield it stays cocked by your shoulder while the
## shield takes the blows.
func guard_stance() -> Dictionary:
	if you.shield_on_arm and (ViewMoves.STANCES[you.hold] as Dictionary).has("guard_behind_shield"):
		return stance("guard_behind_shield")
	return stance("guard")


## A placed weapon moved bodily by so much, in the eye's frame.
func shifted(of: Dictionary, by: Vector3) -> Dictionary:
	return ViewMoves.nudged(of, Transform3D(Basis.IDENTITY, by))


## The weapon at the ready, swaying a little.
func idle_stance() -> Dictionary:
	return shifted(stance("ready"), Vector3(0, sin(Fighter.now() * IDLE_SWAY_RATE) * IDLE_SWAY, 0))


## The weapon thrown back by a recoil, u of the way through it.
func recoil_stance(u: float) -> Dictionary:
	return shifted(stance("ready"), RECOIL_SHIFT * sin(u * PI))


## Where the shield on your arm is: lowered, raised with your guard, out a little further in a
## parry, knocked back and tipped by a blow.
func shield_place() -> Transform3D:
	if you.view.shield == null or not is_instance_valid(you.view.shield):
		return Transform3D.IDENTITY
	var at := ViewMoves.shield(ease_in_out(you.guard_blend), float(ShieldModel.ABOVE.get(you.view.shield.shape, SHIELD_ABOVE_FALLBACK)))
	at.origin += Vector3(0.0, 0.0, -SHIELD_PUNCH * shield_punch + SHIELD_KNOCK * shield_knock)
	at.basis = Basis(Vector3.RIGHT, SHIELD_TIP * shield_knock) * at.basis
	return at


## The shield comes back from a parry or a knock.
func ease_shield(dt: float) -> void:
	shield_punch = move_toward(shield_punch, 0.0, dt * SHIELD_PUNCH_RATE)
	shield_knock = move_toward(shield_knock, 0.0, dt * SHIELD_KNOCK_RATE)


## Puts on the arms you see what you are wearing (worn): your own skin, and over it the sleeves
## of whatever is on your body. Call it again when that changes.
func dress_arms() -> void:
	if you.view == null:
		return
	var ids := {}
	for slot: String in you.worn:
		if you.worn[slot] != null:
			ids[slot] = str((you.worn[slot] as Item).id)
	you.view.dress(ids)


func torch_wanted() -> bool:
	if not you.torch_out or you.dead:
		return false
	if you.hold == ViewHold.ONE_HAND:
		return true
	return you.phase == Player.Phase.READY and not you.guard_up and you.guard_blend < TORCH_DOWN_GUARD


## Brings the torch up or down a step, taking it into the hand as it starts up and giving the
## hand back as it comes to rest.
func carry_torch(dt: float) -> void:
	var wanted := torch_wanted()
	you.torch_raised = move_toward(you.torch_raised, 1.0 if wanted else 0.0, dt * (TORCH_UP if wanted else TORCH_DOWN))
	you.view.light_torch(you.torch_raised > 0.0)


## Puts the weapon where a move has it (the weapon placed: ViewMoves) with what your body adds on
## top: it bobs with each step, and is knocked back and tipped by a blow on your guard. Your shield
## goes where the guard has it, and your arms follow both (ViewModel).
##
## Turning your head adds nothing: the weapon and the arms are fixed in the view, as they are fixed
## to you. They once lagged a turn, shifted and swung about the grip by how fast you turned, and
## the arms, worked back from the hands afresh, went with them: "turning my screen results in my
## arms moving all over. The arms should be in a fixed location" (the user, 2026-12-01).
func apply(to: Dictionary) -> void:
	you.placed = to
	var grip: Vector3 = (to.at as Transform3D).origin
	var step := clampf(Vector2(you.velocity.x, you.velocity.z).length() / Player.WALK, 0.0, 1.0)
	var bob := Vector3(cos(you.bob_phase) * STEP_BOB.x, -absf(sin(you.bob_phase)) * STEP_BOB.y, STEP_BOB.z) * step
	var turn := Basis.IDENTITY.rotated(Vector3.FORWARD, -you.jolt.x * JOLT_TURN).rotated(Vector3.RIGHT, you.jolt.z * JOLT_PITCH).orthonormalized()
	var about_grip := Transform3D(Basis.IDENTITY, grip + bob + you.jolt) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -grip)
	var size := you.get_viewport().get_visible_rect().size if you.is_inside_tree() else FALLBACK_SCREEN
	var torch_place := ViewMoves.torch(you.torch_raised)
	torch_place.origin += bob * TORCH_BOB
	you.view.pose(ViewMoves.nudged(to, about_grip), shield_place(), size.x / maxf(size.y, 1.0), torch_place, you.torch_raised)


## Ease out with an overshoot of strength s (0 = none): goes a little past 1 and settles.
static func ease_back(t: float, s: float) -> float:
	var u := t - 1.0
	return 1.0 + (s + 1.0) * u * u * u + s * u * u


static func ease_in_out(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


static func ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


## Coil into the wind-up (the view turns toward the side the blow comes from, and up for one
## from above), unwind through the cut and a little past, settle back on recovery.
func turn_torso(dt: float) -> void:
	var want := Vector2.ZERO
	if you.swing.has("keys") and (you.swing.keys as Array).size() >= 3 and you.phase in [Player.Phase.WINDUP, Player.Phase.CHARGE, Player.Phase.STRIKE, Player.Phase.FOLLOW]:
		var k: Array = you.swings.drawn_toward()
		var travel: Vector3 = (k[2].at as Transform3D).origin - (k[0].at as Transform3D).origin
		var side := clampf(travel.x * COIL_REACH, -1.0, 1.0)
		var drop := clampf(-travel.y * COIL_REACH, -1.0, 1.0)
		var coil := Vector2(side, drop * COIL_DROP) * COIL * you.weapon_weight()
		var u := clampf(you.phase_t / maxf(you.phase_len, 0.001), 0.0, 1.0)
		match you.phase:
			Player.Phase.WINDUP, Player.Phase.CHARGE:
				want = coil
			Player.Phase.STRIKE:
				want = coil.lerp(-coil * COIL_UNWIND, Stroke.swung(u))
			Player.Phase.FOLLOW:
				want = -coil * COIL_UNWIND
	you.torso = you.torso.lerp(want, 1.0 - pow(COIL_RATE, dt))
