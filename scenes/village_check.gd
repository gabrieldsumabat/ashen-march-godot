extends Node3D
## A village laid out from its plan (VillagePlan) on bare ground under an overcast sky, for
## judging the lie of it before any of it is in a raid.
##   res://scenes/village_check.tscn -- [--village=dunmere] [--from=0,105] [--height=70] [--look=0,0] [--shot=out.png]
##   --walk: go about it on foot. W A S D to move, the mouse to look, Shift to run, E to open or
##           shut the door you are looking at, Esc to let the mouse go. Walls, trees and props
##           stop you.
##   --fly:  the same keys, but through the air and through everything: Space and Ctrl to rise
##           and sink.

const WALK_PACE := 3.2
const RUN := 2.2
const FLY_PACE := 9.0
const REACH := 2.6        # how far off a door can be used
const EYE := 1.62

var cam: Camera3D
var walker: CharacterBody3D   # on foot (--walk); null when flying or only looking
var flying := false
var solid := false
var looking := Vector2.ZERO   # the turn and the tilt of the eye, radians


func _ready() -> void:
	var plan := VillagePlan.load_plan(Args.text("--village", "dunmere"))
	solid = Args.has("--walk")
	flying = Args.has("--fly")
	_stage()
	for road in plan.roads:
		add_child(_road(road.points, float(road.width)))
	var chance := RandomNumberGenerator.new()
	chance.seed = plan.seed
	for b in plan.buildings:
		var made := ForgedPiece.make(str(b.piece), solid)
		made.position = Vector3(b.at.x, 0, b.at.y)
		made.rotation.y = float(b.turn)
		add_child(made)
		for door in ForgedPiece.doors(made):   # a looted village: the burnt houses stand open, and many of the rest
			door.stand(bool(b.burnt) or chance.randf() < 0.4)
	for thing: Dictionary in plan.trees() + plan.scrub() + plan.fence_lengths() + plan.props():
		_set_down(thing)
	cam = Camera3D.new()
	cam.fov = 60.0 if solid or flying else 38.0
	cam.far = 600.0
	if solid:
		_on_foot(Vector3(-52, 0.1, 34))
	else:
		add_child(cam)
		var from := Args.vec2("--from", Vector2(0, 105))
		var look := Args.vec2("--look", Vector2.ZERO)
		cam.position = Vector3(from.x, Args.number("--height", 70.0), from.y)
		cam.look_at(Vector3(look.x, Args.number("--look-height", 0.0), look.y))
		if flying:
			cam.position = Vector3(-52, 1.7, 34)
	cam.make_current()
	if solid or flying:
		looking = Vector2(deg_to_rad(-115.0), 0.0)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## A man to walk the village as: a body that walls stop and a doorstep does not, the eye in his head.
func _on_foot(at: Vector3) -> void:
	var ground := StaticBody3D.new()
	var plane := CollisionShape3D.new()
	var slab := BoxShape3D.new()   # a slab, not an endless plane: a ray for legs cannot feel a plane
	slab.size = Vector3(700, 1, 700)
	plane.shape = slab
	plane.position.y = -0.5
	ground.add_child(plane)
	add_child(ground)
	walker = CharacterBody3D.new()
	var trunk := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.3
	trunk.shape = capsule
	trunk.position.y = 1.1
	walker.add_child(trunk)
	var legs := CollisionShape3D.new()   # a ray for legs: it lifts him over a step where a capsule would stick
	var ray := SeparationRayShape3D.new()
	ray.length = 0.6
	legs.shape = ray
	legs.position.y = 0.6
	legs.rotation_degrees.x = 90.0
	walker.add_child(legs)
	walker.position = at
	walker.floor_snap_length = 0.3
	add_child(walker)
	cam.position.y = EYE
	walker.add_child(cam)
	var mark := Label.new()
	mark.text = "+"
	mark.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var over := CanvasLayer.new()
	over.add_child(mark)
	add_child(over)


func _unhandled_input(event: InputEvent) -> void:
	if not (walker or flying):
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		looking.x -= event.relative.x * 0.0025
		looking.y = clampf(looking.y - event.relative.y * 0.0025, -1.4, 1.4)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E and walker:
		use_ahead()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Opens or shuts the door he is looking at, if one is in reach. Says whether one was.
func use_ahead() -> bool:
	var from := cam.global_position
	var ask := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * REACH)
	ask.exclude = [walker.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ask)
	var door := Door.of(hit.collider) if not hit.is_empty() else null
	if door:
		door.use()
	return door != null


func _held() -> Vector3:
	var step := Vector3.ZERO
	for held: Array in [[KEY_W, Vector3.FORWARD], [KEY_S, Vector3.BACK], [KEY_A, Vector3.LEFT], [KEY_D, Vector3.RIGHT]]:
		if Input.is_physical_key_pressed(held[0]):
			step += held[1]
	return step


func _process(delta: float) -> void:
	if walker:
		walker.rotation.y = looking.x
		cam.rotation.x = looking.y
	elif flying:
		cam.rotation = Vector3(looking.y, looking.x, 0.0)
		var step := _held() + Vector3.UP * (float(Input.is_physical_key_pressed(KEY_SPACE)) - float(Input.is_physical_key_pressed(KEY_CTRL)))
		cam.position += Basis(Vector3.UP, looking.x) * step * FLY_PACE * (RUN if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0) * delta
		cam.position.y = maxf(cam.position.y, 0.4)


func _physics_process(delta: float) -> void:
	if not walker:
		return
	var going := Basis(Vector3.UP, looking.x) * _held().normalized() * WALK_PACE * (RUN if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	walker.velocity = Vector3(going.x, walker.velocity.y - 9.8 * delta, going.z)
	walker.move_and_slide()


## A tree, a length of fence or a prop where the plan has it: a forged piece, or one of the
## photographed models.
func _set_down(thing: Dictionary) -> void:
	var made: Node3D
	if str(thing.get("piece", "")) != "":
		made = ForgedPiece.make(str(thing.piece), solid)
	else:
		made = (load("res://assets/polyhaven/models/%s/%s.gltf" % [thing.model, thing.model]) as PackedScene).instantiate()
		if solid and not str(thing.model).begins_with("shrub"):
			ForgedPiece.make_solid(made)
	made.position = Vector3(thing.at.x, 0, thing.at.y)
	made.rotation.y = float(thing.turn)
	made.scale = Vector3.ONE * float(thing.get("scale", 1.0))
	add_child(made)


## A road as a ribbon of trodden earth along its points, its corners eased into bends.
func _road(points: PackedVector2Array, width: float) -> MeshInstance3D:
	var path := PackedVector2Array()
	for k in points.size() - 1:
		var before := points[maxi(k - 1, 0)]
		var after := points[mini(k + 2, points.size() - 1)]
		for step in 8:
			path.append(points[k].cubic_interpolate(points[k + 1], before, after, step / 8.0))
	path.append(points[points.size() - 1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var gone := 0.0
	for k in path.size():
		var along := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		var across := Vector2(-along.y, along.x) * width / 2.0
		if k > 0:
			gone += path[k].distance_to(path[k - 1])
		for side: float in [1.0, -1.0]:
			var at := path[k] + across * side
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(side * 0.5 + 0.5, gone / width))
			tool.add_vertex(Vector3(at.x, 0.03, at.y))
	var road := MeshInstance3D.new()
	road.mesh = tool.commit()
	var earth := StandardMaterial3D.new()
	earth.albedo_texture = load("res://assets/polyhaven/tex/brown_mud_diff.jpg")
	earth.albedo_color = Color(0.8, 0.74, 0.66)
	earth.roughness = 1.0
	earth.cull_mode = BaseMaterial3D.CULL_DISABLED
	road.material_override = earth
	return road


func _stage() -> void:
	var sky_look := ProceduralSkyMaterial.new()
	sky_look.sky_top_color = Color(0.5, 0.54, 0.6)
	sky_look.sky_horizon_color = Color(0.72, 0.72, 0.7)
	sky_look.ground_bottom_color = Color(0.2, 0.18, 0.16)
	sky_look.ground_horizon_color = Color(0.6, 0.58, 0.55)
	var sky := Sky.new()
	sky.sky_material = sky_look
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.71, 0.72)
	env.fog_density = 0.0009
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 40, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_texture = load("res://assets/polyhaven/tex/leafy_grass_diff.jpg")
	grass.albedo_color = Color(0.75, 0.75, 0.7)
	grass.uv1_scale = Vector3(230, 230, 230)
	grass.roughness = 1.0
	ground.material_override = grass
	add_child(ground)
