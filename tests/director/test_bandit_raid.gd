extends TestCase
## The raid as the user laid it out (2026-12-02): the Host holds the village, the bandit lord sits in
## the Reeve's Hall out of its sight, and a gang's party comes in by each way in to loot, leaving once
## its sacks are half full, fighting or going round what it meets by the odds.

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _raid(seed_value := 21) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, MapDb.get_map("dunmere").presence, Dice.new(seed_value))
	d.populate()
	return d


func _lord(d: RaidDirector) -> Warband:
	for b in d.bands:
		if b.in_hall:
			return b
	return null


func when_a_raid_begins_then_the_bandit_lord_holds_the_reeves_hall() -> void:
	var d := _raid()
	var lord := _lord(d)
	expect(lord != null)
	expect_eq(lord.units[0], Gang.BOSS_UNIT)
	expect(lord.pos.distance_to(d.raid.map.boss.pos) < 1.0, "at the Reeve's Hall")


func when_a_raid_begins_then_the_host_holds_the_village_out_of_the_lords_sight() -> void:
	for s in 8:
		var d := _raid(s)
		var lord := _lord(d)
		var host := d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.HOST)
		expect(not host.is_empty(), "seed %d: the Host is there" % s)
		for b: Warband in host:
			expect(b.pos.distance_to(lord.pos) >= RaidGangs.LORD_CLEAR, "seed %d: a Host party %.0f m from the lord" % [s, b.pos.distance_to(lord.pos)])


func when_the_host_walks_its_rounds_then_it_keeps_clear_of_the_lord() -> void:
	var d := _raid()
	var lord := _lord(d)
	var host := Warband.of(FactionDb.HOST, ["levy"])
	for p: Vector2 in d.patrol_points_for(host):
		expect(p.distance_to(lord.pos) >= RaidGangs.LORD_CLEAR)


func when_a_raid_begins_then_a_gangs_party_comes_in_by_each_road_but_yours_and_never_a_conditional_way() -> void:
	var d := _raid()
	var ways := {}
	for e: Dictionary in d.arrivals.roads_in():
		ways[e.id] = e.pos
	for e: Dictionary in d.raid.map.get("exits", []):
		expect(ways.has(e.id) == (str(e.get("rule", "")) in RaidArrivals.ROADS), "%s: only the roads" % e.id)
	var at_ways := 0
	for b in d.bands:
		if b.gang_id >= 0 and not b.in_hall:
			expect(ways.values().any(func(p: Vector2) -> bool: return p.distance_to(b.pos) < 1.0), "a gang party comes in by a road")
			expect(b.pos.distance_to(ways.south_ford) > 1.0, "never by the way you came in")
			expect_has([LootObjective.KIND, ProwlObjective.KIND], b.objective_kind())
			at_ways += 1
	expect(at_ways >= 1, "%d parties at the roads" % at_ways)


func when_the_church_war_is_off_then_the_church_sides_are_not_there() -> void:
	FactionDb.church_war = false
	var d := _raid()
	for b in d.bands:
		expect_lacks(FactionDb.CHURCH_SIDES, b.faction)


func when_bandits_come_up_then_they_are_the_bandits_own_men() -> void:
	var d := _raid()
	for b in d.bands:
		if b.faction == FactionDb.BANDITS:
			for u in b.units:
				expect_eq(str(FactionDb.UNITS[u].get("side", "")), FactionDb.BANDITS, u)


func when_a_gangs_party_is_more_than_half_full_then_it_makes_for_a_way_out() -> void:
	var d := _raid()
	var b: Warband = d.bands.filter(func(x: Warband) -> bool: return x.objective_kind() == LootObjective.KIND)[0]
	while b.fill() <= LootObjective.EXTRACT_AT:
		b.loot.append(Item.make("silver_ring"))
	d.step()
	expect_eq(b.objective_kind(), LeaveObjective.KIND)


func when_a_thrall_carries_a_sack_then_he_carries_off_more_than_a_levy() -> void:
	expect(Warband.of(FactionDb.BANDITS, ["bandit_thrall"]).carry_cells() > Warband.of(FactionDb.BANDITS, ["bandit_levy"]).carry_cells())


func when_a_party_meets_a_stronger_one_with_loot_then_it_runs_round_it_for_a_way_out() -> void:
	var d := _raid()
	var b := d.bandits.buy_party(d.bandits.gangs.list[0])
	b.style = "knifemen"
	b.pos = Vector2(0, 0)
	d.add(b)
	while b.fill() < BanditNerve.FLEES_WITH:
		b.loot.append(Item.make("silver_ring"))
	expect_false(d.bandits.meets(b, Vector2(5, 0), 99, false))
	expect_eq(b.objective_kind(), LeaveObjective.KIND)
	expect(b.is_going_round())


func when_a_party_already_in_the_fight_weighs_the_odds_then_it_fights() -> void:
	var d := _raid()
	var b := d.bandits.buy_party(d.bandits.gangs.list[0])
	b.engaged = true
	expect(d.bandits.meets(b, Vector2(5, 0), 99, false))


func when_crows_prowl_and_a_fight_is_heard_then_they_go_to_it() -> void:
	var d := _raid()
	var b := Warband.of(FactionDb.BANDITS, ["bandit_thrall", "bandit_thrall"])
	b.style = "crows"
	b.adopt(StrategyBook.PROWL)
	b.pos = Vector2(0, 0)
	d.add(b)
	d.hear(Vector2(30, 0), "fight")
	d.step()
	expect(b.has_dest and b.dest.distance_to(Vector2(30, 0)) < 1.0, str(b.dest))
	expect_eq(b.speed, Warband.HURRY)


func when_a_fight_is_far_off_then_the_crows_do_not_hear_it() -> void:
	var d := _raid()
	d.hear(Vector2(0, 0), "fight")
	expect_eq(d.noise_near(Vector2(RaidDirector.HEARS_FIGHT + 10.0, 0)), Vector2.INF)


func when_a_light_is_carried_by_day_then_it_draws_nobody() -> void:
	var d := _raid()
	d.hear(Vector2(0, 0), "light")
	expect_eq(d.noise_near(Vector2(5, 0)), Vector2.INF, "only after dusk")


func when_a_party_goes_round_then_it_takes_up_its_errand_after() -> void:
	var d := _raid()
	var b: Warband = d.bands.filter(func(x: Warband) -> bool: return x.objective_kind() == LootObjective.KIND)[0]
	b.go_round(b.pos + Vector2(10, 0), b.pos + Vector2(40, 0), Warband.WALK)
	for i in int(Detour.TIME) + 1:
		d.step()
	expect_false(b.is_going_round())
