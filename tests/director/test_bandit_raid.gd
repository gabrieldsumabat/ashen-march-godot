extends TestCase
## The raid as the user laid it out (2026-12-02): the Host holds the village, the bandit lord sits in
## the Reeve's Hall out of its sight, and each band keeps its hold and sends a party out of it to loot, leaving once
## its sacks are half full, fighting or going round what it meets by the odds.

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _raid(seed_value := 21) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": seed_value, "start_id": "cellar"})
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
			expect(b.pos.distance_to(lord.pos) >= GangGround.LORD_CLEAR, "seed %d: a Host party %.0f m from the lord" % [s, b.pos.distance_to(lord.pos)])


func when_the_host_walks_its_rounds_then_it_keeps_clear_of_the_lord() -> void:
	var d := _raid()
	var lord := _lord(d)
	var host := Warband.of(FactionDb.HOST, ["levy"])
	for p: Vector2 in d.patrol_points_for(host):
		expect(p.distance_to(lord.pos) >= GangGround.LORD_CLEAR)


func when_a_raid_begins_then_each_bands_leader_is_inside_the_main_house_of_its_hold_with_his_guard() -> void:
	var d := _raid()
	for g: Gang in d.bandits.gangs.list:
		var hold := MapDb.hold_in(d.raid.map, g.hold)
		var at_home := d.bands.filter(func(b: Warband) -> bool: return b.gang_id == g.id and b.leader_rank == LeaderRank.BOSS)
		expect_eq(at_home.size(), 1, g.hold)
		var b: Warband = at_home[0]
		expect_eq(b.title, g.boss)
		expect_eq(b.units[0], Gang.BOSS_UNIT)
		expect(b.units.size() > 1, "with his guard")
		expect(b.pos.distance_to(hold.house) < 1.0, "in the house of " + g.hold)
		expect(MapDb.village("dunmere").building_index(hold.house) >= 0, "%s: its house is a building" % g.hold)
		expect_eq(b.home, hold.gate as Vector2)
		expect_eq(b.ground.pos, hold.house as Vector2, "he fights whoever comes into his house")
		expect_near(float(b.ground.radius), RaidGangs.HOUSE_GROUND, 0.001, "and nobody outside it")


func when_a_raid_begins_then_each_bands_lieutenant_keeps_the_gate_of_its_hold_with_a_few_men() -> void:
	var d := _raid()
	for g: Gang in d.bandits.gangs.list:
		var hold := MapDb.hold_in(d.raid.map, g.hold)
		var at_gate := d.bands.filter(func(b: Warband) -> bool: return b.gang_id == g.id and b.leader_rank == LeaderRank.LIEUTENANT)
		expect_eq(at_gate.size(), 1, g.hold)
		var b: Warband = at_gate[0]
		expect_eq(b.title, g.lieutenants[0])
		expect_eq(b.units[0], Gang.LIEUTENANT_UNIT)
		expect_eq(b.units.slice(1), GangBank.parties(g.style)[0], "with the band's cheapest party")
		expect(b.pos.distance_to(hold.gate) < 1.0, "at the gate of " + g.hold)
		expect_eq(b.objective_kind(), GuardObjective.KIND)
		expect_eq(b.ground.pos, MapDb.zone_in(d.raid.map, g.hold).pos, "he fights whoever comes into the hold")
		expect_near(float(b.ground.radius), float(hold.radius), 0.001)


func when_a_band_has_no_lieutenant_then_its_men_keep_the_gate_without_one() -> void:
	var gangs := Gangs.fresh(Dice.new(3))
	gangs.list[0].lieutenants.clear()
	var d := RaidDirector.new(RaidSetup.create({"map_id": "dunmere", "seed": 5}), {FactionDb.HOST: 0.0, FactionDb.BANDITS: 1.0}, Dice.new(5))
	d.bandits.gangs = gangs
	d.populate()
	var g := gangs.list[0]
	var gate: Vector2 = MapDb.hold_in(d.raid.map, g.hold).gate
	var there := d.bands.filter(func(b: Warband) -> bool: return b.gang_id == g.id and b.keeps_ground() and b.pos.distance_to(gate) < 1.0)
	expect_eq(there.size(), 1)
	expect_eq((there[0] as Warband).leader_rank, "")
	expect_eq((there[0] as Warband).units, GangBank.parties(g.style)[0])


func when_a_raid_begins_then_one_party_of_each_band_sets_out_from_its_holds_gate() -> void:
	var d := _raid()
	for g: Gang in d.bandits.gangs.list:
		var gate: Vector2 = MapDb.hold_in(d.raid.map, g.hold).gate
		var out := d.bands.filter(func(b: Warband) -> bool: return b.gang_id == g.id and not b.keeps_ground())
		expect_eq(out.size(), 1, g.hold)
		var b: Warband = out[0]
		expect(b.pos.distance_to(gate) < 1.0, "%s sets out from its gate" % g.hold)
		expect_eq(b.home, gate)
		expect_has([LootObjective.KIND, ProwlObjective.KIND, HuntObjective.KIND], b.objective_kind())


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


func when_a_gangs_partys_sacks_are_nearly_full_then_it_makes_for_a_way_out() -> void:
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
	var b := d.bandits.supply.buy_party(d.bandits.gangs.list[0])
	b.style = "knifemen"
	b.pos = Vector2(0, 0)
	d.add(b)
	while b.fill() < BanditNerve.FLEES_WITH:
		b.loot.append(Item.make("silver_ring"))
	expect_false(d.bandits.nerve.meets(b, Vector2(5, 0), 99, false))
	expect_eq(b.objective_kind(), LeaveObjective.KIND)
	expect(b.is_going_round())


func when_a_party_already_in_the_fight_weighs_the_odds_then_it_fights() -> void:
	var d := _raid()
	var b := d.bandits.supply.buy_party(d.bandits.gangs.list[0])
	b.engaged = true
	expect(d.bandits.nerve.meets(b, Vector2(5, 0), 99, false))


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


## A party of the Duke's keeping a place, of these men.
func _guard(d: RaidDirector, units: Array, at: Vector2) -> Warband:
	var b := Warband.of(FactionDb.HOST, units)
	b.adopt("hold_place")
	b.holds = "mill"
	b.post = at
	b.pos = at
	d.add(b)
	return b


func _looters(d: RaidDirector, kind: String, units: Array) -> Warband:
	var b := Warband.of(FactionDb.BANDITS, units)
	b.style = kind
	b.gang_id = d.bandits.gangs.list[0].id
	b.band_no = b.gang_id
	d.add(b)
	return b


func when_the_dukes_men_guard_a_place_and_a_party_is_no_match_for_them_then_it_loots_elsewhere() -> void:
	var d := _raid()
	var at := Vector2(60, 60)
	_guard(d, ["host_sergeant", "host_footman", "host_levy", "host_levy"], at)
	var weak := _looters(d, "knifemen", ["bandit_levy", "bandit_levy"])
	expect(d.bandits.nerve.shies_from(weak, at + Vector2(3, 0)))
	expect_false(d.bandits.nerve.shies_from(weak, at + Vector2(GangNerve.HOST_SHY + 5.0, 0)), "what nobody guards it does not shy from")


func when_the_dukes_men_guard_a_place_and_a_party_is_more_than_a_match_for_them_then_it_comes_for_what_they_guard() -> void:
	var d := _raid()
	var at := Vector2(60, 60)
	_guard(d, ["host_levy", "host_levy"], at)
	var strong := _looters(d, "brutes", ["bandit_raider", "bandit_raider", "bandit_marauder", "bandit_marauder"])
	expect_false(d.bandits.nerve.shies_from(strong, at + Vector2(3, 0)))


func when_a_party_that_would_take_the_guard_on_has_full_sacks_then_it_leaves_them_be() -> void:
	var d := _raid()
	var at := Vector2(60, 60)
	_guard(d, ["host_footman", "host_levy"], at)
	var party := _looters(d, "deserters", ["bandit_raider", "bandit_marauder"])
	expect_false(d.bandits.nerve.shies_from(party, at), "with nothing to lose it takes them on")
	for i in 40:
		party.loot.append(Item.make("grain"))
	expect(party.fill() > 0.5, "its sacks are full: %.2f" % party.fill())
	expect(d.bandits.nerve.shies_from(party, at), "with much to lose it wants better odds")


## A party of five raiders on its way to a container, and the Duke's party that guards it.
func _come_for_guarded_loot(d: RaidDirector, units: Array, style: String, guard_units: Array) -> Array[Warband]:
	var charge: RaidContainer = d.raid.containers.values().filter(func(c: RaidContainer) -> bool: return c.place == "barn")[0]
	var guard := Warband.of(FactionDb.HOST, guard_units)
	guard.holds = "tithe_barn"
	guard.pos = charge.pos
	d.add(guard)
	var b := Warband.of(FactionDb.BANDITS, units)
	b.style = style
	b.gang_id = 0
	b.pos = charge.pos + Vector2(15, 0)
	b.set_objective(LootObjective.KIND)
	b.target_container = charge.id
	d.add(b)
	return [b, guard]


func when_a_party_has_come_for_what_the_dukes_guard_keeps_then_it_takes_the_guard_on() -> void:
	var d := _raid()
	var met := _come_for_guarded_loot(d, ["bandit_raider", "bandit_raider", "bandit_raider", "bandit_raider", "bandit_raider"], "brutes", ["host_levy"])
	expect_false(d.bandits.nerve.shies_from(met[0], met[1].pos), "it is more than a match for the guard")
	expect(d.bandits.nerve.weigh(met[0], met[1], 15.0))


func when_a_party_is_no_match_for_the_guard_of_what_it_was_making_for_then_it_goes_round_and_gives_it_up() -> void:
	var d := _raid()
	var met := _come_for_guarded_loot(d, ["bandit_levy"], "knifemen", ["host_footman", "host_footman", "host_footman", "host_footman"])
	expect(d.bandits.nerve.shies_from(met[0], met[1].pos))
	expect_false(d.bandits.nerve.weigh(met[0], met[1], 15.0))
	expect_eq(met[0].target_container, "", "it looks elsewhere")
