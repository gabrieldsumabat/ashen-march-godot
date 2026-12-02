class_name PlayerInput
extends RefCounted
## What the player's hands and mouse do: looking round (and how far a blow lets you turn), the keys
## that start a blow, a guard, a dodge or a jump, the guard held down through a swing, and the bot
## that plays the player in the arena. The keys call the player's own actions; nothing here moves
## the body.

const MOUSE_SENS := 0.0022
const PITCH_LIMIT := 1.45         # radians you may look up or down
const DODGE_LEAN := 0.3           # how far a direction must be pressed for Space to dodge that way, not jump
const CHARGE_TURN_KIND := "heavy"
const BOT_LOOK_RATE := 0.001      # fraction of the way to its target the bot's gaze has left after a second

var you: Player
var turn_left := INF   # radians you may still turn this frame (in a swing, SwingPace.turn_rate)
var tilt_left := INF
var guard_held := 0.0  # how long you have held your guard up for


func _init(player: Player) -> void:
	you = player


func handle(e: InputEvent) -> void:
	if you.bot or you.frozen:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# in a swing the blow carries you: you can turn only so far each frame (SwingPace.turn_rate)
		var sens := MOUSE_SENS * Options.look()
		var turn := clampf(-e.relative.x * sens, -turn_left, turn_left)
		var tilt := clampf(-e.relative.y * sens * (-1.0 if Options.invert_mouse() else 1.0), -tilt_left, tilt_left)
		turn_left -= absf(turn)
		tilt_left -= absf(tilt)
		you.yaw += turn
		you.pitch = clamp(you.pitch + tilt, -PITCH_LIMIT, PITCH_LIMIT)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif you.arena_controls and (e.is_action_pressed("restart") or (you.dead and e.is_action_pressed("weapon_special"))):
		Raider.tokens.clear()
		you.get_tree().reload_current_scene()
		return
	if you.dead:
		return
	elif e.is_action_pressed("thrust"):
		you.thrust()
	elif e.is_action_pressed("attack"):
		you.press_attack()
	elif e.is_action_released("attack"):
		you.release_attack()
	elif e.is_action_pressed("guard"):
		you.cancel_into_guard()
	elif e.is_action_pressed("torch"):
		you.toggle_torch()
	elif you.arena_controls and e.is_action_pressed("swap_last") and you.phase == Player.Phase.READY and you.last_weapon != "":
		you.equip(you.last_weapon)
	elif you.arena_controls and you.phase == Player.Phase.READY and _weapon_key(e) != "":
		var w := _weapon_key(e)
		if w != you.weapon_id:
			you.equip(w)
	elif e.is_action_pressed("dodge"):
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if abs(v.x) > DODGE_LEAN or v.y > DODGE_LEAN:
			you.dodge(you.legs.wish_dir())
		else:
			you.legs.jump()


func _weapon_key(e: InputEvent) -> String:
	for i in Weapons.ORDER.size():
		if e.is_action_pressed("weapon_%d" % (i + 1)):
			return Weapons.ORDER[i]
	return ""


## What you may turn this frame: all you like at rest; in a swing, as fast as SwingPace.turn_rate
## lets the blow carry you round.
func budget_turn(dt: float) -> void:
	var rate := SwingPace.turn_rate(_turn_kind(), _turn_part(), float(you.wdef.get("view_reach", 2.0)))
	turn_left = rate * dt if rate < INF else INF
	tilt_left = turn_left


func _turn_kind() -> String:
	if you.phase == Player.Phase.CHARGE:
		return CHARGE_TURN_KIND
	return "heavy" if you.swing.get("heavy", false) else "light"


func _turn_part() -> String:
	match you.phase:
		Player.Phase.WINDUP, Player.Phase.CHARGE:
			return "windup"
		Player.Phase.STRIKE, Player.Phase.FOLLOW:
			return "strike"
		Player.Phase.RECOVER:
			return "recover"
	return ""


## The guard follows the button: held through a blow, it comes up as the blow is spent, as if
## pressed then; a bad left arm makes it take a moment longer to come up (the browser version's).
func hold_guard(dt: float) -> void:
	var held := Input.is_action_pressed("guard") and not you.frozen and not you.busy
	if held and you.phase in [Player.Phase.FOLLOW, Player.Phase.RECOVER]:
		you.cancel_into_guard()
	var wants_guard := held and you.phase == Player.Phase.READY and you.stagger_t <= 0.0
	guard_held = guard_held + dt if wants_guard else 0.0
	you.raise_guard(wants_guard and guard_held >= (you.body.guard_delay() if you.body else 0.0))


## The arena's bot turns its gaze toward what it was told to look at.
func bot_look(dt: float) -> void:
	if not (you.bot and you.bot_has_look):
		return
	var to := you.bot_look_at - you.head.global_position
	you.yaw = lerp_angle(you.yaw, atan2(-to.x, -to.z), 1.0 - pow(BOT_LOOK_RATE, dt))
	you.pitch = lerp(you.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 1.0 - pow(BOT_LOOK_RATE, dt))
