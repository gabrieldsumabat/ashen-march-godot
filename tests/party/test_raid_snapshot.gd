extends TestCase


func _raid() -> RaidState:
	return RaidSetup.create({"map_id": "dunmere", "seed": 11, "day": 4})


## The raid as a guest gets it: through the wire and back.
func _over_the_wire(raid: RaidState) -> RaidState:
	var res := PartyWire.decode(PartyWire.encode("raid", RaidSnapshot.of(raid, 1)))
	expect(res.ok, str(res.get("error", "")))
	return RaidSnapshot.build(res.payload)


func when_a_raid_is_sent_to_a_guest_then_the_guest_has_the_same_map_way_in_and_clock() -> void:
	var raid := _raid()
	raid.elapsed = 120.0
	var back := _over_the_wire(raid)
	expect_eq(back.map_id, "dunmere")
	expect_eq(back.start_id, raid.start_id)
	expect_eq(back.road_open, raid.road_open)
	expect_eq(back.weather, raid.weather)
	expect_near(back.duration, raid.duration, 0.01)
	expect_near(back.elapsed, 120.0, 0.01)


func when_a_raid_is_sent_to_a_guest_then_every_container_holds_the_same() -> void:
	var raid := _raid()
	var back := _over_the_wire(raid)
	expect_eq(back.containers.size(), raid.containers.size())
	for id in raid.containers:
		var a: RaidContainer = raid.containers[id]
		var b: RaidContainer = back.containers[id]
		expect_eq(b.kind, a.kind, id)
		expect_eq(b.lock_key, a.lock_key, id)
		expect_eq(b.grid.items().size(), a.grid.items().size(), id)
		expect_near(b.pos.distance_to(a.pos), 0.0, 0.001, id)


func when_a_raid_is_sent_then_the_captives_come_with_it() -> void:
	var raid := _raid()
	var back := _over_the_wire(raid)
	expect_eq(back.captives.keys(), raid.captives.keys())


func when_a_body_falls_on_the_host_then_a_guest_can_add_it() -> void:
	var raid := _raid()
	var back := _over_the_wire(raid)
	var gear := {"weapon": Item.make("seax"), "body": Item.make("gambeson")}
	var body_id := raid.add_body(Vector2(10, 20), [Item.make("bread")] as Array[Item], "Levy (Duke's Host)", gear)
	var res := PartyWire.decode(PartyWire.encode("box", RaidSnapshot.box(raid.container(body_id))))
	expect(res.ok)
	var c := RaidSnapshot.take_box(back, res.payload)
	expect_eq(c.kind, "body")
	expect_eq(c.grid.count("bread"), 1)
	expect_eq((c.gear.weapon as Item).id, "seax")


func when_a_guest_closes_a_container_then_its_contents_are_what_the_guest_left() -> void:
	var raid := _raid()
	var id: String = raid.containers.keys()[0]
	var left := ItemGrid.new(5, 4)
	left.add(Item.make("bandage", 2))
	RaidSnapshot.take_contents(raid.container(id), left.to_dict(), [], [])
	expect_eq(raid.container(id).grid.items().size(), 1)
	expect_eq(raid.container(id).grid.count("bandage"), 2)


func when_a_party_holds_a_way_out_then_the_guest_hears_of_it() -> void:
	var raid := _raid()
	var back := _over_the_wire(raid)
	raid.held_exits = {"north_road": "host"}
	RaidSnapshot.take_held(back, RaidSnapshot.held(raid))
	expect_eq(back.held_exits, {"north_road": "host"})


func when_a_raid_with_a_full_size_seed_is_sent_then_the_guest_rolls_from_the_same_seed() -> void:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 4000000000, "day": 4})
	expect_eq(_over_the_wire(raid).seed_value, raid.seed_value, "the seed the guest's world, grass and rolls grow from")
