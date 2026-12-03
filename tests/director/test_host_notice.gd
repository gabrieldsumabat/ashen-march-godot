extends TestCase


func _kills(n: int, unit := "marauder", rank := "") -> Array:
	var out := []
	for i in n:
		out.append({"unit": unit, "rank": rank})
	return out


func when_you_kill_the_hosts_men_then_it_knows_you_better() -> void:
	var h := HostNotice.new()
	h.after_raid(_kills(3), 0, false, false, false, false)
	expect_near(h.level, 3.0 * HostNotice.KILL, 0.01)
	h.after_raid(_kills(1, "knight"), 0, false, false, false, false)
	expect_near(h.level, 3.0 * HostNotice.KILL + HostNotice.KILL_ELITE, 0.01, "an elite counts for more")


func when_men_who_saw_you_get_away_then_they_tell_it() -> void:
	var h := HostNotice.new()
	h.after_raid([], 2, false, false, false, false)
	expect_near(h.level, 2.0 * HostNotice.WITNESS, 0.01)


func when_you_break_through_a_way_out_it_held_then_it_is_counted() -> void:
	var h := HostNotice.new()
	h.after_raid([], 0, true, false, false, false)
	expect_eq(h.breaks, 1)
	expect_near(h.level, HostNotice.BREAK, 0.01)


func when_you_fall_then_half_of_its_notice_goes() -> void:
	var h := HostNotice.new()
	h.level = 60.0
	h.after_raid([], 0, false, true, false, false)
	expect_near(h.level, 30.0, 0.01)


func when_days_pass_quietly_then_it_forgets_you_all_the_way() -> void:
	var h := HostNotice.new()
	h.level = 10.0
	for i in 5:
		h.advance_day(true)
	expect_eq(h.level, 0.0)
	h.level = 10.0
	h.advance_day(false)
	expect_eq(h.level, 10.0, "not a quiet day")


func when_its_notice_climbs_then_it_escalates_stage_by_stage() -> void:
	var h := HostNotice.new()
	var seen := []
	for lvl in [0.0, 20.0, 40.0, 60.0, 85.0]:
		h.level = lvl
		seen.append(h.stage())
	expect_eq(seen, ["unknown", "armed", "watched", "hunted", "captains"])
	h.level = 34.0
	expect_eq(h.gates_held(), 0)
	h.level = 40.0
	expect_eq(h.gates_held(), 1)
	h.level = 66.0
	expect_eq(h.gates_held(), 3)


func when_it_hunts_you_then_only_after_you_have_broken_through() -> void:
	var h := HostNotice.new()
	h.level = 70.0
	expect_false(h.hunts())
	h.breaks = 1
	expect(h.hunts())


func when_you_keep_getting_away_then_the_hunting_party_grows() -> void:
	var h := HostNotice.new()
	h.breaks = 1
	var first := h.hunt_units().size()
	h.escapes = 4
	var later := h.hunt_units()
	expect(later.size() > first)
	expect_has(later, "knight")
	expect(later.size() <= HostNotice.HUNT_MOST)


func when_a_captain_is_sent_then_he_has_a_name_and_the_first_is_ser_joss() -> void:
	var h := HostNotice.new()
	expect_eq(h.current_captain(Dice.new(1)).name, HostNotice.FIRST_CAPTAIN)
	h.after_raid([], 0, false, false, true, true)
	expect(h.captain.is_empty(), "killed, he is gone")
	var next := str(h.current_captain(Dice.new(2)).name)
	expect_ne(next, HostNotice.FIRST_CAPTAIN)
	expect(next.begins_with("Ser "))


func when_a_captain_fails_to_take_you_then_he_comes_harder() -> void:
	var h := HostNotice.new()
	h.current_captain(Dice.new(1))
	var before := h.captain_units().size()
	h.after_raid([], 0, false, false, true, false)
	expect(h.captain_units().size() > before)


func when_the_stage_changes_then_the_morning_says_so() -> void:
	var h := HostNotice.new()
	h.level = 12.0
	var lines := h.after_raid(_kills(2), 0, false, false, false, false)
	expect(lines.size() == 1 and lines[0].contains("asking after"), str(lines))
	h.level = 16.0
	lines = h.advance_day(true)
	expect(lines.size() == 1 and lines[0].contains("stopped asking"), str(lines))


func when_the_notice_is_saved_then_it_loads_the_same() -> void:
	var h := HostNotice.new()
	h.level = 47.0
	h.breaks = 2
	h.current_captain(Dice.new(1))
	var back := HostNotice.new()
	back.load_from(JSON.parse_string(JSON.stringify(h.to_dict())))
	expect_near(back.level, 47.0, 0.01)
	expect_eq(back.breaks, 2)
	expect_eq(str(back.captain.name), HostNotice.FIRST_CAPTAIN)


# ------------------------------------------------------------------ across the campaign

func when_the_host_knows_you_better_then_it_is_stronger_on_its_maps() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var quiet := float(w.presence_for_raid("dunmere", 1).host)
	w.notice.level = 80.0
	expect(float(w.presence_for_raid("dunmere", 1).host) > quiet + 0.4)
	expect_eq(float(w.presence_for_raid("dunmere", 30).host), float(w.presence_for_raid("dunmere", 1).host), "the calendar no longer grows it")


func when_a_raid_ends_then_its_dead_and_witnesses_feed_the_notice() -> void:
	var w := CampaignDirector.new()
	w.setup(Dice.new(1))
	var r := RaidResult.new()
	r.map_id = "dunmere"
	r.outcome = RaidOutcome.EXTRACTED
	for i in 2:
		r.chronicle.append({"kind": "death", "faction": FactionDb.HOST, "who": FactionDb.HOST, "unit": "marauder", "rank": "", "name": "", "by": "player"})
	r.chronicle.append({"kind": "death", "faction": FactionDb.HOST, "who": FactionDb.HOST, "unit": "marauder", "rank": "", "name": "", "by": "gang:1"})
	r.chronicle.append({"kind": "witnesses", "faction": FactionDb.HOST, "n": 1})
	w.on_raid(r, 0)
	expect_near(w.notice.level, 2.0 * HostNotice.KILL + HostNotice.WITNESS, 0.01, "only your kills count")
	w.advance_day(2, Dice.new(2))
	expect_near(w.notice.level, 2.0 * HostNotice.KILL + HostNotice.WITNESS, 0.01, "the night after a kill is not quiet")
	w.advance_day(3, Dice.new(3))
	expect(w.notice.level < 2.0 * HostNotice.KILL + HostNotice.WITNESS)


# ------------------------------------------------------------------ in the raid

func _raid(level: float) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {FactionDb.HOST: 1.0}, Dice.new(21))
	var n := HostNotice.new()
	n.level = level
	d.host.notice = n
	return d


func when_the_raid_ends_then_only_living_witnesses_are_counted() -> void:
	var d := _raid(0.0)
	var a := d.make_band(FactionDb.HOST)
	d.add(a)
	d.host.saw_you(a)
	a.kill(0)
	d.closing("", RaidOutcome.EXTRACTED)
	var w := d.chronicle.filter(func(e: Dictionary) -> bool: return e.kind == "witnesses")
	expect_eq(int(w[0].n), a.units.size() - 1)


func when_you_leave_by_a_way_out_it_holds_then_it_is_a_break_through() -> void:
	var d := _raid(40.0)
	d.raid.held_exits["mill_road"] = FactionDb.HOST
	d.closing("mill_road", RaidOutcome.EXTRACTED)
	expect(d.chronicle.any(func(e: Dictionary) -> bool: return e.kind == "broke_through"))


func when_a_notice_save_has_a_junk_value_then_the_rest_still_loads() -> void:
	var h := HostNotice.new()
	h.load_from({"level": [1], "breaks": 3, "used": 5, "captain": 5})
	expect_eq(h.breaks, 3, "breaks after junk level, used and captain")
	expect(h.captain.is_empty(), "a junk captain is none")


func when_a_saved_captain_has_no_name_then_there_is_no_captain() -> void:
	var h := HostNotice.new()
	h.load_from({"captain": {"wins": 4}})
	expect(h.captain.is_empty(), "a captain with no name is dropped: %s" % str(h.captain))
	h.load_from({"captain": {"name": "Ser Hugh", "wins": "many"}})
	expect_eq(h.captain, {"name": "Ser Hugh", "wins": 0}, "a named captain with junk wins")
