extends TestCase


func when_an_ordinary_man_is_made_then_his_body_is_the_same_as_yours() -> void:
	var man := BodySize.body_for("man")
	expect_near(man.total_max(), Body.new().total_max(), 0.01)
	expect_near(man.max_hp.head, 35.0, 0.01)


func when_a_lieutenant_is_made_then_his_body_is_half_as_much_again_as_yours() -> void:
	var lt := BodySize.body_for("lieutenant")
	expect_near(lt.total_max(), Body.new().total_max() * 1.5, 0.01)
	expect_near(lt.max_hp.head, 52.5, 0.01)


func when_a_boss_or_a_knight_is_made_then_every_part_is_twice_yours() -> void:
	for rank in ["boss", "knight"]:
		var b := BodySize.body_for(rank)
		for p in Body.PARTS:
			expect_near(b.max_hp[p], float(Body.BASE[p]) * 2.0, 0.01, "%s %s" % [rank, p])
		expect_near(b.hp.head, b.max_hp.head, 0.01, "he starts whole")


func when_a_man_at_arms_is_made_then_his_body_is_half_as_much_again_as_yours() -> void:
	expect_near(BodySize.body_for("man_at_arms").total_max(), Body.new().total_max() * 1.5, 0.01)


func when_a_body_is_made_smaller_by_fever_then_every_part_shrinks() -> void:
	var b := BodySize.body_for("boss", 0.75)
	expect_near(b.max_hp.head, 35.0 * 2.0 * 0.75, 0.01)
	expect_near(b.max_hp.chest, 85.0 * 2.0 * 0.75, 0.01)


func when_a_man_is_sized_then_the_bigger_of_his_place_and_his_kind_counts() -> void:
	expect_eq(BodySize.rank_of("levy"), "man")
	expect_eq(BodySize.rank_of("levy", "lieutenant"), "lieutenant")
	expect_eq(BodySize.rank_of("raider"), "man_at_arms")
	expect_eq(BodySize.rank_of("halberdier"), "man_at_arms")
	expect_eq(BodySize.rank_of("knight"), "knight")
	expect_eq(BodySize.rank_of("knight", "lieutenant"), "knight", "a knight never shrinks to a lieutenant")
	expect_eq(BodySize.rank_of("thrall", "boss"), "boss")
