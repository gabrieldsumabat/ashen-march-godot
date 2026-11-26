extends TestCase
## Every script in the project compiles. UI and scene scripts can't be unit-tested headless as
## easily as the logic, so this at least catches parse and type errors in all of them.

const ROOTS := ["res://systems", "res://ui", "res://game", "res://scripts", "res://scenes"]


func when_every_project_script_is_loaded_then_none_fails_to_compile() -> void:
	for root in ROOTS:
		for path in _scripts(root):
			var s: Script = load(path)
			expect(s != null and s.can_instantiate(), "does not compile: " + path)


func _scripts(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for sub in dir.get_directories():
		out.append_array(_scripts(dir_path.path_join(sub)))
	for f in dir.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	return out
