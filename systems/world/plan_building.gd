class_name PlanBuilding
extends RefCounted
## One forged building of a village (VillagePlan): which piece it is, where it stands, which way it
## fronts, what it is made of and where its ways in are; and from that its walls on the ground,
## the ways through them, and places in and about it. A place in its own frame is metres along it
## from its middle and across it toward its front.

const WAYS_IN := ["door", "gate", "bay", "arch"]   # the openings a man can walk through
const ROOM_OFF_WALLS := 0.55   # a spot in its room is kept this far off the inside of its walls, m
const DOORSTEP := 1.4          # a doorstep is this far outside the middle of a way in, m

var id := ""
var kind := "cottage"           # what kind of building it is (VillagePlaces.BUILDING_PLACES)
var piece := ""                 # the forged piece it is (assets/world/<piece>.gltf)
var at := Vector2.ZERO          # its middle, on the ground
var turn := 0.0                 # radians about the upright: its front looks VillagePlan.front(turn)
var size := Vector2.ZERO        # metres along it and across it
var burnt := false
var astride := false            # it stands astride a road (a gatehouse)
var height := 2.6               # its walls, metres
var stone := false              # its walls are stone, else timber
var thick := 0.16               # its walls, metres
var roofed := true              # it has a whole roof
var chimney := false            # a chimney stack stands against its left gable
var openings := {}              # side -> [[what, metres along the wall to its middle, width]]


## A place in its own frame as a place on the ground.
func out_of(along: float, across: float) -> Vector2:
	var ahead := VillagePlan.front(turn)
	return at + Vector2(ahead.y, -ahead.x) * along + ahead * across


## A spot inside it, given as shares of its room (-1 to 1 along it and across it, 1 across being
## hard against its front wall), kept a pace off the walls.
func spot_in(spot: Vector2) -> Vector2:
	var room: Vector2 = size / 2.0 - Vector2.ONE * (thick + ROOM_OFF_WALLS)
	return out_of(spot.x * room.x, spot.y * room.y)


## The four corners of its walls on the ground, each pushed out by a margin.
func footprint(margin := 0.0) -> PackedVector2Array:
	var across := VillagePlan.front(turn)
	var along := Vector2(across.y, -across.x)
	var half: Vector2 = size / 2.0 + Vector2(margin, margin)
	return PackedVector2Array([at - along * half.x - across * half.y, at + along * half.x - across * half.y,
		at + along * half.x + across * half.y, at - along * half.x + across * half.y])


## Its walls as they stand on the ground: "walls" the solid runs and "ways" the openings a man
## walks through, each run [from, to] along the wall's middle.
func wall_runs() -> Dictionary:
	var hx: float = size.x / 2.0
	var hy: float = size.y / 2.0
	# each wall as the forge builds it: from its left end as you face it from outside
	var sides := {"front": [Vector2(-hx, hy), Vector2(1, 0), size.x], "back": [Vector2(hx, -hy), Vector2(-1, 0), size.x],
		"left": [Vector2(-hx, -hy), Vector2(0, 1), size.y], "right": [Vector2(hx, hy), Vector2(0, -1), size.y]}
	var walls := []
	var ways := []
	for side: String in sides:
		var start: Vector2 = sides[side][0]
		var way: Vector2 = sides[side][1]
		var span: float = sides[side][2]
		var gaps := []
		for o: Array in openings.get(side, []):
			if str(o[0]) in WAYS_IN:
				gaps.append([float(o[1]) - float(o[2]) / 2.0, float(o[1]) + float(o[2]) / 2.0])
		gaps.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var from := 0.0
		for gap: Array in gaps:
			walls.append([out_of(start.x + way.x * from, start.y + way.y * from), out_of(start.x + way.x * gap[0], start.y + way.y * gap[0])])
			ways.append([out_of(start.x + way.x * gap[0], start.y + way.y * gap[0]), out_of(start.x + way.x * gap[1], start.y + way.y * gap[1])])
			from = gap[1]
		walls.append([out_of(start.x + way.x * from, start.y + way.y * from), out_of(start.x + way.x * span, start.y + way.y * span)])
	return {"walls": walls, "ways": ways}


## A pace outside the middle of each way into it.
func doorsteps() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for way: Array in wall_runs().ways:
		var middle: Vector2 = (way[0] + way[1]) / 2.0
		var across: Vector2 = (way[1] - way[0]).normalized().orthogonal()
		out.append(middle + across * (DOORSTEP if across.dot(middle - at) > 0.0 else -DOORSTEP))
	return out


## The line a man walks through each way into it, from a stride outside to a stride inside: each
## [from, to].
func ways_through(stride := 1.3) -> Array:
	var out := []
	for way: Array in wall_runs().ways:
		var middle: Vector2 = (way[0] + way[1]) / 2.0
		var across: Vector2 = (way[1] - way[0]).normalized().orthogonal()
		out.append([middle - across * stride, middle + across * stride])
	return out
