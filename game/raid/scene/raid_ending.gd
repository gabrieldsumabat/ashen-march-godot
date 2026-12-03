class_name RaidEnding
extends RefCounted
## How your raid stops: you slip out, fall, or the night takes you; the party waits for whoever is
## still in the ruins; then the camp (or, a guest, your own camp) gets what you carry home.

const END_DELAY := 2.5
const STING_DB := -4.0

var scene: RaidScene
var _end_t := 0.0


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


## Each physics frame once the raid is over for you (RaidScene.ending is set).
func step(dt: float) -> void:
	_end_t += dt
	var sync := scene.sync
	if scene.waiting:
		if sync.guests_up():
			scene.advance_world(dt)
		else:
			end_raid()
	elif _end_t >= END_DELAY and scene.ending != "done":
		if sync and sync.host and sync.guests_up():
			_wait_for_party()
		else:
			end_raid()


func finish(outcome: String) -> void:
	if scene.ending != "":
		return
	scene.ending = outcome
	if scene.loot.visible:
		scene.loot.close()   # first: what you leave in it reaches the host before the word that you are out
	if scene.sync:
		scene.sync.tell_out(outcome, scene.extract_exit)
	Sounds.music(scene, "sting_out" if outcome == "extracted" else "sting_dead", STING_DB)
	_end_t = 0.0
	scene.player.frozen = true


## The raid is over for you: home to the camp (or, a guest, to your own camp; from the arena, back to
## the main menu with nothing kept).
func end_raid() -> void:
	if Game.arena:
		Game.leave_arena()
		return
	var outcome := scene.ending
	scene.ending = "done"
	scene.waiting = false
	var killer := _killer_of_you() if outcome == "died" else ""
	var fractions := scene.player.body.fractions()
	if scene.sync and not scene.sync.host:
		Game.finish_guest_raid(scene.me, outcome, scene.extract_exit, fractions, killer)
	else:
		Game.finish_raid(outcome, scene.extract_exit, fractions, killer)


## Who killed you, as the chronicle names them (on a guest, the side of the host's man).
func _killer_of_you() -> String:
	var player := scene.player
	if scene.bridge:
		return scene.bridge.killer_of(player.attacker())
	if player.attacker():
		return str(player.attacker().get_meta("faction", ""))
	return ""


## The host is out but their party is not: the raid runs on, unseen by the enemy, until they are.
func _wait_for_party() -> void:
	scene.waiting = true
	if scene.bridge:
		scene.bridge.remove_player(scene.player)
	scene.player.visible = false
	scene.player.process_mode = Node.PROCESS_MODE_DISABLED
	scene.hud.notice("You are out, but your party is still in the ruins. The raid runs on until they are out.", "info")


## A guest whose host has gone: you make your way home with what you carry.
func host_gone() -> void:
	if scene.ending == "":
		scene.hud.notice("Your host is gone. You make your way home with what you carry.", "threat")
		finish("left")
