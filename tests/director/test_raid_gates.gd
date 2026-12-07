extends TestCase


## Dunmere with ways out of the old kind where its roads leave the map (it has only the cellar now):
## "ferry" at the heath road, "mill_road" at the west road, "old_road" at the north road.
func _director() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 3, "day": 1, "start_id": "cellar", "minutes": 18.0})
	raid.map = raid.map.duplicate()
	var exits: Array = (raid.map.exits as Array).duplicate()
	var names := {"heath_road": "ferry", "west_road": "mill_road", "north_road": "old_road"}
	for r: Dictionary in raid.map.roads_in:
		if names.has(r.id):
			exits.append({"id": names[r.id], "name": names[r.id], "rule": "road", "pos": r.pos})
	raid.map.exits = exits
	return RaidDirector.new(raid, {FactionDb.HOST: 1.0}, Dice.new(2))


func _dunmere() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 3, "day": 1, "start_id": "cellar", "minutes": 18.0})
	return RaidDirector.new(raid, {FactionDb.HOST: 1.0}, Dice.new(2))


func _exit_pos(d: RaidDirector, exit_id: String) -> Vector2:
	for e in d.raid.map.get("exits", []):
		if e.id == exit_id:
			return e.pos
	return Vector2.INF


func _gate_holder(d: RaidDirector, at: Vector2) -> Warband:
	var b := d.make_band(FactionDb.HOST, "patrol")
	b.pos = at
	return b


func when_a_party_looks_for_a_gate_then_it_is_never_the_cellar() -> void:
	var d := _director()
	for e in d.raid.map.get("exits", []):
		var b := _gate_holder(d, e.pos)
		expect_ne(d.gates.free_gate(b), "cellar", "standing at %s" % e.id)


func when_a_party_looks_for_a_gate_on_dunmere_then_there_is_none_for_nobody_holds_the_cellar() -> void:
	var d := _dunmere()
	var b := _gate_holder(d, MapDb.exit_def("dunmere", "cellar").pos)
	expect_eq(d.gates.free_gate(b), "")


func when_a_party_looks_for_a_gate_then_it_takes_the_nearest_free_one() -> void:
	var d := _director()
	var b := _gate_holder(d, _exit_pos(d, "ferry"))
	expect_eq(d.gates.free_gate(b), "ferry")


func when_a_gate_is_held_then_another_party_takes_a_different_one() -> void:
	var d := _director()
	var a := _gate_holder(d, _exit_pos(d, "ferry"))
	a.gate = d.gates.free_gate(a)
	d.add(a)
	var b := _gate_holder(d, _exit_pos(d, "ferry"))
	var second := d.gates.free_gate(b)
	expect_ne(second, "", "there are other ways out")
	expect_ne(second, a.gate, "a held gate is not given twice")


func when_every_gate_is_taken_then_there_is_none_to_hold() -> void:
	var d := _director()
	for e in d.raid.map.get("exits", []):
		var holder := _gate_holder(d, e.pos)
		holder.gate = str(e.id)
		d.add(holder)
	expect_eq(d.gates.free_gate(_gate_holder(d, Vector2.ZERO)), "")


func when_a_gate_post_is_asked_for_then_it_is_a_few_metres_inside_the_gate() -> void:
	var d := _director()
	var exit_pos := _exit_pos(d, "ferry")
	var post := d.gates.gate_post("ferry")
	expect(post.distance_to(exit_pos) <= RaidGates.INSIDE + 0.01, "no further in than the stated distance")
	expect(post.distance_to(d.hub()) < exit_pos.distance_to(d.hub()), "inside, toward the village")


func when_a_party_stands_at_its_gate_then_that_way_out_shows_held_by_its_faction() -> void:
	var d := _director()
	var b := _gate_holder(d, Vector2.ZERO)
	b.adopt(StrategyBook.HOLD_GATE)
	b.gate = "ferry"
	b.post = d.gates.gate_post("ferry")
	b.pos = b.post
	d.add(b)
	d.gates.update_held()
	expect_eq(d.raid.held_exits.get("ferry"), FactionDb.HOST)


func when_a_party_is_too_far_from_its_post_or_has_dropped_the_gate_then_the_way_out_is_not_held() -> void:
	var d := _director()
	var b := _gate_holder(d, Vector2.ZERO)
	b.adopt(StrategyBook.HOLD_GATE)
	b.gate = "ferry"
	b.post = d.gates.gate_post("ferry")
	b.pos = b.post + Vector2(RaidGates.HOLD_RANGE + 1.0, 0.0)
	d.add(b)
	d.gates.update_held()
	expect_false(d.raid.held_exits.has("ferry"), "too far from the post")
	b.pos = b.post
	b.set_objective(PatrolObjective.KIND)
	d.gates.update_held()
	expect_false(d.raid.held_exits.has("ferry"), "no longer holding it")
