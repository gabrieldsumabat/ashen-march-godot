extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _raid() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {FactionDb.BANDITS: 1.0, FactionDb.HOST: 0.0, FactionDb.THE_ORDER: 0.0}, Dice.new(21))
	d.populate()
	return d


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, NOBODY)
		d.raid.advance(1.0)


func _roaming(d: RaidDirector, gang_id: int) -> Array:
	return d.bands.filter(func(b: Warband) -> bool: return b.gang_id == gang_id and not b.in_hall and not b.is_gone())


func _wipe(d: RaidDirector, b: Warband) -> void:
	for i in b.units.size():
		d.report_death(b.id, i, false, b.pos)


func when_a_raid_begins_then_no_gang_leader_roams_the_map() -> void:
	var d := _raid()
	for b: Warband in d.bands:
		if b.faction == FactionDb.BANDITS and not b.in_hall:
			expect_eq(b.leader_rank, "", "%s led by %s" % [b.gang_name, b.title])


## A gang that has spent nothing yet this raid, its lieutenants and boss still at home.
func _roamer_gang(d: RaidDirector) -> Gang:
	d.bandits.gangs = Gangs.fresh(Dice.new(5))
	for g: Gang in d.bandits.gangs.list:
		if not g.holds_hall:
			return g
	return null


func when_a_gang_is_rich_then_it_buys_the_best_party_it_can_and_keeps_back_two() -> void:
	var d := _raid()
	var g := _roamer_gang(d)
	var cheap := GangBank.cheapest(g.style)
	g.bank = cheap * 10.0
	var b := d.bandits.buy_party(g)
	expect_eq(b.leader_rank, "", "no leader while it is rich")
	var spent := cheap * 10.0 - g.bank
	expect(spent <= cheap * 8.0 + 0.01, "it keeps back two: spent %.0f of %.0f" % [spent, cheap * 10.0])
	expect(spent > cheap * 1.01 or GangBank.parties(g.style).size() == 1, "and buys better than its cheapest")


func when_a_gang_can_pay_for_two_more_then_its_lieutenant_comes_out_with_the_cheapest() -> void:
	var d := _raid()
	var g := _roamer_gang(d)
	g.bank = GangBank.cheapest(g.style) * 2.5
	var b := d.bandits.buy_party(g)
	expect_eq(b.leader_rank, LeaderRank.LIEUTENANT)
	expect_has(g.lieutenants, b.title)
	expect_eq(b.units.slice(1), GangBank.parties(g.style)[0], "with its cheapest party")
	expect_near(g.bank, GangBank.cheapest(g.style) * 1.5, 0.01, "he costs nothing: his men do")


func when_a_gang_is_down_to_its_last_party_then_its_boss_comes_out() -> void:
	var d := _raid()
	var g := _roamer_gang(d)
	g.bank = GangBank.cheapest(g.style) * 1.2
	var b := d.bandits.buy_party(g)
	expect_eq(b.leader_rank, LeaderRank.BOSS)
	expect_eq(b.title, g.boss)
	expect(d.bandits.buy_party(g) == null, "and then it can pay for nothing more")


func when_the_gang_holding_the_hall_is_down_to_its_last_party_then_its_boss_stays_in_the_hall() -> void:
	var d := _raid()
	var hall: Gang = d.bandits.gangs.hall_holder()
	if hall == null:
		return
	hall.bank = GangBank.cheapest(hall.style) * 1.2
	var b := d.bandits.buy_party(hall)
	expect(b.leader_rank != LeaderRank.BOSS, "he keeps to his hall")


func when_a_party_gets_out_then_its_gang_gets_its_mens_cost_back_and_twice_its_haul() -> void:
	var d := _raid()
	var g := _roamer_gang(d)
	var b := d.bandits.buy_party(g)
	d.add(b)
	var before := g.bank
	b.loot.append(Item.make("arming_sword"))
	var haul := GangBank.haul(b)
	d.note_left(b)
	var men := 0.0
	for p in b.prices:
		men += p
	expect_near(g.bank - before, men + 2.0 * haul, 0.01)


func when_a_party_is_wiped_out_then_its_gang_gets_half_what_it_had_looted() -> void:
	var d := _raid()
	var g := _roamer_gang(d)
	var b := d.bandits.buy_party(g)
	d.add(b)
	b.loot.append(Item.make("arming_sword"))
	var haul := GangBank.haul(b)
	var before := g.bank
	_wipe(d, b)
	expect_near(g.bank - before, 0.5 * haul, 0.01)


func when_no_gang_can_pay_for_a_party_then_none_comes_in() -> void:
	var d := _raid()
	for g: Gang in d.bandits.gangs.list:
		g.bank = 0.0
	var before := d.bands.size()
	d.bandits.send_in_by_the_ways("", [] as Array[Vector2], true, 3)
	expect_eq(d.bands.size(), before)
