extends TestCase

## A road east from the middle, and roads that do and do not meet its east end at (40, 0).
const MAIN: Array = [Vector2(0, 0), Vector2(20, 0), Vector2(40, 0)]


func when_no_road_comes_near_the_end_then_there_is_no_way_on() -> void:
	var far: Array = [Vector2(40, 30), Vector2(60, 30)]
	expect(RoadNet.onward([MAIN, far], 0, Vector2(40, 0)).is_empty())


func when_a_road_begins_at_the_end_then_the_one_way_on_is_along_it() -> void:
	var north: Array = [Vector2(40, 0), Vector2(40, -20), Vector2(40, -40)]
	var ways := RoadNet.onward([MAIN, north], 0, Vector2(40, 0))
	expect_eq(ways.size(), 1)
	expect_eq(ways[0].road, 1)
	expect_eq(ways[0].at, 1, "to its next point, not the one he stands on")
	expect_eq(ways[0].step, 1)


func when_a_road_ends_at_the_end_then_the_way_on_is_back_along_it() -> void:
	var from_north: Array = [Vector2(40, -40), Vector2(40, -20), Vector2(41, 1)]
	var ways := RoadNet.onward([MAIN, from_north], 0, Vector2(40, 0))
	expect_eq(ways.size(), 1)
	expect_eq(ways[0].at, 1)
	expect_eq(ways[0].step, -1)


func when_a_road_runs_past_the_end_then_there_is_a_way_on_each_way_along_it() -> void:
	var across: Array = [Vector2(42, -30), Vector2(42, 30)]
	var ways := RoadNet.onward([MAIN, across], 0, Vector2(40, 0))
	expect_eq(ways.size(), 2)
	expect_eq(ways.map(func(w: Dictionary) -> int: return int(w.step)), [1, -1])
	expect_eq(ways[0].at, 1, "south to its far end")
	expect_eq(ways[1].at, 0, "north to its near end")


func when_the_ways_on_are_asked_then_the_road_he_came_by_is_never_among_them() -> void:
	var ways := RoadNet.onward([MAIN], 0, Vector2(40, 0))
	expect(ways.is_empty())


func when_a_road_is_measured_then_it_is_as_long_as_its_points_are_apart() -> void:
	expect_near(RoadNet.length(MAIN), 40.0, 0.001)


func when_dunmeres_roads_are_laid_then_the_castle_road_and_the_roads_out_all_join_the_village() -> void:
	var roads: Array = MapDb.get_map("dunmere").anchors.roads
	var points := roads.map(func(r: Dictionary) -> Array: return r.points)
	for name: String in ["the castle road", "the west road", "the heath road", "the quarry track"]:
		var i := -1
		for k in roads.size():
			if str(roads[k].name) == name:
				i = k
		expect(i >= 0, name)
		var road: Array = points[i]
		var joins := RoadNet.onward(points, i, road[0]).size() + RoadNet.onward(points, i, road[road.size() - 1]).size()
		expect(joins > 0, "%s meets no other road at either end" % name)
