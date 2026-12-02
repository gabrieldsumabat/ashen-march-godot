extends TestCase


func when_two_dice_share_a_seed_then_they_roll_the_same() -> void:
	var a := Dice.new(7)
	var b := Dice.new(7)
	for i in 10:
		expect_eq(a.range_i(0, 1000), b.range_i(0, 1000), "roll %d of two dice with one seed" % i)


func when_forked_with_different_salts_then_the_streams_differ() -> void:
	var d := Dice.new(7)
	expect_ne(d.fork("loot").range_i(0, 1 << 30), d.fork("director").range_i(0, 1 << 30))


func when_a_weight_is_zero_then_that_option_is_never_picked() -> void:
	var d := Dice.new(1)
	for i in 200:
		expect_ne(d.pick_weighted(["a", "b"], [1.0, 0.0]), "b", "roll %d picked the option of weight zero" % i)


func when_every_weight_is_zero_then_nothing_is_picked() -> void:
	expect_eq(Dice.new(1).pick_weighted(["a"], [0.0]), null, "a pick when every weight is zero")


func when_shuffled_then_the_same_items_remain() -> void:
	var out := Dice.new(3).shuffled([1, 2, 3, 4, 5])
	out.sort()
	expect_eq(out, [1, 2, 3, 4, 5], "the items after a shuffle, sorted")
