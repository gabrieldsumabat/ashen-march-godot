extends TestCase

var map := MapDb.get_map("dunmere")


func when_nothing_is_in_the_way_then_the_route_is_straight() -> void:
	var r := MapPaths.route(map, Vector2(0, 10), Vector2(0, 0))
	expect_eq(r, [Vector2(0, 0)] as Array[Vector2])


func when_a_building_is_in_the_way_then_the_route_goes_round_it() -> void:
	# cottage_2 stands at (20, -14), 8 x 7: walk from its east side to its west side
	var from := Vector2(28, -14)
	var to := Vector2(12, -14)
	expect(MapPaths.blocked(map, from, to))
	var r := MapPaths.route(map, from, to)
	var at := from
	for p in r:
		expect_false(MapPaths.blocked(map, at, p), "leg %s -> %s is clear" % [str(at), str(p)])
		at = p


func when_the_goal_is_inside_a_building_then_the_route_enters_by_its_door() -> void:
	# the smithy at (-36, 14) opens to the east
	var r := MapPaths.route(map, Vector2(0, 4), Vector2(-38, 12))
	var smithy := _smithy()
	expect_has(r, MapPaths.door_outside(smithy))
	expect_eq(r[r.size() - 1], Vector2(-38, 12))


func when_starting_inside_a_building_then_the_route_leaves_by_its_door() -> void:
	var smithy := _smithy()
	var r := MapPaths.route(map, Vector2(-38, 14), Vector2(0, 4))
	expect_eq(r[0], MapPaths.door_inside(smithy))
	expect_eq(r[1], MapPaths.door_outside(smithy))


func when_a_door_is_on_the_east_then_its_outside_point_is_east_of_the_wall() -> void:
	var smithy := _smithy()
	expect(MapPaths.door_outside(smithy).x > smithy.pos.x + smithy.size.x * 0.5)
	expect(MapPaths.door_inside(smithy).x < smithy.pos.x + smithy.size.x * 0.5)


func when_every_patrol_anchor_is_checked_then_none_stands_inside_a_building() -> void:
	for p in map.anchors.patrol:
		expect(MapPaths.building_at(map, p).is_empty(), "anchor %s" % str(p))
	for p in map.anchors.posts:
		expect(MapPaths.building_at(map, p).is_empty(), "post %s" % str(p))


func _smithy() -> Dictionary:
	for b in map.buildings:
		if b.id == "smithy":
			return b
	return {}
