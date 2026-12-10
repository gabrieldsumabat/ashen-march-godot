extends TestCase

func _raid() -> RaidState:
	return RaidSetup.create({"map_id": "dunmere", "seed": 9, "start_id": "cellar", "minutes": 10.0})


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
