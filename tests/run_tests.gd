extends SceneTree
## Runs every tests/**/test_*.gd and exits 1 if anything failed.
##   godot --headless --path . -s res://tests/run_tests.gd -- --filter=grid
## A test is a method named when_<situation>_then_<outcome>. A script error inside a test fails
## it too: the error logger counts errors raised while the test runs.

class ErrorCounter:
	extends Logger
	var count := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1


func _initialize() -> void:
	# tests build campaigns and press buttons that save: never onto the real save, or not at all
	var game := root.get_node_or_null("Game")
	if game == null:
		printerr("The Game autoload is missing: refusing to run tests that could write the save.")
		quit(1)
		return
	game.set("saving", false)
	var options := root.get_node_or_null("Options")
	if options == null:
		printerr("The Options autoload is missing: refusing to run tests that could write the settings.")
		quit(1)
		return
	options.set("saving", false)
	var filter := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--filter="):
			filter = a.substr(9)
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var passed := 0
	var failed: Array[String] = []
	for path in _test_files("res://tests"):
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed.append("%s: does not compile" % path)
			continue
		for test_name in _test_names(script):
			if filter != "" and not (filter in path or filter in test_name):
				continue
			var errors_before := errors.count
			FactionDb.church_war = false   # left out of the March for now; a test of it turns it on itself
			var case: TestCase = script.new()
			case.call(test_name)
			if errors.count > errors_before:
				case.failures.append("script error (see log above)")
			if case.failures.is_empty():
				passed += 1
			else:
				failed.append("%s :: %s\n      %s" % [path.get_file(), test_name, "\n      ".join(case.failures)])
	for f in failed:
		print("FAIL ", f)
	print("\n%d passed, %d failed" % [passed, failed.size()])
	OS.remove_logger(errors)
	quit(1 if not failed.is_empty() else 0)


func _test_names(script: GDScript) -> Array[String]:
	var names: Array[String] = []
	for m in script.get_script_method_list():
		var n: String = m.name
		if n.begins_with("when_") and not n in names:
			names.append(n)
	return names


func _test_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for sub in dir.get_directories():
		out.append_array(_test_files(dir_path.path_join(sub)))
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	out.sort()
	return out
