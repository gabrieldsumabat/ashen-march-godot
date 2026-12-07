extends TestCase

const NOBODY := {"coin": 0, "keys": [], "heavy": false}


func _raid() -> RaidState:
	return RaidSetup.create({"map_id": "dunmere", "seed": 9, "start_id": "cellar", "minutes": 10.0})


func when_you_go_back_down_the_cellar_then_it_is_always_open() -> void:
	var r := _raid()
	expect_eq(r.exit_state("cellar", NOBODY).state, "open")
	expect_eq(r.exit_state("cellar", {"coin": 0, "keys": [], "heavy": true}).state, "open", "whatever you wear")
	r.advance(r.dusk_at())
	expect_eq(r.exit_state("cellar", NOBODY).state, "open", "whatever the hour")


func when_a_way_out_is_not_on_the_map_then_it_is_closed() -> void:
	expect_eq(_raid().exit_state("ferry", NOBODY).state, "closed")


func when_a_way_out_is_held_then_it_shows_amber_but_stays_open() -> void:
	var r := _raid()
	r.held_exits["cellar"] = FactionDb.HOST
	var st := r.exit_state("cellar", NOBODY)
	expect_eq(st.state, "conditional")
	expect(str(st.reason).contains("held by the Duke's Host"), str(st.reason))


func when_extracting_by_the_cellar_then_nothing_is_owed_and_no_key_is_left() -> void:
	var r := _raid()
	var result := r.result_for(0, RaidOutcome.EXTRACTED, "cellar")
	expect_eq(result.toll, 0)
	expect_eq(result.key_used, "")


func when_a_raid_is_set_up_on_dunmere_then_no_road_is_rolled_open() -> void:
	expect_eq(_raid().road_open, "")
	expect_eq(RaidSetup.roll_open_road("dunmere", "cellar", Dice.new(1)), "")


func when_the_clock_runs_out_then_the_raid_is_over() -> void:
	var r := _raid()
	r.advance(599.0)
	expect_false(r.is_over())
	r.advance(5.0)
	expect(r.is_over())
	expect_near(r.time_left(), 0.0, 0.001)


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
