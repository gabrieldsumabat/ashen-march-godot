extends Node3D
## The D10 look across the game: the cast and the places, for imagining it.
##   --place=fighters | factions | traders | village | camp   --view=<camera name for the place>

const Cast := preload("res://lab/raider_look/cast_body.gd")
const Kit := preload("res://lab/raider_look/world_kit.gd")
const Restyle := preload("res://lab/raider_look/restyle.gd")

const KINDS := ["levy", "thrall", "marauder", "raider", "halberdier", "knight"]


func _ready() -> void:
	Kit.rng.seed = 7
	var place := Args.text("--place", "fighters")
	match place:
		"fighters":
			_night(Color(0.07, 0.11, 0.13), 0.22, 0.003)
			_stage()
			var kinds: Array = Array(Args.list("--kinds")) if Args.given("--kinds") else KINDS
			_row(kinds.map(func(k): return [k, Args.text("--faction", "host")]), 1.15)
			_camera(Vector3(0, 1.5, 2.3 + kinds.size() * 0.85), Vector3(0, 1.0, 0), 42.0)
			_title("The fighters (the Duke's Host)")
		"factions":
			_night(Color(0.07, 0.11, 0.13), 0.22, 0.003)
			_stage()
			_row([["raider", "host"], ["knight", "host"], ["thrall", "bandits"], ["marauder", "bandits"],
				["knight", "order"], ["halberdier", "order"], ["raider", "mamluks"], ["levy", "mamluks"]], 1.05)
			_camera(Vector3(0, 1.5, 8.6), Vector3(0, 1.0, 0), 42.0)
			_title("Host  ·  Bandits  ·  White Hart  ·  Mamluks")
		"traders":
			_night(Color(0.07, 0.11, 0.13), 0.22, 0.003)
			_stage()
			var who: Array = Array(Args.list("--kinds")) if Args.given("--kinds") else ["maud", "ysolde", "osric", "anselm", "brand"]
			var spin := deg_to_rad(Args.number("--spin", 0.0))
			_row(who.map(func(k): return [k, ""]), 1.2)
			for c in get_children():
				if c is Node3D and c.has_node("Armature"):
					(c as Node3D).rotation.y += spin
			_camera(Vector3(0, 1.45, 1.6 + who.size() * 1.0), Vector3(0, 1.05, 0), 42.0)
			_title("The camp's traders")
		"helms":
			_night(Color(0.07, 0.11, 0.13), 0.22, 0.003)
			_stage()
			var variants: Array = Array(Args.list("--variants")) if Args.given("--variants") else ["flat", "sugarloaf", "crowned", "cross"]
			var faction := Args.text("--faction", "host")
			var spin := deg_to_rad(Args.number("--spin", 0.0))
			for i in variants.size():
				var x := (i - (variants.size() - 1) * 0.5) * 0.95
				var man := _man("knight", faction, Vector3(x, 0, 0), Vector3(x * 0.3, 0, 10), str(Args.text("--clip", "")), 0.0, {"great": variants[i], "weapon": "" if Args.has("--bare") else "greatsword"})
				man.rotation.y += spin
			var close := Args.number("--close", 1.0)
			var cam_turn := deg_to_rad(Args.number("--cam", 0.0))
			var cam_d := lerpf(2.0 + variants.size() * 0.85, 0.75 + variants.size() * 0.5, close)
			_camera(Vector3(sin(cam_turn) * cam_d, lerpf(1.5, 1.95, close), cos(cam_turn) * cam_d), Vector3(0, lerpf(1.0, 1.84, close), 0), 40.0)
			_title("The great helm: " + "  ·  ".join(variants))
		"village":
			_village()
		"camp":
			_camp()


# --- people ---------------------------------------------------------------------------------------

func _man(kind: String, faction: String, at: Vector3, face_to := Vector3.INF, clip := "", t_offset := 0.0, changes := {}) -> Node3D:
	var o := Cast.outfit(kind, faction if faction != "" else "host")
	o.merge(changes, true)
	var built := CharacterModel.build("Male_Ranger")
	var model: Node3D = built[0]
	var skel: Skeleton3D = built[1]
	var ap: AnimationPlayer = built[2]
	add_child(model)
	model.position = at
	model.scale = Vector3.ONE * float(o.get("scale", 1.0))
	if face_to != Vector3.INF:
		var d := face_to - at
		model.rotation.y = atan2(d.x, d.z)
	Cast.dress(skel, o)
	var weapon := str(o.get("weapon", ""))
	var c := clip if clip != "" else str(o.get("clip", "mx/idle"))
	if Cast.TRADERS.has(kind):
		c = str(Faces.TRADERS[kind].idle)
		if c == "Idle_FoldArms":
			weapon = ""
	if weapon != "":
		var grip := BoneAttachment3D.new()
		grip.bone_name = "hand_r"
		skel.add_child(grip)
		var w := Sword.new(weapon)
		w.basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, float(GripRig.spins().get(c, 0.0)))
		w.position = Vector3(0.0, 0.08, 0.02)
		grip.add_child(w)
	Restyle.apply(model, "clean")
	if ap.has_animation(c):
		ap.play(c)
		ap.seek(0.5 + t_offset, true)
		ap.pause()
	return model


func _row(men: Array, gap: float) -> void:
	for i in men.size():
		var x := (i - (men.size() - 1) * 0.5) * gap
		_man(str(men[i][0]), str(men[i][1]), Vector3(x, 0, 0), Vector3(x * 0.4, 0, 10), "", i * 0.17)


# --- places ---------------------------------------------------------------------------------------

## The burned village at night: a muddy street between houses, some still burning; the Duke's Host
## round a fire in the street, two bandits creeping along a fence, the church on the rise.
func _village() -> void:
	_night(Color(0.11, 0.19, 0.23), 1.05)
	var road := func(p: Vector3) -> Color:
		if absf(p.x + sin(p.z * 0.15) * 1.2) < 2.1:
			return Color(0.25, 0.19, 0.13)
		return Color(0.13, 0.19, 0.12).lerp(Color(0.2, 0.22, 0.13), clampf(p.x * 0.05 + 0.5, 0.0, 1.0))
	Kit.ground(self, 70.0, 60, 0.45, road)
	Kit.house(self, Vector3(-5.6, 0, 2.5), 0.15, 5.0, 3.6, "lit")
	Kit.house(self, Vector3(-6.2, 0, -5.5), -0.1, 4.6, 3.4, "burning")
	Kit.house(self, Vector3(-5.8, 0, -13.0), 0.05, 5.2, 3.6, "burnt")
	Kit.house(self, Vector3(5.8, 0, 0.5), PI - 0.1, 4.8, 3.6, "burnt")
	Kit.house(self, Vector3(6.4, 0, -7.5), PI + 0.12, 5.4, 3.8, "lit")
	Kit.house(self, Vector3(6.0, 0, -15.5), PI, 4.6, 3.4, "burning")
	Kit.church(self, Vector3(2.0, 0.5, -30.0))
	Kit.well(self, Vector3(2.6, 0, -3.8))
	Kit.cart(self, Vector3(-2.9, 0, 5.4), 0.5)
	Kit.fence(self, Vector3(-3.4, 0, 8.2), Vector3(-3.0, 0, 4.5))
	Kit.fence(self, Vector3(3.4, 0, 6.0), Vector3(3.6, 0, 3.2))
	for p in [Vector3(-3.6, 0, -1.6), Vector3(-3.2, 0, -2.4), Vector3(3.8, 0, -10.4)]:
		Kit.barrel(self, p)
	for p in [Vector3(4.1, 0, -9.6), Vector3(-3.8, 0, 3.0)]:
		Kit.crate(self, p)
	Kit.rubble(self, Vector3(-3.2, 0, -9.0), 8)
	Kit.rubble(self, Vector3(3.6, 0, -2.0), 5)
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(side * Kit.rng.randf_range(10.0, 22.0), 0, Kit.rng.randf_range(-34.0, 8.0))
		if Kit.rng.randf() < 0.2:
			Kit.dead_tree(self, p, Kit.rng.randf_range(4.0, 6.0))
		else:
			Kit.fir(self, p, Kit.rng.randf_range(6.0, 10.0))
	for i in 8:
		Kit.fir(self, Vector3(Kit.rng.randf_range(-14.0, 14.0), 0, Kit.rng.randf_range(-44.0, -34.0)), Kit.rng.randf_range(8.0, 12.0))
	var fire_at := Vector3(0.3, 0, -2.6)
	Kit.campfire(self, fire_at, 1.1)
	_man("knight", "host", fire_at + Vector3(0.2, 0, -1.4), fire_at + Vector3(0, 0, 5))
	_man("halberdier", "host", fire_at + Vector3(1.4, 0, -0.6), fire_at + Vector3(-1, 0, 6), "", 0.3)
	_man("raider", "host", fire_at + Vector3(-1.3, 0, -0.4), fire_at + Vector3(1, 0, 6), "", 0.6)
	_man("levy", "host", fire_at + Vector3(-2.3, 0, -2.4), fire_at + Vector3(0, 0, 6), "", 0.9)
	_man("levy", "host", fire_at + Vector3(2.1, 0, -2.8), fire_at + Vector3(-1, 0, 6), "", 0.2)
	_man("marauder", "bandits", Vector3(-2.7, 0, 2.4), Vector3(0.3, 0, -2.6), "mx/walk_f", 0.1)
	_man("thrall", "bandits", Vector3(-3.4, 0, 3.5), Vector3(0.3, 0, -2.6), "mx/walk_f", 0.45)
	match Args.text("--view", "street"):
		"street":
			_camera(Vector3(0.9, 1.75, 6.8), Vector3(-0.4, 1.15, -3.0), 52.0)
		"wide":
			_camera(Vector3(9.0, 9.0, 16.0), Vector3(-1.0, 0.5, -7.0), 50.0)
		"fire":
			_camera(Vector3(2.4, 1.6, 2.6), Vector3(0.0, 1.2, -3.2), 48.0)
	_title("The burned village, at night")


## The camp: a ruined farmstead behind broken walls, a hearth in the yard, each trader at their
## work: Maud at the kitchen pot, Ysolde by her cart, Osric at the anvil, Anselm by the garden,
## Brand at the gate.
func _camp() -> void:
	_night(Color(0.11, 0.19, 0.23), 1.05)
	var yard := func(p: Vector3) -> Color:
		if p.length() < 7.5:
			return Color(0.27, 0.21, 0.15)
		return Color(0.14, 0.2, 0.13)
	Kit.ground(self, 60.0, 50, 0.3, yard)
	Kit.wall(self, Vector3(-8, 0, -6), Vector3(8, 0, -6), 2.2)
	Kit.wall(self, Vector3(-8, 0, -6), Vector3(-8, 0, 5), 1.8)
	Kit.wall(self, Vector3(8, 0, -6), Vector3(8, 0, 2), 1.8)
	Kit.house(self, Vector3(-3.5, 0, -8.6), 0.0, 6.0, 4.0, "lit")
	Kit.tent(self, Vector3(4.8, 0, -3.8), 0.3, Color(0.52, 0.42, 0.28))
	Kit.tent(self, Vector3(-5.6, 0, 1.4), -1.2, Color(0.42, 0.24, 0.18))
	var hearth := Vector3(0, 0, 0)
	Kit.campfire(self, hearth, 1.0)
	Kit.cauldron(self, Vector3(-3.0, 0, -3.2))
	Kit.cart(self, Vector3(3.6, 0, 2.6), -0.6)
	for p in [Vector3(4.6, 0, 3.6), Vector3(2.6, 0, 3.8)]:
		Kit.crate(self, p, 0.5)
	Kit.barrel(self, Vector3(5.0, 0, 1.4))
	Kit.anvil(self, Vector3(5.5, 0, -1.2))
	Kit.fire(self, Vector3(6.6, 0, -1.8), 0.5)
	Kit.garden(self, Vector3(-5.5, 0, -4.4))
	Kit.lantern(self, Vector3(-1.2, 0, 4.6))
	Kit.lantern(self, Vector3(6.6, 0, 0.6))
	for i in 18:
		var a := Kit.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * Kit.rng.randf_range(12.0, 24.0)
		if p.z > 6.0 and absf(p.x) < 6.0:
			continue
		Kit.fir(self, p, Kit.rng.randf_range(6.0, 10.0))
	_man("maud", "", Vector3(-2.2, 0, -2.4), hearth + Vector3(0, 0, 3))
	_man("ysolde", "", Vector3(2.6, 0, 1.7), hearth + Vector3(0, 0, 3))
	_man("osric", "", Vector3(4.7, 0, -0.6), hearth + Vector3(0, 0, 3))
	_man("anselm", "", Vector3(-4.3, 0, -2.2), hearth + Vector3(0, 0, 3))
	_man("brand", "", Vector3(0.9, 0, 4.4), hearth + Vector3(-1, 0, -3))
	match Args.text("--view", "yard"):
		"yard":
			_camera(Vector3(0.6, 3.4, 8.6), Vector3(0.0, 0.9, -1.6), 52.0)
		"close":
			_camera(Vector3(-0.6, 1.7, 5.0), Vector3(1.2, 1.1, -0.6), 50.0)
	_title("The camp")


# --- light, stage, camera ---------------------------------------------------------------------------

func _night(ambient: Color, moon: float, fog := 0.012) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.06, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ambient * 2.0
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 1.0
	e.glow_bloom = 0.1
	e.glow_hdr_threshold = 0.9
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = fog
	e.volumetric_fog_albedo = Color(0.6, 0.7, 0.75)
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.15
	e.adjustment_contrast = 1.08
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -55, 0)
	sun.light_color = Color(0.45, 0.72, 0.85)
	sun.light_energy = moon
	sun.shadow_enabled = true
	add_child(sun)


## A dark floor with braziers either side, a warm key from the front like firelight and a teal rim
## from behind, for the lineups.
func _stage() -> void:
	Kit.ground(self, 40.0, 30, 0.15, func(_p: Vector3) -> Color: return Color(0.2, 0.15, 0.11))
	for x in [-5.0, 5.0]:
		Kit.cyl(self, 0.22, 0.12, 0.9, 6, Vector3(x, 0.45, 0.8), Color(0.12, 0.12, 0.13))
		Kit.fire(self, Vector3(x, 0.92, 0.8), 0.8)
	Kit.wall(self, Vector3(-11, 0, -3.5), Vector3(11, 0, -3.5), 2.6, true, Color(0.2, 0.19, 0.18))
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-24, -28, 0)
	key.light_color = Color(1.0, 0.66, 0.4)
	key.light_energy = 1.5
	key.shadow_enabled = true
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-6, 165, 0)
	rim.light_color = Color(0.4, 0.8, 0.95)
	rim.light_energy = 1.4
	add_child(rim)


func _camera(at: Vector3, aim: Vector3, fov: float) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	add_child(cam)
	cam.position = at
	cam.look_at(aim, Vector3.UP)
	cam.make_current()


func _title(text: String) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = text
	label.position = Vector2(28, 18)
	var ls := LabelSettings.new()
	ls.font_size = 42
	ls.outline_size = 12
	ls.outline_color = Color(0, 0, 0)
	label.label_settings = ls
	layer.add_child(label)
