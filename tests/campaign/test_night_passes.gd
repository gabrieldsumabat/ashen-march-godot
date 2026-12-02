extends TestCase


func _camp() -> Campaign:
	return Campaign.new_game(1)


func when_night_falls_with_enough_food_then_everyone_eats_one_portion() -> void:
	var c := _camp()
	c.larder = 20.0
	c.end_day(Dice.new(5))
	expect_eq(c.day, 2)
	# the night itself may cost or bring a little, so only the meal is certain
	expect(c.larder <= 20.0 - c.mouths() + 2.0 and c.larder >= 20.0 - c.mouths() - 3.0)
	expect_eq(c.hungry_days, 0)


func when_the_larder_runs_dry_for_days_then_a_survivor_leaves() -> void:
	var c := _camp()
	var before := c.survivors.size()
	for i in NightPasses.HUNGRY_DAYS_BEFORE_LOSS:
		c.larder = 0.0
		c.end_day(Dice.new(100 + i))
	expect_eq(c.survivors.size(), before - 1)
