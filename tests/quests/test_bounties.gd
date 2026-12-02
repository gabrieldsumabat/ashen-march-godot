extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(4)


func _strong(c: Campaign) -> Gang:
	var g := c.world.gangs.list[1]
	g.renown = Bounties.POSTED_AT
	return g


func when_a_gang_grows_strong_then_a_trader_puts_a_price_on_its_boss() -> void:
	var c := _camp()
	var g := _strong(c)
	var lines := Bounties.update(c)
	expect_eq(c.quests.bounties.size(), 1)
	var q: Dictionary = c.quests.bounties[0]
	expect_eq(q.objectives[0].boss, g.who())
	expect_eq(c.quests.state(q, c), QuestState.ACTIVE)
	expect(" ".join(lines).contains("price"), str(lines))
	Bounties.update(c)
	expect_eq(c.quests.bounties.size(), 1, "one bounty a gang")


func when_you_kill_whoever_leads_the_gang_then_the_bounty_is_ready() -> void:
	var c := _camp()
	var g := _strong(c)
	Bounties.update(c)
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = RaidOutcome.EXTRACTED
	r.kills = [{"unit": "raider", "faction": FactionDb.BANDITS, "boss": g.who(), "gang": g.who()}]
	c.quests.apply_raid(r, c)
	expect_eq(c.quests.state(c.quests.bounties[0], c), QuestState.READY)


func when_black_tom_leads_the_gang_with_a_price_on_it_then_killing_him_counts() -> void:
	var c := _camp()
	var tom := c.world.gangs.hall_holder()
	tom.renown = Bounties.POSTED_AT
	Bounties.update(c)
	var q: Dictionary = c.quests.bounties.filter(func(b: Dictionary) -> bool: return b.objectives[0].boss == tom.who())[0]
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.kills = [{"unit": "raider", "faction": FactionDb.BANDITS, "boss": "black_tom", "gang": tom.who()}]
	c.quests.apply_raid(r, c)
	expect_eq(c.quests.state(q, c), QuestState.READY)


func when_the_gang_is_gone_then_its_bounty_is_withdrawn() -> void:
	var c := _camp()
	var g := _strong(c)
	Bounties.update(c)
	c.world.gangs.list.erase(g)
	var lines := Bounties.update(c)
	expect(c.quests.bounties.is_empty())
	expect(" ".join(lines).contains("gone"), str(lines))


func when_the_gang_comes_for_food_then_maud_posts_the_bounty() -> void:
	var c := _camp()
	var g := _strong(c)
	g.style = "rabble"
	expect_eq(Bounties.trader_for(g, c), "maud")
	g.style = "brutes"
	expect_eq(Bounties.trader_for(g, c), "maud", "Osric is not home yet, nor Brand")


func when_bounties_are_saved_then_they_come_back() -> void:
	var c := _camp()
	_strong(c)
	Bounties.update(c)
	var loaded := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(loaded.quests.bounties.size(), 1)
	expect(Bounties.is_valid(loaded.quests.bounties[0]))
