extends Node3D
## Looks at the first-person hold of a weapon (ViewModel) on its own, from the eye or from outside:
## for checking a grip, a stance or a cut without a fight going on round it.
##   --hold=one_hand|two_hand|pole   --weapon=<Sword kind>   --shield=<buckler|round|kite|heater>
##   --stance=ready|guard|push       or  --cut=<name> --at=0..1 (how far through the cut)
##   --view=eye|front|side|top|below|back|left   --dist=0.4   --on=r|l (the hand looked at)
##   --from=x,y,z    look at the hand from any side instead (the eye's frame)
##   --sheet=<png>   every stance and five moments of every cut of the hold, from the eye
##   --grips=<png>   each hand that holds, from six sides, at the ready
##   --shot=<png>    the one view asked for
##   --fov=80        the camera's field of view (the weapon and arms keep their own lens)
##   --wall=0.5      a wall so many metres before the eye, for seeing that nothing held is cut off by it
## With neither sheet it stays up, and plays the hold's cuts in turn if --play is given.

const TILE := Vector2i(480, 270)
const WEAPON_OF := {"one_hand": "sword", "two_hand": "greatsword", "pole": "spear"}
const OUTSIDE := {
	"front": Vector3(0, 0.1, -1), "side": Vector3(1, 0.1, 0), "top": Vector3(0, 1, 0.01), "below": Vector3(0.2, -1, -0.3),
	"left": Vector3(-1, 0.15, 0.25), "back": Vector3(-0.25, 0.3, 1),
}

var hold := ViewHold.ONE_HAND
var eye: Node3D
var cam: Camera3D
var model: ViewModel
var label: Label
var fov := 80.0   # the camera's: the weapon and arms are drawn through their own lens whatever it is
var above := 0.37
var _played := 0.0


func _ready() -> void:
	hold = Args.text("--hold", hold)
	fov = Args.number("--fov", fov)
	_world()
	eye = Node3D.new()
	eye.position = Vector3(0, 1.62, 0)
	add_child(eye)
	model = ViewModel.new()
	eye.add_child(model)
	model.take(Sword.new(Args.text("--weapon", WEAPON_OF[hold])), hold)
	if Args.given("--shield"):
		var carried := ShieldModel.new(Args.text("--shield"), Color("6b4a2b"), "")
		above = float(ShieldModel.ABOVE[carried.shape])
		model.carry(carried)
	cam = Camera3D.new()
	cam.near = ViewHold.EYE_NEAR
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(12, 8)
	label.add_theme_font_size_override("font_size", TextSize.DISPLAY)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	layer.add_child(label)
	_show(_asked(), Args.text("--view", "eye"))
	if Args.given("--sheet"):
		_sheet.call_deferred(Args.text("--sheet"))
	elif Args.given("--grips"):
		_grips.call_deferred(Args.text("--grips"))
	elif Args.given("--shot"):
		_one.call_deferred(Args.text("--shot"))


func _process(dt: float) -> void:
	if not Args.has("--play") or Args.given("--sheet") or Args.given("--grips"):
		return
	var cuts: Array = (ViewMoves.CUTS[hold] as Dictionary).keys()
	_played += dt * 0.6
	var which := int(_played) % cuts.size()
	var through := fmod(_played, 1.0)
	var keys := ViewMoves.cut(hold, str(cuts[which]))
	var place := ViewMoves.between(ViewMoves.stance(hold, "ready"), keys[0], smoothstep(0.0, 0.3, through))
	if through > 0.3:
		place = ViewMoves.along(keys, smoothstep(0.3, 0.7, through), smoothstep(0.3, 0.7, through))
	if through > 0.8:
		place = ViewMoves.between(keys[2], ViewMoves.stance(hold, "ready"), smoothstep(0.8, 1.0, through))
	label.text = "%s  %s" % [hold, cuts[which]]
	_show(place, Args.text("--view", "eye"))


## The place asked for on the command line: a stance, or a moment of a cut.
func _asked() -> Dictionary:
	if Args.given("--cut"):
		var through := Args.number("--at", 0.5)
		return ViewMoves.along(ViewMoves.cut(hold, Args.text("--cut")), through, through)
	return ViewMoves.stance(hold, Args.text("--stance", "ready"))


## Puts the weapon at a place and the camera where a view looks from.
func _show(placed: Dictionary, view: String, raised := -1.0) -> void:
	if raised < 0.0:
		raised = 1.0 if Args.text("--stance").begins_with("guard") else 0.0
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	model.pose(placed, _shield_place(raised), aspect)
	if view == "eye":
		cam.fov = fov
		cam.global_transform = eye.global_transform
		return
	var side := Args.text("--on", "r")
	var hand: Transform3D = (model.solved[side].hand as Transform3D) if model.solved.has(side) else (placed.at as Transform3D)
	var target := eye.to_global(hand * ((model.arms[side] as ArmBones).along * 0.07))
	var from: Vector3 = OUTSIDE.get(view, OUTSIDE.front)
	if Args.given("--from"):   # any side at all: --from=x,y,z
		var parts := Args.list("--from")
		from = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	cam.fov = 40.0
	cam.global_position = target + (eye.global_transform.basis * from).normalized() * Args.number("--dist", 0.4)
	cam.look_at(target, Vector3.UP if absf(from.normalized().y) < 0.95 else Vector3.FORWARD)


## Where the shield is: as the moves have it, or as tried on the command line.
##   --grip=x,y,z --face=x,y,z --up=x,y,z   the shield's grip, where its face looks and where its top leans
func _shield_place(raised: float) -> Transform3D:
	if not Args.given("--grip"):
		return ViewMoves.shield(raised, above)
	var face := _vec("--face", Vector3(0, 0, -1)).normalized()
	var up := _vec("--up", Vector3.UP)
	up = (up - face * up.dot(face)).normalized()
	var at := Transform3D(Basis(up.cross(face), up, face), _vec("--grip", Vector3.ZERO))
	var arm := ViewHold.arm_on_shield(at, model.arms)
	var hand: Vector3 = (arm.hand as Transform3D).origin
	var elbow: Vector3 = arm.elbow
	var rim := at * Vector3(0.0, above, 0.0)
	print("shield: hand (%.2f %.2f %.2f) %s | elbow (%.2f %.2f %.2f) %.3f m out%s | bend %s strain %.2f | rim %.0f%% up the view" % [hand.x, hand.y, hand.z,
		"in view" if ViewHold.in_view(hand) else "OUT of view", elbow.x, elbow.y, elbow.z, ViewHold.out_of_view(elbow), " SEEN" if arm.seen else "",
		str(arm.bend), ViewArm.strain_of(arm.bend), 100.0 * rim.y / (-rim.z * tan(deg_to_rad(ViewHold.VIEW_FOV * 0.5)))])
	return at


func _vec(option: String, otherwise: Vector3) -> Vector3:
	if not Args.given(option):
		return otherwise
	var parts := Args.list(option)
	return Vector3(float(parts[0]), float(parts[1]), float(parts[2]))


## Every stance and five moments of every cut, from the eye, on one sheet.
func _sheet(path: String) -> void:
	var shots: Array = []
	for called: String in ViewMoves.STANCES[hold]:
		shots.append([called, ViewMoves.stance(hold, called), 1.0 if called.begins_with("guard") else 0.0])
	if Args.given("--cut"):   # just that cut
		shots.clear()
	for called: String in ViewMoves.CUTS[hold]:
		if Args.given("--cut") and called != Args.text("--cut"):
			continue
		var keys := ViewMoves.cut(hold, called)
		for step in 5:
			shots.append(["%s %d/4" % [called, step], ViewMoves.along(keys, step / 4.0, step / 4.0), 0.0])
	var across := 5
	var sheet := Image.create(TILE.x * across, TILE.y * int(ceil(shots.size() / float(across))), false, Image.FORMAT_RGB8)
	for which in shots.size():
		label.text = str(shots[which][0])
		_show(shots[which][1], "eye", shots[which][2])
		sheet.blit_rect(await _shot(), Rect2i(Vector2i.ZERO, TILE), Vector2i((which % across) * TILE.x, (which / across) * TILE.y))
	sheet.save_png(path)
	get_tree().quit()


## The one view asked for, as it is drawn.
func _one(path: String) -> void:
	label.text = ""
	var size := get_viewport().get_visible_rect().size
	(await _shot(Vector2i(size))).save_png(path)
	get_tree().quit()


## Each hand that holds, at the ready (or the stance or cut asked for), from six sides.
func _grips(path: String) -> void:
	var sides: Array = model.solved.keys()
	var views: Array = OUTSIDE.keys()
	var big := TILE * 2
	var sheet := Image.create(big.x * 3, big.y * 2 * sides.size(), false, Image.FORMAT_RGB8)
	for row in sides.size():
		for which in views.size():
			label.text = "%s hand, %s" % [sides[row], views[which]]
			_look_at_hand(str(sides[row]), str(views[which]))
			sheet.blit_rect(await _shot(big), Rect2i(Vector2i.ZERO, big), Vector2i((which % 3) * big.x, (row * 2 + which / 3) * big.y))
	sheet.save_png(path)
	get_tree().quit()


func _look_at_hand(side: String, view: String) -> void:
	var size := get_viewport().get_visible_rect().size
	model.pose(_asked(), ViewMoves.shield(0.0, above), size.x / maxf(size.y, 1.0))
	var hand: Transform3D = model.solved[side].hand
	var target := eye.to_global(hand * ((model.arms[side] as ArmBones).along * 0.07))
	var from: Vector3 = OUTSIDE[view]
	cam.fov = 40.0
	cam.global_position = target + (eye.global_transform.basis * from).normalized() * Args.number("--dist", 0.4)
	cam.look_at(target, Vector3.UP if absf(from.normalized().y) < 0.95 else Vector3.FORWARD)


## The view as drawn, at a tile's size.
func _shot(size := TILE) -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return shot


## Enough of a world to judge by: a sky, a sun, a floor, and posts a sword's reach off.
func _world() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.42, 0.4, 0.34)
	floor_mesh.material_override = ground
	add_child(floor_mesh)
	if Args.given("--wall"):
		var wall := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(6.0, 3.0, 0.2)
		wall.mesh = slab
		wall.position = Vector3(0.0, 1.5, -Args.number("--wall", 0.5) - 0.1)
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.5, 0.48, 0.45)
		wall.material_override = stone
		add_child(wall)
	for at: Vector3 in [Vector3(0, 0, -1.8), Vector3(-1.2, 0, -2.4), Vector3(1.2, 0, -2.4)]:
		var post := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = 0.12
		shape.bottom_radius = 0.14
		shape.height = 1.75
		post.mesh = shape
		post.position = at + Vector3(0, 0.875, 0)
		var wood := StandardMaterial3D.new()
		wood.albedo_color = Color(0.36, 0.27, 0.2)
		post.material_override = wood
		add_child(post)
