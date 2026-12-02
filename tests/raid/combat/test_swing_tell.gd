extends TestCase

const PACES: Array[float] = [0.6, 0.72, 0.8, 0.9, 1.0, 1.1, 1.35]   # a hurt knight to a levy
const WIDE_CUTS: Array[String] = ["long_cut_high", "long_cut_side", "long_cut_back", "pole_cut_side", "pole_cut_high"]


func when_a_two_handed_blow_is_told_then_you_have_half_to_three_quarters_of_a_second_to_answer_it() -> void:
	for heavy: bool in [false, true]:
		for pace in PACES:
			var told := SwingTell.told(heavy, pace)
			expect(told >= 0.5 and told <= 0.75, "%s blow at pace %.2f is told for %.2f s" % ["a heavy" if heavy else "a light", pace, told])


func when_a_blow_is_told_then_it_is_gathered_and_then_hung_and_nothing_else() -> void:
	for heavy: bool in [false, true]:
		for pace in PACES:
			expect_near(SwingTell.gather(heavy, pace) + SwingTell.hang(heavy, pace), SwingTell.told(heavy, pace), 0.0001)


func when_the_weapon_is_at_the_top_then_it_hangs_a_moment_but_gathering_takes_most_of_the_time() -> void:
	for heavy: bool in [false, true]:
		for pace in PACES:
			var hang := SwingTell.hang(heavy, pace)
			expect(hang >= 0.08 and hang <= 0.25, "it hangs %.2f s" % hang)
			expect(SwingTell.gather(heavy, pace) > hang * 2.0, "gathered for %.2f s, hung for %.2f" % [SwingTell.gather(heavy, pace), hang])


func when_a_blow_is_heavy_then_it_is_told_for_longer_than_a_light_one() -> void:
	expect(SwingTell.told(true) > SwingTell.told(false) + 0.1)
	expect(SwingTell.hang(true) > SwingTell.hang(false))


func when_a_man_swings_slower_then_his_blow_is_told_for_longer_but_never_past_the_most() -> void:
	expect(SwingTell.told(false, 0.9) > SwingTell.told(false, 1.0))
	expect_near(SwingTell.told(true, 0.6), SwingTell.TOLD_MOST, 0.0001)
	expect_near(SwingTell.told(false, 2.0), SwingTell.TOLD_LEAST, 0.0001, "nor is a quick man's told for less than the least")


func when_the_blow_falls_then_it_falls_much_faster_than_it_was_gathered() -> void:
	expect(SwingTell.FALL < SwingTell.gather(false) * 0.5)
	expect(SwingTell.FALL >= 0.1, "but not so fast that it is not seen to fall")


func when_a_wind_up_is_paced_then_it_takes_the_time_a_blow_is_gathered_in() -> void:
	var keyed := 0.46
	expect_near(keyed / SwingTell.gather_pace(keyed, true, 0.9), SwingTell.gather(true, 0.9), 0.0001)
	expect_near(0.23 / SwingTell.fall_pace(0.23), SwingTell.FALL, 0.0001)


func when_a_weapon_is_held_in_one_hand_then_its_blows_keep_their_own_pace() -> void:
	expect_false(SwingTell.tells("sword"))
	expect(SwingTell.tells("long"))
	expect(SwingTell.tells("pole"))


func when_every_weapon_swung_in_both_hands_is_given_its_moves_then_they_are_of_a_set_that_is_told() -> void:
	for weapon: String in RaiderRoster.FORGED_SET:
		if RaiderRoster.FORGED_SET[weapon] != "spear":
			expect(SwingTell.tells(str(RaiderRoster.FORGED_SET[weapon])), weapon)


func when_a_spear_is_held_in_both_hands_then_its_thrusts_keep_their_own_pace() -> void:
	expect_eq(RaiderRoster.FORGED_SET.spear, "spear")
	expect_false(SwingTell.tells("spear"))


## A greatsword or a halberd only lifted a little before it came down was not seen coming.
func when_a_two_handed_cut_is_wound_up_then_the_weapon_swings_through_a_wide_arc_before_it_lands() -> void:
	for move in WIDE_CUTS:
		var arc := MoveBook.swung_through(move)
		expect(arc >= 90.0, "%s swings through %.0f degrees" % [move, arc])


func when_a_two_handed_cut_is_wound_up_then_the_weapon_is_carried_back_behind_him() -> void:
	for move in WIDE_CUTS:
		var top: Vector3 = (MoveBook.controls_at(move, MoveBook.top_of(move)).point as Vector3).normalized()
		expect(top.z < -0.6, "%s: at the top of its wind-up the weapon points %s" % [move, str(top)])


func when_a_blow_is_wound_up_then_its_top_comes_before_it_can_land_and_it_lands_inside_its_strike() -> void:
	for move in WIDE_CUTS:
		var m := MoveBook.move_of(move)
		expect(MoveBook.top_of(move) > 0.3 and MoveBook.top_of(move) < float(m.strike[0]), move)
		expect(MoveBook.lands_at(move) > float(m.strike[0]) and MoveBook.lands_at(move) < float(m.strike[1]), move)


func when_a_spear_is_carried_beside_a_shield_then_it_is_fought_with_in_one_hand() -> void:
	expect_eq(RaiderRoster.forged_set("spear", false), "spear")
	expect_eq(RaiderRoster.forged_set("spear", true), "spear_shield")
	expect_eq(RaiderRoster.FORGED.spear_shield.gait, "sword")
	expect_eq(RaiderRoster.forged_set("sword", true), "sword")
	expect_eq(RaiderRoster.forged_set("halberd", false), "pole")
	for move: String in (RaiderRoster.FORGED.spear.light as Array) + (RaiderRoster.FORGED.spear.heavy as Array) + (RaiderRoster.FORGED.spear_shield.light as Array) + (RaiderRoster.FORGED.spear_shield.heavy as Array):
		expect(bool(MoveBook.move_of(move.trim_prefix("fm/")).get("thrust", false)), "%s is a thrust" % move)
