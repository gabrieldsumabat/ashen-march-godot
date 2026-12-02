extends TestCase

const NOBODY := {"coin": 0, "keys": [], "heavy": false}


func _raid() -> RaidState:
	return RaidSetup.create({"map_id": "dunmere", "seed": 9, "start_id": "south_ford", "minutes": 10.0})


func when_the_exit_runs_past_the_boss_then_it_is_always_open() -> void:
	expect_eq(_raid().exit_state("old_road", NOBODY).state, "open")


func when_a_road_was_not_rolled_open_then_it_is_closed() -> void:
	var r := _raid()
	for e in r.map.exits:
		if e.rule == "road" and e.id != r.road_open:
			expect_eq(r.exit_state(e.id, NOBODY).state, "closed", e.id)


func when_the_toll_can_be_paid_then_the_exit_is_conditional() -> void:
	var r := _raid()
	expect_eq(r.exit_state("ferry", {"coin": 30, "keys": [], "heavy": false}).state, "conditional")
	expect_eq(r.exit_state("ferry", {"coin": 29, "keys": [], "heavy": false}).state, "closed")


func when_the_key_is_carried_then_the_tunnel_opens() -> void:
	var r := _raid()
	expect_eq(r.exit_state("undercroft_tunnel", NOBODY).state, "closed")
	expect_eq(r.exit_state("undercroft_tunnel", {"coin": 0, "keys": ["undercroft_key"], "heavy": false}).state, "open")


func when_dusk_has_not_fallen_then_the_drovers_gate_is_shut() -> void:
	var r := _raid()
	expect_eq(r.exit_state("drovers_gate", NOBODY).state, "closed")
	r.advance(r.dusk_at())
	expect_ne(r.exit_state("drovers_gate", NOBODY).state, "closed")


func when_wearing_heavy_armour_then_the_mill_race_is_closed() -> void:
	var r := _raid()
	expect_ne(r.exit_state("mill_race", NOBODY).state, "closed")
	expect_eq(r.exit_state("mill_race", {"coin": 0, "keys": [], "heavy": true}).state, "closed")


func when_extracting_by_the_ferry_then_the_toll_is_owed() -> void:
	var r := _raid()
	expect_eq(r.result_for(0, RaidOutcome.EXTRACTED, "ferry").toll, 30)
	expect_eq(r.result_for(0, RaidOutcome.EXTRACTED, "old_road").toll, 0)


func when_the_clock_runs_out_then_the_raid_is_over() -> void:
	var r := _raid()
	r.advance(599.0)
	expect_false(r.is_over())
	r.advance(5.0)
	expect(r.is_over())
	expect_near(r.time_left(), 0.0, 0.001)


func when_you_leave_by_a_key_gate_then_the_key_stays_in_it() -> void:
	var r := _raid()
	expect_eq(r.result_for(0, RaidOutcome.EXTRACTED, "undercroft_tunnel").key_used, "undercroft_key")
	expect_eq(r.result_for(0, RaidOutcome.DIED, "undercroft_tunnel").key_used, "")


func when_the_key_is_already_turned_here_then_its_gate_is_open_without_it() -> void:
	var r := _raid()
	r.open_container("undercroft_chest", 0, {"coin": 0, "keys": ["undercroft_key"], "heavy": false})
	expect_eq(r.exit_state("undercroft_tunnel", NOBODY).state, "open")
	expect_eq(r.result_for(0, RaidOutcome.EXTRACTED, "undercroft_tunnel").key_used, "")


func when_the_raid_runs_on_then_the_sky_goes_from_dusk_to_night() -> void:
	var r := _raid()
	var at := func(share: float) -> Dictionary:
		r.elapsed = r.duration * share
		return r.sky()
	expect_eq(at.call(0.0), {"from": "dusk", "to": "night", "t": 0.0}, "a raid begins at dusk")
	expect_eq(at.call(0.08), {"from": "dusk", "to": "night", "t": 0.0}, "and dusk holds a little while")
	var turning: Dictionary = at.call(0.3835)
	expect(turning.from == "dusk" and turning.to == "night" and absf(float(turning.t) - 0.5) < 0.01, "halfway to night")
	expect(float(at.call(0.6).t) < 1.0 and is_equal_approx(float(at.call(0.67).t), 1.0), "night has fallen with a third of the raid left")
	expect(is_equal_approx(float(at.call(1.0).t), 1.0), "and it stays night")
