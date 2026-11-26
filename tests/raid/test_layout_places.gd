extends TestCase

var map := MapDb.get_map("dunmere")
var layout := MapDb.layout("dunmere")


func _container(id: String) -> Dictionary:
	for c in map.containers:
		if c.id == id:
			return c
	return {}


func when_dunmere_is_built_from_its_layout_then_it_has_the_browser_versions_places() -> void:
	expect_eq(map.containers.size(), 89)
	expect_eq(map.zones.size(), 8)
	expect_eq(map.buildings.size(), 17)
	expect_near(float(map.half_size), 120.0, 0.001)


func when_quest_items_are_placed_then_each_lies_in_its_container() -> void:
	expect_has(_container("strongroom_coffer").get("extra", []), "company_colours")
	expect_has(_container("undercroft_chest").get("extra", []), "tithe_ledger")
	expect_has(_container("smithy_toolbox").get("extra", []), "tongs")
	expect_has(_container("wild_courier").get("extra", []), "route_map")


func when_a_container_stands_in_a_locked_room_then_it_needs_that_rooms_key() -> void:
	expect_eq(_container("strongroom_coffer").get("lock", ""), "reeve_key")
	expect_eq(_container("undercroft_barrel").get("lock", ""), "undercroft_key")
	expect_eq(_container("hall_chest").get("lock", ""), "", "the hall itself is open")


## Everything the player or a party must reach is on open ground and joined to the green,
## where the roads meet.
func when_every_place_is_walked_to_from_the_hub_then_the_walk_arrives() -> void:
	var hub: Vector2 = map.anchors.hub
	var places: Array[Vector2] = []
	for list_name in ["starts", "exits", "containers", "captives"]:
		for e in map[list_name]:
			places.append(e.pos)
	places.append_array(map.anchors.patrol)
	places.append_array(map.anchors.posts)
	places.append(map.boss.pos)
	for p in places:
		expect(layout.walkable_at(p), "%s stands on open ground" % str(p))
		var path := layout.path(hub, p)
		expect(not path.is_empty() and path[path.size() - 1].distance_to(p) < 1.5, "%s can be walked to" % str(p))


func when_osric_is_placed_then_he_is_held_in_the_smithy() -> void:
	var osric: Dictionary = map.captives[0]
	expect_eq(osric.id, "osric")
	expect_eq(MapDb.zone_at("dunmere", osric.pos), "smithy")


func when_black_tom_is_placed_then_he_holds_the_reeves_hall() -> void:
	expect_eq(MapDb.zone_at("dunmere", map.boss.pos), "reeve_hall")
