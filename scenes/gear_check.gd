extends Node3D
## The forged weapons and shields stood in a row under an overcast sky, for checking their look.
##   res://scenes/gear_check.tscn -- [--only=sword,axe] [--far=4.5] [--height=1.0] [--turn=20] [--shot=out.png]
##   --shields: the four shields instead, plain, with the Order's cross and with the Host's band


func _ready() -> void:
	_stage()
	var row := Node3D.new()
	add_child(row)
	if Args.has("--shields"):
		var n := 0
		for mark: String in ["", "cross", "fess"]:
			for shape: String in ["buckler", "round", "kite", "heater"]:
				var shield := ShieldModel.new(shape, Palette.SHIELD_PAINTS[n / 4], mark)
				shield.position = Vector3((n % 4 - 1.5) * 0.95, 1.9 - (n / 4) * 0.95 - (0.3 if shape == "kite" else 0.0) * 0.0, 0)
				shield.rotation_degrees.y = Args.number("--turn", 20.0) * (1.0 if n % 2 == 0 else -1.0)
				row.add_child(shield)
				n += 1
	else:
		var kinds: PackedStringArray = Args.list("--only") if Args.given("--only") else PackedStringArray(Sword.KINDS)
		for i in kinds.size():
			var weapon := Sword.new(kinds[i])
			weapon.position = Vector3((i - (kinds.size() - 1) * 0.5) * 0.36, 0.9, 0)
			weapon.rotation_degrees.y = Args.number("--turn", 20.0)
			row.add_child(weapon)
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.position = Vector3(0, Args.number("--height", 1.3), Args.number("--far", 5.2))
	cam.look_at(Vector3(0, Args.number("--look", 1.25), 0))
	cam.make_current()


func _stage() -> void:
	CheckStage.overcast(self)
	CheckStage.sun(self, CheckStage.SUN_TURN, CheckStage.SUN_LIGHT, Color.WHITE)
	CheckStage.flat(self, 30.0, Color(0.5, 0.47, 0.42))
