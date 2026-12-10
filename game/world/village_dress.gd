class_name VillageDress
extends RefCounted
## Stands a village (VillagePlan) up in a scene: every forged building where the plan has it and
## turned as the plan turns it, the trees, the scrub, the fences and what was set down by hand.
## The same for a raid and for the scene the village is judged in.

const SUNK := 0.1         # a building is sunk by this, so its floor is at the ground and a man walks in with no step
const OPEN_SHARE := 0.4   # of the doors of houses left standing, how many were left open

var doors: Array[Door] = []
var pieces: Node3D        # everything stood up, under one node
var _leaves := {}         # Door -> the cells of the walk grid its leaf shuts, standing open
var _ways: Array = []     # the line walked through every doorway (VillagePlan.ways_through)
var land := Relief.new()  # the lie of the land it stands on
var named := {}          # a prop the plan gave a name -> its node (the raid finds the Sultan's store tent by it)
var ground_bodies: Array[RID] = []   # the bodies that are the ground itself: no probe takes the slope of a hill for a thing in the way

const PROBE_BAND := Vector2(0.12, 1.6)   # what stands between these heights over the ground stops a man, m (a body cannot step over a thing a hand high)
const PROBE_BODY := 0.34                 # a man's half-width, m
const PROBE_EXACT := 0.001               # the probes touch only what they reach: a shape's usual 4 cm of give would make a low step (an altar's, 0.1 m up) a wall
const PROBE_BLOCK := 2.0                 # the ground is first looked over in squares this wide, m
const PROBE_INDOORS := 2.5               # this near a building a shut cell is tried again a little to each side...
const PROBE_SQUEEZE := 0.33              # ...as a man who brushes what he passes, m
const PROBE_HOPELESS := 0.2              # where not even this much fits, no side of the cell is tried
const DOOR_REACH := 0.9                  # a doorway is a way through from this far outside it to this far inside
const DOOR_ROOM := 0.2                   # and this far either side of its middle


## solid: walls, trunks and props stop whoever walks into them. sunk: buildings are set down
## into the ground by SUNK (for a walker with no legs to climb a doorstep). Everything stands at
## the height of the land under its middle (Relief). without: sides that have left the map
## (HolyWar): what was theirs (a prop's "of") is not stood up.
static func build(scene: Node3D, plan: VillagePlan, solid: bool, sunk: bool, without: Array = []) -> VillageDress:
	var dress := VillageDress.new()
	dress.land = plan.relief
	dress.pieces = Node3D.new()
	dress.pieces.name = "Village"
	scene.add_child(dress.pieces)
	var chance := RandomNumberGenerator.new()
	chance.seed = plan.seed
	for b in plan.buildings:
		var made := ForgedPiece.make(str(b.piece), solid)
		made.position = plan.relief.on_the_ground(b.at) - Vector3(0.0, SUNK if sunk else 0.0, 0.0)
		made.rotation.y = float(b.turn)
		dress.pieces.add_child(made)
		for door in ForgedPiece.doors(made):   # a looted village: the burnt houses stand open, and many of the rest
			door.stand(bool(b.burnt) or chance.randf() < OPEN_SHARE)
			dress.doors.append(door)
		LongWork.breathe()
	for thing: Dictionary in plan.trees() + plan.scrub() + plan.fence_lengths() + plan.wall_lengths() + plan.props() + plan.bridges():
		if str(thing.get("of", "")) == "" or not str(thing.of) in without:
			dress._set_down(thing, solid)
	return dress


## Stands a signpost at every meeting of roads (RoadSigns). named: the places an arm may name,
## each {"name", "at"}.
func stand_signs(plan: VillagePlan, named: Array) -> void:
	for post: Dictionary in RoadSigns.posts(plan, named):
		var sign := SignPost.make(post.arms)
		sign.position = land.on_the_ground(post.at)
		pieces.add_child(sign)


## A tree, a length of fence or a prop where the plan has it: a forged piece, or one of the
## photographed models.
func _set_down(thing: Dictionary, solid: bool) -> void:
	var made: Node3D
	if str(thing.get("piece", "")) != "":
		made = ForgedPiece.make(str(thing.piece), solid)
	else:
		made = ForgedPiece.scene("res://assets/polyhaven/models/%s/%s.gltf" % [thing.model, thing.model]).instantiate()
		if solid and not str(thing.model).begins_with("shrub"):
			ForgedPiece.make_solid(made)
	made.position = land.on_the_ground(thing.at)
	made.rotation.y = float(thing.turn)
	made.scale = Vector3.ONE * float(thing.get("scale", 1.0))
	pieces.add_child(made)
	if str(thing.get("name", "")) != "":
		named[str(thing.name)] = made


## The shut door nearest a place within reach, or null.
func shut_door_by(place: Vector3, reach: float) -> Door:
	var nearest: Door = null
	var best := reach
	for door in doors:
		if door.swing.open:
			continue
		var d := door.middle().distance_to(place)
		if d < best:
			best = d
			nearest = door
	return nearest


## Corrects a grid drawn from the plan against what really stands here: wherever something that
## was forged (a table, a hearth, a cart) fills a tile at the height of a man's knees to his
## chest, the tile is made a thing to walk round. Doors and ways through are left as they are.
## Call it once the pieces have been in the scene for a physics frame.
func correct(layout: TileLayout, plan: VillagePlan) -> int:
	var space := pieces.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(layout.tile * 0.7, 1.0, layout.tile * 0.7)
	probe.shape = box
	probe.exclude = ground_bodies
	var changed := 0
	for b in plan.buildings:
		var corners := VillagePlan.footprint(b, 0.5)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for c in corners:
			low = low.min(c)
			high = high.max(c)
		var from := layout.to_tile(low)
		var to := layout.to_tile(high)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var t := Vector2i(x, y)
				if layout.solid(t) or layout.kind(t) == TileLayout.DOOR:
					continue
				var middle := layout.tile_centre(t)
				probe.transform = Transform3D(Basis(), Vector3(middle.x, 0.85 + land.height_at(middle), middle.y))
				for hit: Dictionary in space.intersect_shape(probe, 4):
					if hit.collider is StaticBody3D and pieces.is_ancestor_of(hit.collider):
						layout.put(t, TileLayout.LOW_WALL)
						changed += 1
						break
	return changed


## Where a man can stand in the village as it really stands (NavGrid): every cell is tried with a
## body's width against the walls, furniture, fences, rocks, trunks and water that stop a walker,
## and every doorway is a way through, its door open or shut. In and about a building a cell is
## open if a man can brush by anywhere near its middle, so the narrow way between a bench and a
## wall (0.8 m in the Reeve's Hall, for a body 0.68 m wide) is never lost between two cells, while
## a gap no body fits is not taken for a way. On a hill or in a pit each cell is tried at the height
## of its own ground, the ground itself is no thing in the way, and a slope too steep to walk
## (Relief.too_steep: a pit's side) is shut. Call it once the pieces have been in the scene for a
## physics frame.
func walk_grid(plan: VillagePlan) -> NavGrid:
	var nav := NavGrid.blank(plan.half)
	var space := pieces.get_world_3d().direct_space_state
	var tall := PROBE_BAND.y - PROBE_BAND.x
	var middle_y := (PROBE_BAND.x + PROBE_BAND.y) / 2.0
	var block := BoxShape3D.new()
	block.size = Vector3(PROBE_BLOCK + PROBE_BODY * 2.0, tall, PROBE_BLOCK + PROBE_BODY * 2.0)
	var wide := _probe(block)
	var narrow := _probe(_body(PROBE_BODY, tall))
	var squeeze := _probe(_body(PROBE_SQUEEZE, tall))
	var hopeless := _probe(_body(PROBE_HOPELESS, tall))
	var grounds: Array[PackedVector2Array] = []
	for b in plan.buildings:
		grounds.append(VillagePlan.footprint(b, PROBE_INDOORS))
	var nudges: Array[Vector2] = []
	for n: float in [nav.cell / 4.0, nav.cell / 2.0]:
		nudges.append_array([Vector2(n, 0), Vector2(-n, 0), Vector2(0, n), Vector2(0, -n)])
	var per := roundi(PROBE_BLOCK / nav.cell)
	for by in range(0, nav.side, per):
		LongWork.breathe()
		for bx in range(0, nav.side, per):
			var corner := nav.middle_of(Vector2i(bx, by)) - Vector2.ONE * nav.cell * 0.5
			var heart := corner + Vector2.ONE * PROBE_BLOCK / 2.0
			var span := land.span_under(PackedVector2Array([corner, corner + Vector2(PROBE_BLOCK, 0.0), corner + Vector2.ONE * PROBE_BLOCK, corner + Vector2(0.0, PROBE_BLOCK)]))
			var sloping := span.y - span.x > 0.01
			block.size.y = tall + span.y - span.x   # on a slope the square is looked over from its lowest ground to its highest
			wide.transform = Transform3D(Basis(), Vector3(heart.x, middle_y + (span.x + span.y) / 2.0, heart.y))
			if not sloping and not _stops(space.intersect_shape(wide, 8)):
				continue
			var indoors := grounds.any(func(ground: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(heart, ground))
			for y in range(by, by + per):
				for x in range(bx, bx + per):
					var at := nav.middle_of(Vector2i(x, y))
					if sloping and land.too_steep(at):
						nav.put(Vector2i(x, y), true)
						continue
					var stopped := _stopped_at(space, narrow, at, middle_y + land.height_at(at))
					if stopped and indoors and _squeezes_by(space, hopeless, squeeze, nudges, at, middle_y):
						stopped = false
						nav.mark_tight(Vector2i(x, y))
					if stopped:
						nav.put(Vector2i(x, y), true)
	nav.shut_beyond(plan.bounds)
	_ways.clear()
	for b in plan.buildings:
		_ways.append_array(VillagePlan.ways_through(b, DOOR_REACH))
	_leaves.clear()
	true_doors(nav)
	return nav


## Draws the doors on a walk grid as they now stand: a shut door is a way through (a man opens it),
## and the leaf of an open one, standing out from its jamb, is a thing to walk round. The middle
## of every doorway stays a way through. Call it now and then: doors are opened and shut.
func true_doors(nav: NavGrid) -> void:
	var changed := _leaves.is_empty()
	for door in doors:
		if door.swing.moving() or door.swing.open == _leaves.has(door):
			continue
		changed = true
		for c: Vector2i in _leaves.get(door, []):
			nav.put(c, false)
		_leaves.erase(door)
		if door.swing.open:
			var ends := door.leaf_ends()
			_leaves[door] = nav.draw_line(ends[0], ends[1], PROBE_BODY, true)
	if changed:
		for way: Array in _ways:
			nav.draw_line(way[0], way[1], DOOR_ROOM)


## How high the floor, or what stands on it, is over the ground at each cell of a walk grid in and
## about every building (cell -> metres), for finding floors raised a step no walker climbs
## (MapRules.platforms). Where nothing is met below a man's waist, the cell is left out.
func floor_heights(plan: VillagePlan, nav: NavGrid) -> Dictionary:
	var space := pieces.get_world_3d().direct_space_state
	var out := {}
	for b in plan.buildings:
		var walls := VillagePlan.footprint(b)
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner in walls:
			low = low.min(corner)
			high = high.max(corner)
		var from := nav.cell_of(low)
		var to := nav.cell_of(high)
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				var at := nav.middle_of(Vector2i(x, y))
				if not Geometry2D.is_point_in_polygon(at, walls):
					continue
				var ground := land.height_at(at)
				var ask := PhysicsRayQueryParameters3D.create(Vector3(at.x, ground + 1.0, at.y), Vector3(at.x, ground - 0.5, at.y), Fighter.LAYER_WORLD)
				var hit := space.intersect_ray(ask)
				if not hit.is_empty():
					out[Vector2i(x, y)] = float(hit.position.y) - ground
	return out


## A probe for what stops a walker: the world's walls and things, not the ground itself.
func _probe(shape: Shape3D) -> PhysicsShapeQueryParameters3D:
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = shape
	probe.collision_mask = Fighter.LAYER_WORLD
	probe.exclude = ground_bodies
	return probe


## A man's body for a probe: as wide as radius, as tall as tall, and touching only what it reaches.
static func _body(radius: float, tall: float) -> CylinderShape3D:
	var body := CylinderShape3D.new()
	body.radius = radius
	body.height = tall
	body.margin = PROBE_EXACT
	return body


## Whether a man who brushes what he passes gets by a cell a body is stopped at: somewhere a little
## to a side of its middle (nudges), unless not even a thin man fits at the middle itself. middle_y:
## the probes' middle over the ground.
func _squeezes_by(space: PhysicsDirectSpaceState3D, hopeless: PhysicsShapeQueryParameters3D, squeeze: PhysicsShapeQueryParameters3D, nudges: Array[Vector2], at: Vector2, middle_y: float) -> bool:
	if _stopped_at(space, hopeless, at, middle_y + land.height_at(at)):
		return false
	for off in nudges:
		if not _stopped_at(space, squeeze, at + off, middle_y + land.height_at(at + off)):
			return true
	return false


static func _stopped_at(space: PhysicsDirectSpaceState3D, probe: PhysicsShapeQueryParameters3D, at: Vector2, height: float) -> bool:
	probe.transform = Transform3D(Basis(), Vector3(at.x, height, at.y))
	return _stops(space.intersect_shape(probe, 8))


## Whether anything found in a place stops a walker: a door does not (he opens it).
static func _stops(hits: Array[Dictionary]) -> bool:
	for hit in hits:
		if hit.collider is StaticBody3D and not hit.collider is AnimatableBody3D:
			return true
	return false
