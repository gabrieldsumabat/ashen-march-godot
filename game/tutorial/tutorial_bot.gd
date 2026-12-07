class_name TutorialBot
extends RefCounted
## --bot: a crude pair of hands that goes through the captain's ring on its own, doing each
## lesson's deed the way a player's keys would (the same actions, pressed for it), so a check can
## see that every lesson can be passed and is seen to be. It does nothing once the drill is done.

const ACTIONS := ["move_forward", "sprint", "crouch", "guard"]
const TURN := 1.5              # rad/s it looks round
const STRIKES_WITHIN := 1.5    # metres from the sparring man it swings from
const EVERY := 1.2             # seconds between one try and the next
const HEAVY_HELD := 1.0        # seconds a heavy is held before it is let go
const PARRY_LEFT := 0.12       # seconds before his blow lands that the guard goes up
const DODGE_LEFT := 0.22       # and that a dodge begins

var scene: TutorialScene
var _t := 0.0
var _lesson := ""
var _held := false


func _init(owner_scene: TutorialScene) -> void:
	scene = owner_scene


func tick(dt: float) -> void:
	var drill := scene.day.drill
	var id := str(drill.lesson().get("id", ""))
	if id != _lesson:
		_lesson = id
		_t = 0.0
		_held = false
		_let_go()
	if id == "":
		return
	_t += dt
	var player := scene.player
	var man := scene.field.partner
	var to := man.global_position - player.global_position
	to.y = 0.0
	if drill.spar() != Drill.REST:
		player.yaw = atan2(-to.x, -to.z)
		_hold("move_forward", to.length() > STRIKES_WITHIN)
	match id:
		"look":
			player.yaw += TURN * dt
		"walk", "run":
			player.yaw += TURN * 0.3 * dt
			_hold("move_forward", true)
			_hold("sprint", id == "run")
		"crouch":
			_hold("crouch", true)
		"jump":
			player.legs.jump()
		"dodge":
			if _due():
				player.dodge(Basis(Vector3.UP, player.yaw) * Vector3.RIGHT)
		"strike":
			if to.length() <= STRIKES_WITHIN and player.phase in [Player.Phase.READY, Player.Phase.RECOVER]:
				player.press_attack()
				player.release_attack()
		"heavy":
			_heavy(to.length())
		"thrust":
			if to.length() <= STRIKES_WITHIN and _due():
				player.thrust()
		"guard":
			_hold("guard", true)
		"parry":
			_hold("guard", float(man.swing_seen().get("left", INF)) <= PARRY_LEFT)
		"push":
			_hold("guard", true)
			if player.guard_up and to.length() <= STRIKES_WITHIN and _due():
				player.press_attack()
				player.release_attack()
		"feint":
			if _due():
				player.press_attack()
				player.cancel_into_guard()
				player.release_attack()
		"evade":
			if float(man.swing_seen().get("left", INF)) <= DODGE_LEFT:
				player.dodge(Basis(Vector3.UP, player.yaw) * Vector3.BACK)
		"torch":
			if _due():
				player.toggle_torch()


## Held for a moment, then let go: a heavy.
func _heavy(off: float) -> void:
	var player := scene.player
	if not _held and off <= STRIKES_WITHIN and player.phase == Player.Phase.READY and _due():
		player.press_attack()
		_held = true
		_t = 0.0
	elif _held and _t >= HEAVY_HELD:
		player.release_attack()
		_held = false
		_t = 0.0


func _due() -> bool:
	if _t < EVERY:
		return false
	_t = 0.0
	return true


func _hold(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _let_go() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)
