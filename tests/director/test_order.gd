extends TestCase


func _director(seed_value := 3) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "day": 9, "start_id": "cellar", "minutes": 18.0})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 0.0, FactionDb.BANDITS: 0.0, FactionDb.THE_ORDER: 1.0}, Dice.new(seed_value))
	d.populate()
	return d


func _church(d: RaidDirector) -> Dictionary:
	return MapDb.church_zone_in(d.raid.map)


func when_the_order_comes_then_every_party_holds_a_post_by_the_abbey_church() -> void:
	FactionDb.church_war = true
	var d := _director()
	var church := _church(d)
	expect_eq(church.id, "abbey_church")
	var order := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.THE_ORDER)
	expect(not order.is_empty())
	for b in order:
		expect_eq(b.objective_kind(), GuardObjective.KIND)
		expect(b.post.distance_to(church.pos) <= float(church.radius), "%s from the church" % b.post.distance_to(church.pos))
		expect_eq(b.morale, 0.0, "they never run")


func when_parties_arrive_by_road_then_none_are_the_order() -> void:
	var d := _director(4)
	for i in 30:
		var b := d.roller.roll_band(true)
		expect(b == null or b.faction != FactionDb.THE_ORDER, "roll %d came by road as the Order" % i)


func when_you_kill_one_of_the_order_then_the_brothers_close_ranks() -> void:
	FactionDb.church_war = true
	var d := _director(5)
	var order := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.THE_ORDER)
	var a: Warband = order[0]
	expect(a.aggression < Aggression.BOLD, "wary at first")
	d.report_death(a.id, a.units.size() - 1, true, a.pos)
	for b in order:
		expect(b.aggression >= Aggression.BOLD, "party %d still at aggression %d" % [b.id, b.aggression])
		expect_eq(b.objective_kind(), GuardObjective.KIND, "they stay by the church")
