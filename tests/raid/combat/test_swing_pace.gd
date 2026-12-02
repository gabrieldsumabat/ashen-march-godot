extends TestCase


func when_you_swing_then_your_feet_slow_and_a_heavy_slows_them_most() -> void:
	expect_eq(SwingPace.footwork("", 1.2, false), 1.0)
	expect(SwingPace.footwork("heavy", 1.2, false) < SwingPace.footwork("light", 1.2, false))
	expect(SwingPace.footwork("light", 1.2, false) < SwingPace.footwork("recover", 1.2, false))


func when_you_back_away_while_swinging_then_you_go_at_half_the_pace() -> void:
	expect_near(SwingPace.footwork("light", 1.2, true), SwingPace.footwork("light", 1.2, false) * 0.5, 0.001)


func when_the_weapon_is_heavier_then_a_swing_slows_you_more() -> void:
	expect(SwingPace.footwork("light", 3.0, false) < SwingPace.footwork("light", 1.2, false))


func when_a_heavy_is_under_way_then_you_can_hardly_turn() -> void:
	expect(SwingPace.turn_rate("heavy", "strike", 2.2) < 1.5, "a heavy carries you round with it")
	expect(SwingPace.turn_rate("heavy", "strike", 2.2) < SwingPace.turn_rate("light", "strike", 2.2) * 0.4)


func when_a_light_blow_is_under_way_then_you_turn_a_little_less_freely() -> void:
	var light := SwingPace.turn_rate("light", "strike", 2.2)
	expect(light < INF)
	expect(light > 3.0, "still quick enough to follow a man who steps aside")


func when_you_are_not_swinging_then_you_turn_as_you_like() -> void:
	expect_eq(SwingPace.turn_rate("", "", 2.2), INF)


func when_your_weapon_is_long_then_it_turns_slower_in_a_swing() -> void:
	expect(SwingPace.turn_rate("light", "strike", 2.8) < SwingPace.turn_rate("light", "strike", 2.2))


func when_an_enemy_winds_up_then_the_pace_slows_as_it_reaches_the_top() -> void:
	expect(SwingPace.raise_pace(false, 1.0, 1.0, 1.0) < SwingPace.raise_pace(false, 1.0, 1.0, 0.0), "a light gathers itself at the top")
	expect(SwingPace.raise_pace(true, 1.0, 1.0, 1.0) < SwingPace.raise_pace(true, 1.0, 1.0, 0.0), "and a heavy more so")


func when_an_enemy_is_quicker_then_his_wind_up_plays_faster() -> void:
	expect(SwingPace.raise_pace(false, 1.2, 1.0, 0.0) > SwingPace.raise_pace(false, 1.0, 1.0, 0.0), "a quicker swing")
	expect(SwingPace.raise_pace(false, 1.0, 1.2, 0.0) > SwingPace.raise_pace(false, 1.0, 1.0, 0.0), "a better rank's tell")


func when_an_enemy_strikes_then_the_blow_quickens_into_the_impact_and_bleeds_off_after() -> void:
	expect(SwingPace.strike_pace(1.0) > SwingPace.strike_pace(0.0), "faster into the impact")
	expect(SwingPace.follow_pace(1.0) < SwingPace.follow_pace(0.0), "bleeding off after it")
	expect_eq(SwingPace.follow_pace(5.0), SwingPace.follow_pace(1.0), "it does not run past the end of the follow-through")


func when_an_enemy_has_more_skill_then_he_comes_again_sooner() -> void:
	expect(SwingPace.pause_after(1.0, 0.8, 1.0) < SwingPace.pause_after(1.0, 0.2, 1.0), "skill shortens the pause")
	expect(SwingPace.pause_after(1.0, 0.5, 2.0) > SwingPace.pause_after(1.0, 0.5, 1.0), "patience lengthens it")
