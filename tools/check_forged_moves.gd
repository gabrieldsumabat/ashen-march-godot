extends SceneTree
## Lists every move a raider's sets name that the baked library (assets/anims/forged_lib.res) does
## not hold, or that has no strike to land: such a blow could never be played.
##   godot --headless --path . -s res://tools/check_forged_moves.gd


func _initialize() -> void:
	var raider: Script = load("res://game/fighters/raider/raider.gd")
	var book: Script = load("res://game/people/moves/move_book.gd")
	var lib: AnimationLibrary = load("res://assets/anims/forged_lib.res")
	var sets: Dictionary = raider.get("FORGED")
	var wrong := 0
	for set_name: String in sets:
		var moves: Dictionary = sets[set_name]
		var named: Array = [moves.idle, moves.guard, moves.shield_guard, moves.hit, moves.hit_head]
		var blows: Array = (moves.light as Array) + (moves.heavy as Array)
		var gait := "fm/%s_" % moves.get("gait", set_name)
		for step: String in ["walk", "run", "back", "strafe_l", "strafe_r", "fall_back", "fall_front", "rise"]:
			named.append(gait + step)
		for clip: String in named + blows:
			if not lib.has_animation(clip.trim_prefix("fm/")):
				print("MISSING in the library: %s (set %s)" % [clip, set_name])
				wrong += 1
		for clip: String in blows:
			var move: Dictionary = book.call("move_of", clip.trim_prefix("fm/"))
			if not move.has("strike"):
				print("NO STRIKE: %s (set %s)" % [clip, set_name])
				wrong += 1
	for clip: String in (raider.get("THRUSTS_ONLY") as Dictionary).values():
		if not lib.has_animation(clip.trim_prefix("fm/")):
			print("MISSING in the library: %s" % clip)
			wrong += 1
	print("checked: %d wrong" % wrong)
	quit()
