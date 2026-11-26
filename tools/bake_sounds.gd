extends SceneTree
## Bakes the game's sound bank (SoundBook, made the browser version's way) into
## assets/sounds/<name>_<n>.wav, so the game never synthesises while it plays.
##   godot --headless --path . -s res://tools/bake_sounds.gd [-- <name prefix>]

const OUT := "res://assets/sounds/"


func _initialize() -> void:
	var only := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		only = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var bank := SoundBook.all()
	var started := Time.get_ticks_msec()
	var made := 0
	for name: String in bank:
		if only != "" and not name.begins_with(only):
			continue
		for v in int(bank[name][1]):
			var w := SoundBook.render(name, v)
			w.save_to_wav(ProjectSettings.globalize_path(OUT + "%s_%d.wav" % [name, v]))
			made += 1
	print("baked %d sounds in %.1f s" % [made, (Time.get_ticks_msec() - started) / 1000.0])
	quit()
