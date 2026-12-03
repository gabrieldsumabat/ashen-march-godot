extends TestCase


func when_news_of_the_gangs_comes_before_ysolde_then_maud_tells_it() -> void:
	var c := Campaign.new_game(1)
	c.chronicle.add(c.day, "The Tallymen have taken the Reeve's Hall.", "gangs", c)
	expect_eq(c.chronicle.entries[0].teller, "maud")
	c.day = 3
	c.chronicle.add(c.day, "The Alley Rats are feuding with the Tallymen.", "gangs", c)
	expect_eq(c.chronicle.entries[0].teller, "ysolde", "the newest comes first, told by the pedlar once she is here")


func when_the_church_sides_come_then_the_camp_hears_it_as_church_news() -> void:
	FactionDb.church_war = true
	var c := Campaign.new_game(1)
	for d in 4:
		c.end_day(Dice.new(d))
	expect(c.chronicle.entries.any(func(e: Dictionary) -> bool: return e.about == "church" and e.day == 5), str(c.chronicle.entries))


func when_the_camp_is_saved_then_its_chronicle_comes_back() -> void:
	var c := Campaign.new_game(1)
	c.chronicle.add(c.day, "Wolves on the fen road.", "roads", c)
	var copy := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	expect_eq(copy.chronicle.entries.size(), 1)
	expect_eq(copy.chronicle.entries[0].text, "Wolves on the fen road.")


func when_a_trader_is_brought_home_then_the_chronicle_says_so() -> void:
	var c := Campaign.new_game(1)
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = RaidOutcome.EXTRACTED
	r.exit_id = "old_road"
	r.freed = [{"id": "osric", "name": "Osric the smith"}]
	c.apply_raid_result(r)
	expect(c.chronicle.entries.any(func(e: Dictionary) -> bool: return e.text.begins_with("Osric the smith is home")))


func when_a_chronicle_entry_has_a_junk_day_then_the_entry_still_loads() -> void:
	var ch := Chronicle.new()
	ch.load_from([{"text": "A thing happened.", "teller": TraderDb.ORDER[0], "day": [3]}, 5, "x"])
	expect_eq(ch.entries.size(), 1, "entries kept")
	expect_eq(ch.entries[0].day, 1, "a junk day reads as the first")
