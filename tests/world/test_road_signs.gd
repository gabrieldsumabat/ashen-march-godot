extends TestCase


func _crossroads() -> VillagePlan:
	var plan := VillagePlan.new()
	plan.half = 90.0
	plan.roads = [
		{"width": 3.0, "points": PackedVector2Array([Vector2(-88, 0), Vector2(88, 0)])},
		{"width": 3.0, "points": PackedVector2Array([Vector2(0, 0), Vector2(0, -88)])},
	]
	return plan


func _named() -> Array:
	return [{"name": "The West Gate", "at": Vector2(-85, 0)}, {"name": "The East Gate", "at": Vector2(85, 0)},
		{"name": "The North Gate", "at": Vector2(0, -85)}]


func when_a_road_ends_on_another_then_a_post_stands_at_the_meeting() -> void:
	var meetings := RoadSigns.meetings(_crossroads())
	expect_eq(meetings.size(), 1)
	expect_eq(meetings[0], Vector2.ZERO)


func when_a_road_ends_at_the_maps_edge_then_no_post_stands_there() -> void:
	for meeting in RoadSigns.meetings(_crossroads()):
		expect(maxf(absf(meeting.x), absf(meeting.y)) < 80.0, "none at the edge")


func when_a_post_stands_where_three_ways_part_then_it_has_an_arm_along_each_naming_where_it_leads() -> void:
	var arms := RoadSigns.arms_at(_crossroads(), Vector2.ZERO, _named())
	expect_eq(arms.size(), 3)
	for arm: Dictionary in arms:
		match str(arm.name):
			"The West Gate":
				expect_near((arm.toward as Vector2).x, -1.0, 0.01)
			"The East Gate":
				expect_near((arm.toward as Vector2).x, 1.0, 0.01)
			"The North Gate":
				expect_near((arm.toward as Vector2).y, -1.0, 0.01)
			_:
				expect(false, "an arm names %s" % arm.name)


func when_a_road_leads_nowhere_with_a_name_then_it_has_no_arm() -> void:
	var arms := RoadSigns.arms_at(_crossroads(), Vector2.ZERO, _named().slice(0, 2))
	expect_eq(arms.size(), 2)


func when_a_road_goes_on_as_another_then_the_arm_names_where_that_one_leads() -> void:
	var plan := _crossroads()
	plan.roads[1] = {"width": 3.0, "points": PackedVector2Array([Vector2(0, 0), Vector2(0, -40)])}
	plan.roads.append({"width": 2.0, "points": PackedVector2Array([Vector2(0, -40), Vector2(-30, -85)])})
	var named := _named()
	named[2] = {"name": "The Drove", "at": Vector2(-30, -85)}
	var names: Array = RoadSigns.arms_at(plan, Vector2.ZERO, named).map(func(arm: Dictionary) -> String: return str(arm.name))
	expect(names.has("The Drove"), "the lane's arm names the drove beyond it: %s" % str(names))


func when_a_post_is_stood_then_it_is_off_the_road() -> void:
	var plan := _crossroads()
	var at := RoadSigns.beside(plan, Vector2.ZERO)
	expect(plan.to_the_road(at) >= 1.5 + RoadSigns.STAND_OFF - 0.01, "clear of the road's edge")
	expect(at.length() < 8.0, "and still at the meeting")


func when_dunmere_is_signed_then_every_post_names_at_least_two_places_and_stands_on_open_ground() -> void:
	var plan := VillagePlan.load_plan("dunmere")
	var named: Array = []
	for zone: Dictionary in plan.zones:
		named.append({"name": zone.name, "at": zone.pos})
	for place: String in plan.places:
		named.append({"name": place, "at": plan.places[place]})
	var posts := RoadSigns.posts(plan, named)
	expect(posts.size() >= 4, "Dunmere has signposts: %d" % posts.size())
	for post: Dictionary in posts:
		expect((post.arms as Array).size() >= 2, "a post at %s points two ways" % post.at)
		expect(plan.open_ground(post.at, 0.5, 0.5), "the post at %s is on open ground" % post.at)
