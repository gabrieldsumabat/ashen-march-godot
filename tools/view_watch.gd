extends SceneTree
## Plays every move of every weapon in the combat test, with the player's own code and no one
## else about, and says of each what the eye would catch: how near the view an elbow comes
## (metres out of it at its nearest; negative: inside it, and for how many frames), and for how
## many frames in a row nothing of the weapon or the hands is in view. The moves: each light and
## heavy blow from the ready, the light chain on quick presses, the guard up and down, a push and
## the blow out of it, the guard thrown up out of a blow's recovery, and a stagger.
##   godot --headless --path . -s res://tools/view_watch.gd [-- --weapon=sword,polearm] [--under=0.02]
## --under: only the moves whose elbow comes nearer the view than this are printed (all, if not given).
## Run it after changing a key, a stance or how a blow is paced (ViewMoves, Stroke, WindUp).

const PHASES := ["ready", "windup", "charge", "strike", "follow", "recover", "recoil", "push"]
const HELD_FOR := 40       # frames a heavy blow is held before it is let go
const TAP := 5             # frames a quick press lasts
const ALONG_WEAPON := 19   # places looked at along the weapon, 5 cm apart from the grip

var _under := INF


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_under = Args.number("--under", INF)
	var arena: Node = (load("res://scenes/arena.tscn") as PackedScene).instantiate()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var you: Variant = arena.get("player")
	for other in get_nodes_in_group("fighters"):
		if other != you:
			other.queue_free()
	you.bot = true
	you.arena_controls = false
	(load("res://game/fighters/fight_trace.gd") as GDScript).set("on", false)
	var weapons: Array = ((load("res://game/gear/weapons.gd") as GDScript).get("ALL") as Dictionary).keys()
	if Args.given("--weapon"):
		weapons = Args.list("--weapon")
	for id: String in weapons:
		you.equip(id)
		await _rest(you, 30)
		await _blows(you, id)
		await _chain(you, id)
		await _rest(you, 90)
		await _guard_and_push(you, id)
		await _guard_out_of_a_blow(you, id)
		you.stagger(0.4)
		await _frames(you, "%s staggered" % id, 60)
		await _rest(you, 90)
	quit()


## Each light blow and each heavy blow, from the ready.
func _blows(you: Variant, id: String) -> void:
	var lights: Array = you.wdef.light
	var heavies: Array = you.wdef.heavy
	for which in lights.size():
		you.phase = 0
		you.swings.chain_reset = 1.0
		you.swings.chain_i = which - 1
		you.swings.attack_held = false
		you.swings.start_light()
		await _blow(you, "%s light %d (%s)" % [id, which + 1, lights[which].cut], -1)
	for which in heavies.size():
		you.phase = 0
		you.swings.chain_reset = 1.0
		you.swings.heavy_i = which - 1
		you.swings.chain_i = which - 1
		you.swings.attack_held = true
		you.swings.start_light()
		await _blow(you, "%s heavy %d (%s)" % [id, which + 1, heavies[which].cut], HELD_FOR)


## The light chain on quick presses, each blow begun out of the last, once round and one more.
func _chain(you: Variant, id: String) -> void:
	you.phase = 0
	you.swings.chain_reset = 0.0
	you.swings.attack_held = false
	for press in (you.wdef.light as Array).size() + 1:
		you.press_attack()
		for frame in TAP:
			await physics_frame
		you.release_attack()
		await _blow(you, "%s chained %d" % [id, press + 1], -1, true)


## The guard up, a push from it with the attack held on into the blow out of the push, and down.
func _guard_and_push(you: Variant, id: String) -> void:
	you.raise_guard(true)
	await _frames(you, "%s guard up" % id, 30)
	you.press_attack()
	await _blow(you, "%s push, and the blow out of it" % id, -1)
	you.release_attack()
	you.raise_guard(false)
	await _frames(you, "%s guard down" % id, 30)


## A light blow let go, and the guard thrown up as soon as it is recovering.
func _guard_out_of_a_blow(you: Variant, id: String) -> void:
	you.phase = 0
	you.swings.chain_reset = 1.0
	you.swings.chain_i = -1
	you.press_attack()
	for frame in TAP:
		await physics_frame
	you.release_attack()
	for frame in 200:
		await physics_frame
		if you.phase == 5:
			break
	you.cancel_into_guard()
	you.raise_guard(true)
	await _frames(you, "%s guard out of a blow" % id, 30)
	you.raise_guard(false)


func _rest(you: Variant, frames: int) -> void:
	you.swings.attack_held = false
	for wait in frames:
		await physics_frame


## Watches a blow to its end (or, chained, until the next may begin). let_go_after: frames the
## attack is held for, or -1 if it is not held.
func _blow(you: Variant, called: String, let_go_after: int, chained := false) -> void:
	var seen := _nothing_yet()
	var frame := 0
	while frame < 400:
		await physics_frame
		frame += 1
		if let_go_after >= 0 and frame == let_go_after:
			you.release_attack()
		_look(you, seen)
		if frame > 4 and (you.phase == 0 or (chained and you.phase == 5)):
			break
	_say(called, seen)


## Watches so many frames of whatever the player is doing.
func _frames(you: Variant, called: String, many: int) -> void:
	var seen := _nothing_yet()
	for frame in many:
		await physics_frame
		_look(you, seen)
	_say(called, seen)


func _nothing_yet() -> Dictionary:
	return {"least": INF, "at": "", "inside": {}, "empty": 0, "empty_most": 0}


## Adds a frame to what has been seen of a move: where each elbow is, and whether anything of the
## weapon or a hand is in view.
func _look(you: Variant, seen: Dictionary) -> void:
	var size: Vector2 = you.get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var part := str(PHASES[you.phase])
	var something := false
	for side: String in you.view.solved:
		var elbow: Vector3 = you.view.solved[side].elbow
		var out := ViewHold.out_of_view(elbow, ViewHold.VIEW_FOV, aspect)
		if out < 0.0:
			var whose := "%s %s" % [side, part]
			seen.inside[whose] = int((seen.inside as Dictionary).get(whose, 0)) + 1
		if out < float(seen.least):
			seen.least = out
			seen.at = "%s elbow, %.2f through the %s" % [side, you.phase_t / maxf(you.phase_len, 0.001), part]
		something = something or ViewHold.in_view((you.view.solved[side].hand as Transform3D).origin, ViewHold.VIEW_FOV, aspect)
	var weapon: Transform3D = you.view.grip.transform
	for step in ALONG_WEAPON:
		something = something or ViewHold.in_view(weapon * Vector3(0.0, step * 0.05, 0.0), ViewHold.VIEW_FOV, aspect)
	seen.empty = 0 if something else int(seen.empty) + 1
	seen.empty_most = maxi(int(seen.empty_most), int(seen.empty))


func _say(called: String, seen: Dictionary) -> void:
	if float(seen.least) >= _under:
		return
	var inside := "" if (seen.inside as Dictionary).is_empty() else "  INSIDE for %s frames" % str(seen.inside)
	print("%-38s elbow %+.3f m out (%s)%s | nothing in view for %d frames in a row" % [called, float(seen.least), seen.at, inside, int(seen.empty_most)])
