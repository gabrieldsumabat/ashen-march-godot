extends TestCase


func when_a_building_is_turned_to_a_place_then_its_front_looks_at_it() -> void:
	var turn := VillagePlan.turn_to(Vector2(10, 10), Vector2(10, 30))
	expect_near(VillagePlan.front(turn).y, 1.0, 0.001, "south")
	turn = VillagePlan.turn_to(Vector2(10, 10), Vector2(-5, 10))
	expect_near(VillagePlan.front(turn).x, -1.0, 0.001, "west")


func when_a_building_is_turned_then_its_footprint_turns_with_it() -> void:
	var square := PlanBuilding.new()
	square.size = Vector2(8, 4)
	var turned := PlanBuilding.new()
	turned.size = Vector2(8, 4)
	turned.turn = PI / 2.0
	expect_near(square.footprint()[1].x, 4.0, 0.001)
	expect_near(absf(turned.footprint()[1].y), 4.0, 0.001, "its length now runs north and south")
	expect_near(absf(turned.footprint()[1].x), 2.0, 0.001)


## The buildings of the village itself: those of Dunmere's file that stand at no site of the land
## round it (the castle, the abbey, the holds and the rest carry "site").
func _the_village(plan: VillagePlan) -> Array[PlanBuilding]:
	var sites := {}
	for b: Dictionary in VillagePlan._json("res://data/villages/dunmere.json").buildings:
		if b.has("site"):
			sites[str(b.id)] = true
	var out: Array[PlanBuilding] = []
	for b in plan.buildings:
		if not sites.has(b.id):
			out.append(b)
	return out


func when_dunmere_is_read_then_the_village_keeps_its_twenty_five_buildings_among_the_lands_seventy_three() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	expect_eq(plan.buildings.size(), 73)
	expect_eq(_the_village(plan).size(), 25)


func when_dunmere_is_laid_out_then_no_two_buildings_crowd_each_other() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	for pair: Array in plan.crowded():
		expect(false, "%s and %s stand in each other" % [plan.buildings[pair[0]].id, plan.buildings[pair[1]].id])


func when_dunmere_is_laid_out_then_no_road_runs_into_a_house() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	for i: int in plan.in_the_road():
		expect(false, "%s at %s stands in a road" % [plan.buildings[i].id, plan.buildings[i].at])


func when_dunmere_is_laid_out_then_every_building_of_the_village_is_a_short_walk_from_a_road() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	for b in _the_village(plan):
		expect(plan.to_the_road(b.at) < 22.0, "%s at %s is %.0f m from any road" % [b.piece, b.at, plan.to_the_road(b.at)])


func when_dunmere_is_laid_out_then_the_village_looks_looted_not_razed() -> void:
	var village := _the_village(VillagePlan.load_plan("dunmere"))
	var burnt := village.filter(func(b: PlanBuilding) -> bool: return b.burnt).size()
	expect(burnt * 3 >= village.size(), "a third of it burnt at least")
	expect(burnt * 3 <= village.size() * 2, "and a third of it still standing")


func when_trees_are_scattered_then_none_stands_in_a_house_or_a_road() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	expect(plan.trees().size() > 60, "a village among trees")
	for tree in plan.trees():
		expect(plan.open_ground(tree.at, 2.9, 1.5), "%s at %s" % [tree.piece, tree.at])


func when_trees_are_scattered_twice_then_they_stand_where_they_stood() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	var first := plan.trees()
	var second := plan.trees()
	expect_eq(first.size(), second.size())
	expect_eq(first[7].at, second[7].at)
	expect_eq(first[7].piece, second[7].piece)


func when_a_tree_stands_by_a_burnt_house_then_it_burnt_too() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	var charred := 0
	for tree in plan.trees():
		expect_eq(str(tree.piece).begins_with("charred"), plan.scorched(tree.at), "%s at %s" % [tree.piece, tree.at])
		charred += int(str(tree.piece).begins_with("charred"))
	expect(charred > 0, "some trees stood near the fires")


func when_a_fence_comes_to_a_road_then_a_way_through_is_left() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	var lengths := plan.fence_lengths()
	expect(lengths.size() > 20, "fences round the yards")
	for length in lengths:
		expect(plan.open_ground(length.at, 0.5, 0.7), "a fence at %s" % length.at)
	expect(lengths.any(func(l: Dictionary) -> bool: return l.piece == "fence_broken"), "some of it broken down")


func when_a_thing_is_set_down_then_it_stands_clear_of_every_building() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	expect_eq(plan.props().size(), plan.set_down.size(), "nothing was set down inside a house")


func when_scrub_is_scattered_then_none_lies_where_people_come_in_or_go_out() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	expect(plan.scrub().size() > 20, "stones and shrubs about the village")
	for thing in plan.scrub():
		for name: String in plan.places:
			var clear := VillagePlan.WAY_CLEAR + (VillagePlan.STONES_REACH if str(thing.model).begins_with("rock") else 0.0)
			expect(thing.at.distance_to(plan.places[name]) >= clear, "%s by %s" % [thing.model, name])


func when_a_building_has_a_door_then_the_way_through_it_runs_from_outside_to_inside() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	var hall := plan.building("hall")
	var ways := hall.ways_through()
	expect_eq(ways.size(), hall.wall_runs().ways.size(), "one for each way in")
	for way: Array in ways:
		var inside := hall.footprint()
		expect(Geometry2D.is_point_in_polygon(way[0], inside) != Geometry2D.is_point_in_polygon(way[1], inside), "one end in, one end out: %s" % str(way))


func when_a_length_is_laid_at_a_turn_then_half_along_runs_from_its_middle_to_one_end() -> void:
	expect_eq(VillagePlan.half_along(0.0, 4.0), Vector2(2, 0), "unturned, it runs east")
	var north := VillagePlan.half_along(PI / 2.0, 6.0)
	expect_near(north.x, 0.0, 0.0001)
	expect_near(north.y, -3.0, 0.0001, "a quarter turn, it runs north")


func _hut() -> PlanBuilding:
	var b := PlanBuilding.new()
	b.id = "hut"
	b.size = Vector2(6, 4)
	b.openings = {"front": [["door", 3.0, 1.0]]}
	return b


func when_a_place_is_inside_a_buildings_walls_then_building_index_names_it_and_a_margin_reaches_further() -> void:
	var plan := VillagePlan.new()
	plan.buildings = [_hut()]
	expect_eq(plan.building_index(Vector2(1, 1)), 0)
	expect_eq(plan.building_index(Vector2(3.5, 0)), -1, "just outside its end wall")
	expect_eq(plan.building_index(Vector2(3.5, 0), 1.0), 0, "but within a metre of it")


func when_a_spot_is_asked_for_in_a_room_then_it_stands_inside_the_walls_off_them() -> void:
	var hut := _hut()
	var corner := hut.spot_in(Vector2(1, 1))
	expect(Geometry2D.is_point_in_polygon(corner, hut.footprint()), "inside: %s" % str(corner))
	expect_near(corner.x, 3.0 - hut.thick - PlanBuilding.ROOM_OFF_WALLS, 0.0001)


func when_a_building_has_a_door_then_its_doorstep_is_outside_it() -> void:
	var hut := _hut()
	var steps := hut.doorsteps()
	expect_eq(steps.size(), 1)
	expect_false(Geometry2D.is_point_in_polygon(steps[0], hut.footprint()))
	expect_near(steps[0].y, 2.0 + PlanBuilding.DOORSTEP, 0.0001, "a pace out of its front wall")
