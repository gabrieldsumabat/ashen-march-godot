extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _raid() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "cellar"})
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


func _home(d: RaidDirector, g: Gang) -> Warband:
	for b in d.bands:
		if b.gang_id == g.id and b.leader_rank == LeaderRank.BOSS:
			return b
	return null


## The kind of party whose cheapest costs least, and that cost.
func _cheapest_kind() -> String:
	var best := ""
	for kind: String in GangStyles.STYLES:
		if best == "" or GangBank.cheapest(kind) < GangBank.cheapest(best):
			best = kind
	return best


func when_a_raid_begins_then_no_party_out_of_a_hold_is_led_by_its_bands_leader() -> void:
	var d := _raid()
	for b: Warband in d.bands:
		if b.faction == FactionDb.BANDITS and not b.in_hall and b.ground.is_empty():
			expect(b.leader_rank != LeaderRank.BOSS, "%s led by %s" % [b.gang_name, b.title])


func when_a_band_buys_a_party_then_its_kind_is_any_the_bank_can_pay_for() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	var kinds := {}
	for i in 40:
		g.bank = 100000.0
		var b := d.bandits.buy_party(g)
		expect(GangStyles.STYLES.has(b.style), b.style)
		kinds[b.style] = true
	expect(kinds.size() > 2, "kinds bought: %s" % str(kinds.keys()))
	var cheap := _cheapest_kind()
	for i in 10:
		g.bank = GangBank.cheapest(cheap) * 1.01
		g.style = cheap
		g.lieutenants.clear()
		var b := d.bandits.buy_party(g)
		expect_eq(b.style, cheap, "only the cheapest kind can be paid for")


func when_a_band_is_rich_then_it_buys_the_best_party_of_its_kind_and_keeps_back_two() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	for i in 10:
		g.bank = 100000.0
		var b := d.bandits.buy_party(g)
		expect_eq(b.leader_rank, "", "no leader while it is rich")
		var spent := 100000.0 - g.bank
		expect(GangBank.parties_left(g.bank, b.style) >= GangBank.KEEPS_BACK, "it keeps back two of the %s: spent %.0f" % [b.style, spent])
		expect(spent >= GangBank.cheapest(b.style) - 0.01)


func when_a_band_can_pay_for_two_more_then_its_lieutenant_comes_out_with_the_cheapest_of_its_own_kind() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	g.style = _cheapest_kind()
	g.lieutenants.assign(["Hob Lieutenant"])
	g.bank = GangBank.cheapest(g.style) * 2.5
	var b := d.bandits.buy_party(g)
	expect_eq(b.leader_rank, LeaderRank.LIEUTENANT)
	expect_eq(b.title, "Hob Lieutenant")
	expect_eq(b.style, g.style)
	expect_eq(b.units.slice(1), GangBank.parties(g.style)[0], "with its cheapest party")
	expect_near(g.bank, GangBank.cheapest(g.style) * 1.5, 0.01, "he costs nothing: his men do")


func when_a_band_is_down_to_its_last_party_then_its_leader_comes_out_of_his_hold_with_his_guard() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	var home := _home(d, g)
	expect_false(home.ground.is_empty(), "he keeps his hold")
	var size := d.bands.size()
	g.bank = GangBank.cheapest(g.style) * 1.2
	var b := d.bandits.send_out(g)
	expect(b == home, "the same party: him and his guard")
	expect_eq(b.title, g.boss)
	expect(b.ground.is_empty(), "he keeps to his hold no longer")
	expect_eq(d.bands.size(), size, "no new party")


func when_a_bands_leader_is_killed_then_the_band_sends_no_more_and_its_men_out_break() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	var home := _home(d, g)
	var out: Array = d.bands.filter(func(b: Warband) -> bool: return b.gang_id == g.id and b != home)
	expect_false(out.is_empty())
	d.report_death(home.id, 0, true, home.pos)
	for b: Warband in out:
		expect(b.breaking, "his men out lose heart")
	g.bank = 100000.0
	expect(d.bandits.send_out(g) == null, "a broken band sends nothing")
	expect_false(d.bandits.in_the_field(g))


func when_a_bands_leader_is_killed_then_its_hold_pays_it_nothing_more() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	d.report_death(_home(d, g).id, 0, true, _home(d, g).pos)
	var bank := g.bank
	d.raid.advance(RaidGangs.INCOME_EVERY + 1.0)
	d.step()
	expect_near(g.bank, bank, 0.01)


func when_a_hold_pays_then_its_band_gets_its_income_at_the_start_and_every_ten_minutes() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	var income := float(MapDb.hold_in(d.raid.map, g.hold).income)
	var bank := g.bank
	d.raid.advance(RaidGangs.INCOME_EVERY - 2.0)
	d.step()
	expect_near(g.bank, bank, 0.01, "not before its time")
	d.raid.advance(2.0)
	d.step()
	expect_near(g.bank, bank + income, 0.01)


func when_a_raid_begins_then_a_share_of_each_bands_bank_lies_in_its_hoard() -> void:
	var d := _raid()
	for g: Gang in d.bandits.gangs.list:
		var hold := MapDb.hold_in(d.raid.map, g.hold)
		var hoard: RaidContainer = null
		for c: RaidContainer in d.raid.containers.values():
			if c.kind == "hoard" and c.pos.distance_to(hold.pos) <= float(hold.radius) + 10.0:
				hoard = c
		expect(hoard != null, g.hold + " has a hoard")
		if hoard == null:
			continue
		var silver := 0
		for it in hoard.grid.items():
			if it.id == "coin":
				silver += it.count
		expect(silver > 0, g.hold + " hoard holds silver")


func when_coin_is_taken_from_a_hoard_then_its_band_has_that_much_less() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
	var hold := MapDb.hold_in(d.raid.map, g.hold)
	var hoard: RaidContainer = null
	for c: RaidContainer in d.raid.containers.values():
		if c.kind == "hoard" and c.pos.distance_to(hold.pos) <= float(hold.radius) + 10.0:
			hoard = c
	var purse: Item = hoard.grid.items()[0]
	var worth := purse.value()
	var bank := g.bank
	hoard.grid.remove(purse)
	d.step()
	expect_near(g.bank, bank - worth, 0.01)


func when_a_party_gets_out_then_its_gang_gets_its_mens_cost_back_and_twice_its_haul() -> void:
	var d := _raid()
	var g := d.bandits.gangs.list[0]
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
	var g := d.bandits.gangs.list[0]
	var b := d.bandits.buy_party(g)
	d.add(b)
	b.loot.append(Item.make("arming_sword"))
	var haul := GangBank.haul(b)
	var before := g.bank
	_wipe(d, b)
	expect_near(g.bank - before, 0.5 * haul, 0.01)


func when_no_band_can_pay_for_a_party_then_none_sets_out() -> void:
	var d := _raid()
	for g: Gang in d.bandits.gangs.list:
		g.bank = 0.0
		g.lieutenants.clear()
		expect(d.bandits.buy_party(g) == null, g.hold)
	var before := d.bands.size()
	d.bandits.send_out_the_first()
	expect_eq(d.bands.size(), before)
