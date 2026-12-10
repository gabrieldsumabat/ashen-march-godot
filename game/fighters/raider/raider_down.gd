class_name RaiderDown
extends RaiderPart
## A man knocked down: shoved by a much heavier man he goes down (his set's "fall_back" lays him
## on his back, as it does a dying man), lies a moment, then gets up (its "rise": MoveBook). Down,
## he can neither swing nor guard: it is your moment.

const FALL_TIME := 0.83        # seconds he takes to fall
const LIE_TIME := 0.6          # and lies there
const RISE_PACE := 1.3         # times its own speed his "rise" is played at
const RISE_TIME := MoveKeys.RISE / RISE_PACE
const BODY_LANDS_AFTER := 0.35 # seconds after the shove that his body is heard to hit the ground
const SWINGS_AFTER := 0.4      # seconds back on his feet before his next blow

var _rising := false


## He goes down, sent the way the shove pushed him (dir).
func knock_down(dir: Vector3) -> void:
	man.blows.drop()
	man.raise_guard(false)
	man.block_at = -1.0
	man.say("Knocked down")
	man.voice("oof")
	man.set_state(RaiderState.DOWN)
	_rising = false
	man.stagger_t = FALL_TIME + LIE_TIME + RISE_TIME
	man.velocity += dir * float(ShoveRules.SHOVE_SPEED.down)
	man.play(man.gait + "fall_back", Blend.FELLED, 1.0)
	var who := man
	man.get_tree().create_timer(BODY_LANDS_AFTER).timeout.connect(func() -> void:
		if is_instance_valid(who) and not who.dead:
			Sounds.bodyfall(who.get_parent(), who.global_position, Sounds.kit_of(who.armor)))


## A frame of him down: falling, lying, then getting up; back on his feet he is himself again.
func lie(dt: float) -> void:
	man.walk(Vector3.ZERO, dt)
	if not _rising and man.state_t >= FALL_TIME + LIE_TIME:
		_rising = true
		man.play(man.gait + "rise", Blend.SETTLE, 1.0)
		man.ap.speed_scale = RISE_PACE
	if man.state_t >= FALL_TIME + LIE_TIME + RISE_TIME:
		man.ap.speed_scale = 1.0
		man.back_to_idle(Blend.EASE)
		man.next_attack = maxf(man.next_attack, Fighter.now() + SWINGS_AFTER)
