extends TestCase

var map := MapDb.get_map("dunmere")
var layout := MapDb.layout("dunmere")


func _container(id: String) -> Dictionary:
	for c in map.containers:
		if c.id == id:
			return c
	return {}


func when_dunmere_is_built_from_its_village_then_it_has_the_villages_places() -> void:
	expect_eq(map.containers.size(), 274)
	expect_eq(map.zones.size(), 26)
	expect_eq(map.buildings.size(), 73)
	expect_near(float(map.half_size), 150.0, 0.001)
	expect_eq(map.bounds, Rect2(-150, -150, 300, 252))


func when_quest_items_are_placed_then_each_lies_in_its_container() -> void:
	for id: String in ["rock_shed_crate", "outpost_hall_crate", "abbey_barn_crate", "castle_smithy_toolbox", "abbey_church_chest"]:
		expect_false(_container(id).is_empty(), id + " is on the map")
	expect_has(_container("rock_shed_crate").get("extra", []), "cart_axle")
	expect_has(_container("outpost_hall_crate").get("extra", []), "cart_wheels")
	expect_has(_container("abbey_barn_crate").get("extra", []), "cart_frame")
	expect_has(_container("castle_smithy_toolbox").get("extra", []), "cart_fittings")
	expect_has(_container("strongroom_coffer").get("extra", []), "company_colours")
	expect_has(_container("undercroft_chest").get("extra", []), "tithe_ledger")
	expect_has(_container("smithy_toolbox").get("extra", []), "tongs")
	expect_has(_container("wild_courier").get("extra", []), "route_map")


func when_the_war_has_not_come_to_it_then_the_casket_lies_in_no_container() -> void:
	for c: Dictionary in map.containers:
		expect_lacks(c.get("extra", []), WarQuests.CASKET, str(c.id))


func when_the_sultans_camp_is_built_then_it_keeps_its_own_goods_and_the_sacristy_is_locked() -> void:
	expect_eq(str(_container("sultan_lines_coffer").place), "warcamp")
	expect_eq(LootQuality.of(map, "warcamp", _container("sultan_lines_coffer").pos), LootQuality.NONE, "left out of the rule, like a hold")
	expect_eq(_container("sacristy_chest").get("lock", ""), "sacristy_key")
	expect_eq(_container("abbey_church_chest").get("lock", ""), "", "the church itself stands open")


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


func when_a_store_stands_in_a_hold_then_it_is_the_holds_own_and_no_party_loots_it() -> void:
	var map := MapDb.get_map("dunmere")
	for hold: Dictionary in map.holds:
		if hold.get("after_war", false):
			continue   # the abbey is no band's until the holy war is over: its stores are the abbey's
		var zone := MapDb.zone_in(map, str(hold.id))
		for c: Dictionary in map.containers:
			if (c.pos as Vector2).distance_to(zone.pos) <= float(zone.radius):
				expect_eq(str(c.place), LootQuality.HOLD, "%s at %s" % [c.id, hold.name])
				expect_false(str(c.place) in LootObjective.HOUSES)
