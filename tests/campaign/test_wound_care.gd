extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_you_fall_in_a_raid_then_you_wake_whole_and_owe_no_tending() -> void:
	var c := _camp()
	c.take_wounds({"chest": 0.2, "left_leg": 0.0}, true)
	expect_false(c.is_hurt())
	expect_eq(c.tending_cost(), 0)


func when_you_get_out_alive_hurt_then_your_wounds_come_home_to_be_paid_for() -> void:
	var c := _camp()
	c.take_wounds({"chest": 0.5}, false)
	expect(c.is_hurt())
	expect(c.tending_cost() > 0)


func when_a_hurt_night_passes_fed_then_each_wound_mends_a_third() -> void:
	var c := _camp()
	c.take_wounds({"left_arm": 0.3}, false)
	c.larder = 100.0
	c.end_day(Dice.new(1))
	expect_near(float(c.wounds.left_arm), 0.3 + WoundCare.HEAL_PER_NIGHT, 0.001)


func when_a_wound_is_nearly_whole_then_a_night_closes_it() -> void:
	var c := _camp()
	c.take_wounds({"left_arm": 0.8}, false)
	c.larder = 100.0
	var lines := c.end_day(Dice.new(1))
	expect_false(c.is_hurt())
	expect_has(lines, "Your wounds have closed.")


func when_anselm_tends_you_then_it_costs_silver_by_the_health_mended() -> void:
	var c := _camp()
	c.take_wounds({"chest": 0.5}, false)
	expect_eq(c.hurt_points(), roundi(0.5 * 85.0))
	var cost := c.tending_cost()
	var before := c.coin
	expect(c.tend_all())
	expect_eq(c.coin, before - cost)
	expect_false(c.is_hurt())


func when_brother_anselm_is_not_home_then_maud_tends_you_and_he_charges_less_once_he_is() -> void:
	var c := Campaign.new_game(3)
	c.take_wounds({"chest": 0.5, "left_leg": 0.6}, false)
	expect_eq(c.tender(), "maud", "from the first day")
	var maud := c.tending_cost()
	expect(maud > 0 and maud <= ceili(c.hurt_points() * 0.6), "cheaper than before: %d silver for %d health" % [maud, c.hurt_points()])
	c.quests.done["m_ransom_anselm"] = true   # ransomed: he is home
	expect_eq(c.tender(), "anselm")
	expect(c.tending_cost() < maud, "Brother Anselm for less")


func when_you_cannot_afford_the_tending_then_it_is_refused_and_costs_nothing() -> void:
	var c := Campaign.new_game(3)
	c.take_wounds({"chest": 0.5}, false)
	c.coin = c.tending_cost() - 1
	var before := c.coin
	expect_false(c.tend_all(), "short of silver")
	expect_eq(c.coin, before, "nothing taken")
	expect(c.is_hurt(), "still hurt")
