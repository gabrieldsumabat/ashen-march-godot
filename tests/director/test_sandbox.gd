extends TestCase
## The arena (raid.tscn -- --arena): an empty map where nobody comes but whom you call up.

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _arena() -> RaidDirector:
	var camp := Campaign.new_game(3)
	return RaidLaunch.begin(camp, "dunmere", "south_ford", 21, {"sandbox": true, "minutes": 600.0}).director


func when_the_arena_opens_then_the_map_is_empty() -> void:
	var d := _arena()
	expect(d.sandbox)
	expect(d.bands.is_empty(), "%d parties" % d.bands.size())


func when_the_arena_runs_then_nobody_comes_in_by_the_roads() -> void:
	var d := _arena()
	for i in 400:
		d.tick(1.0, NOBODY)
		d.raid.advance(1.0)
	expect(d.bands.is_empty())


func when_a_party_is_called_up_then_it_is_its_sides_own_and_holds_where_it_came() -> void:
	for c: Dictionary in SandboxParties.CHOICES:
		var b := SandboxParties.band(str(c.id), Vector2(5, 5), 3, Dice.new(2))
		expect(b != null, str(c.id))
		expect_eq(b.faction, str(c.faction))
		expect_eq(b.objective_kind(), GuardObjective.KIND)
		expect_eq(b.post, Vector2(5, 5))
		expect(not b.units.is_empty(), str(c.id))


func when_the_order_is_called_up_then_it_comes_as_its_lance() -> void:
	var b := SandboxParties.band("order", Vector2.ZERO, 1, Dice.new(1))
	expect_eq(b.units, ["order_knight", "order_man_at_arms", "order_man_at_arms", "order_halberdier"] as Array[String])
	expect_eq(b.tactic, StrategyBook.LINE)


func when_a_gang_is_called_up_then_it_fights_its_way() -> void:
	expect_eq(SandboxParties.band("knifemen", Vector2.ZERO, 1, Dice.new(1)).tactic, StrategyBook.STALK)
	expect_eq(SandboxParties.band("rabble", Vector2.ZERO, 1, Dice.new(1)).tactic, StrategyBook.MOB)


func when_the_arena_does_not_weigh_the_odds_then_a_gang_fights_whatever_they_are() -> void:
	var d := _arena()
	d.weigh_odds = false
	var b := SandboxParties.band("knifemen", Vector2.ZERO, 1, Dice.new(1))
	d.add(b)
	expect(d.bandits.nerve.meets(b, Vector2(3, 0), 99, false))
