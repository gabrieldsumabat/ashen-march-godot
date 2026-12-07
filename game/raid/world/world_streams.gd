class_name WorldStreams
extends RefCounted
## A village's streams, each in its channel: banks falling from the ground to a bed of mud, and the
## water lying between them, below the level of the land. A dry one is a ditch: the same channel,
## cut deeper, with nothing in it.

const BANK_REACH := 1.0      # metres: the bank slopes this far out from the water's edge
const BANK_TOP := 0.04
const BANK_MID := Vector2(0.2, -0.22)    # [how far past the edge, how high]
const BED := -0.95
const DITCH_BED := -2.2
const WATER_LEVEL := -0.32
const WATER_PAST_EDGE := 0.3
const EARTH_TEXTURE := "res://assets/polyhaven/tex/brown_mud_diff.jpg"
const EARTH_TINT := Color(0.62, 0.58, 0.5)
const EARTH_ROUGHNESS := 0.9
const EARTH_UV_SCALE := 0.4
const WATER_COLOUR := Color(0.035, 0.05, 0.04)
const WATER_ROUGHNESS := 0.06
const WATER_METALLIC := 0.3
const WATER_SPECULAR := 0.9

var world: TileWorld


func _init(owner_world: TileWorld) -> void:
	world = owner_world


func lay() -> void:
	for stream: Dictionary in world.village.streams:
		var half := float(stream.width) / 2.0
		var bed := DITCH_BED if stream.dry else BED
		var across := [[-(half + BANK_REACH), BANK_TOP], [-(half + BANK_MID.x), BANK_MID.y], [-(half - BANK_REACH), bed],
			[half - BANK_REACH, bed], [half + BANK_MID.x, BANK_MID.y], [half + BANK_REACH, BANK_TOP]]
		world.scene.add_child(_ribbon(stream.points, across, _earth()))
		if stream.dry:
			continue
		var surface := _ribbon(stream.points, [[-(half + WATER_PAST_EDGE), WATER_LEVEL], [half + WATER_PAST_EDGE, WATER_LEVEL]], _water())
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.scene.add_child(surface)


func _earth() -> StandardMaterial3D:
	var earth := StandardMaterial3D.new()
	earth.albedo_texture = load(EARTH_TEXTURE)
	earth.albedo_color = EARTH_TINT
	earth.roughness = EARTH_ROUGHNESS
	earth.cull_mode = BaseMaterial3D.CULL_DISABLED
	earth.uv1_scale = Vector3(EARTH_UV_SCALE, EARTH_UV_SCALE, EARTH_UV_SCALE)
	return earth


func _water() -> StandardMaterial3D:
	var water := StandardMaterial3D.new()
	water.albedo_color = WATER_COLOUR
	water.roughness = WATER_ROUGHNESS
	water.metallic = WATER_METALLIC
	water.metallic_specular = WATER_SPECULAR
	return water


## A strip of ground along a line of points, shaped across by [how far to the side, how high over
## the land there] from one edge to the other.
func _ribbon(points: PackedVector2Array, across: Array, material: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var gone := 0.0
	for k in points.size():
		var along := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]).normalized()
		var side := Vector2(-along.y, along.x)
		if k > 0:
			gone += points[k].distance_to(points[k - 1])
		var row := []
		for step: Array in across:
			var at := points[k] + side * float(step[0])
			row.append([Vector3(at.x, float(step[1]) + world.land.height_at(points[k]), at.y), Vector2(float(step[0]), gone)])
		rows.append(row)
	for k in rows.size() - 1:
		for n in across.size() - 1:
			for corner: Array in [rows[k][n], rows[k + 1][n], rows[k + 1][n + 1], rows[k][n], rows[k + 1][n + 1], rows[k][n + 1]]:
				tool.set_uv(corner[1])
				tool.add_vertex(corner[0])
	tool.generate_normals()
	var made := MeshInstance3D.new()
	made.mesh = tool.commit()
	made.material_override = material
	return made
