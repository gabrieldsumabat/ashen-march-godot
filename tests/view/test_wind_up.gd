extends TestCase

const QUICK_PRESS := 0.1   # seconds: a press let go at once is over within this


func when_an_attack_is_still_held_then_the_weapon_is_drawn_for_the_heavy_blow_it_may_become() -> void:
	expect_eq(WindUp.drawn_for("left", "over", true), "over")


func when_an_attack_has_been_let_go_then_the_weapon_is_drawn_for_the_light_blow() -> void:
	expect_eq(WindUp.drawn_for("left", "over", false), "left")


func when_a_quick_press_is_let_go_then_the_weapon_has_not_moved_toward_the_heavy_blow() -> void:
	for length: float in [0.22, 0.32, 0.41]:
		expect_near(WindUp.gathered(QUICK_PRESS, length), 0.0, 0.0001, "in a wind-up of %.2f s" % length)


func when_an_attack_is_held_to_the_top_then_the_weapon_is_where_the_heavy_blow_starts() -> void:
	for length: float in [0.15, 0.32, 0.41]:
		expect_near(WindUp.gathered(length, length), 1.0, 0.0001)
		var before := 0.0
		for step in range(1, 21):
			var now := WindUp.gathered(length * step / 20.0, length)
			expect(now >= before, "it never goes back on its way there")
			before = now


func when_an_attack_is_held_out_of_the_last_blow_then_the_weapon_comes_up_while_it_waits() -> void:
	expect_near(WindUp.risen(0.0), 0.0, 0.0001, "it starts from where the last blow left it")
	expect(WindUp.risen(WindUp.UNSURE) > 0.5, "by the time it is drawn for the heavy blow it is most of the way to the ready")
	expect_near(WindUp.risen(WindUp.RISE), 1.0, 0.0001)
	expect_near(WindUp.risen(2.0), 1.0, 0.0001, "and no further")


func when_a_wind_up_is_short_then_a_held_weapon_still_has_half_of_it_to_get_there() -> void:
	expect_near(WindUp.gathered(0.075, 0.15), 0.0, 0.0001)
	expect(WindUp.gathered(0.1125, 0.15) > 0.4, "it is well on its way three quarters through")


func when_a_wind_up_is_let_go_early_then_it_lasts_no_longer_than_it_was_to() -> void:
	var course := WindUp.let_go(0.05, 0.4)
	expect_near(float(course.length), 0.4, 0.0001)
	expect_near(float(course.from), 0.125, 0.0001)


func when_a_wind_up_is_let_go_late_then_the_light_blow_still_has_time_to_be_drawn() -> void:
	var course := WindUp.let_go(0.38, 0.4)
	expect_near(float(course.length) - 0.38, WindUp.LET_GO, 0.0001)
	expect(float(course.from) < 1.0)


func when_a_wind_up_is_set_on_a_new_course_then_it_runs_that_course_from_its_start_to_its_end() -> void:
	var course := WindUp.let_go(0.1, 0.4)
	expect_near(WindUp.through(float(course.from), float(course.from)), 0.0, 0.0001)
	expect_near(WindUp.through(1.0, float(course.from)), 1.0, 0.0001)
	expect_near(WindUp.through(0.5, 0.0), 0.5, 0.0001, "one never let go runs straight through")
