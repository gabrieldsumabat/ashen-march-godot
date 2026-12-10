extends TestCase


class Sure extends Dice:
	func chance(_p: float) -> bool:
		return true


class Never extends Dice:
	func chance(_p: float) -> bool:
		return false


func when_a_man_is_armed_for_a_raid_then_he_always_has_a_bandage() -> void:
	for seed in 20:
		var meds := FieldKit.roll(Dice.new(seed))
		expect_eq(meds[0].id, "bandage")
		expect(meds[0].count >= FieldKit.BANDAGES.x and meds[0].count <= FieldKit.BANDAGES.y, "seed %d: %d bandages" % [seed, meds[0].count])


func when_the_dice_favour_him_then_he_has_a_goose_salve_too() -> void:
	expect_eq(FieldKit.roll(Sure.new()).back().id, "salve")
	expect_eq(FieldKit.roll(Never.new()).size(), 1, "and otherwise only bandages")


func when_he_bleeds_then_he_reaches_for_a_bandage_first() -> void:
	var b := Body.new()
	b.hurt("chest", 30.0)
	b.light.chest = 1
	var meds: Array[Item] = [Item.make("salve"), Item.make("bandage")]
	expect_eq(FieldKit.pick(meds, b).id, "bandage")


func when_he_is_hurt_but_not_bleeding_then_he_reaches_for_the_salve() -> void:
	var b := Body.new()
	b.hurt("chest", 30.0)
	var meds: Array[Item] = [Item.make("bandage"), Item.make("salve")]
	expect_eq(FieldKit.pick(meds, b).id, "salve")


func when_he_is_whole_then_he_reaches_for_nothing() -> void:
	var meds: Array[Item] = [Item.make("bandage"), Item.make("salve")]
	expect(FieldKit.pick(meds, Body.new()) == null)


func when_he_is_in_a_fight_then_he_does_not_dress_his_wounds() -> void:
	expect_false(FieldKit.may_dress(true), "not while the fight goes on, his man down or not")
	expect(FieldKit.may_dress(false), "called off: he may")


func when_he_binds_a_bleed_then_it_stops_and_the_bandage_is_spent() -> void:
	var b := Body.new()
	b.light.left_arm = 1
	var bandage := Item.make("bandage")
	bandage.count = 2
	ItemUse.use(FieldKit.pick([bandage] as Array[Item], b), null, b)
	expect_eq(b.bleeding(), Vector2i.ZERO)
	expect_eq(bandage.count, 1)


func when_a_mate_has_bandages_to_spare_then_he_hands_one_over_and_keeps_the_rest() -> void:
	var b := Body.new()
	b.light.chest = 1
	var stack := Item.make("bandage")
	stack.count = 2
	var his: Array[Item] = [stack]
	var given := FieldKit.lend(b, his)
	expect_eq(given.id, "bandage")
	expect_eq(given.count, 1)
	expect_eq(stack.count, 1, "one left with him")
	expect_eq(his.size(), 1)


func when_a_mate_hands_over_his_last_salve_then_it_is_his_no_longer() -> void:
	var b := Body.new()
	b.hurt("chest", 40.0)
	var his: Array[Item] = [Item.make("salve")]
	expect_eq(FieldKit.lend(b, his).id, "salve")
	expect(his.is_empty())


func when_a_mate_has_nothing_that_would_help_then_he_hands_over_nothing() -> void:
	var b := Body.new()
	b.hurt("chest", 40.0)
	var his: Array[Item] = [Item.make("bandage")]
	expect(FieldKit.lend(b, his) == null, "a bandage does not mend a hurt that does not bleed")


func when_a_knight_is_badly_hurt_and_the_party_has_nothing_for_it_then_they_leave() -> void:
	var b := BodySize.body_for("knight")
	b.hurt("chest", 140.0)
	b.hurt("belly", 115.0)
	expect(FieldKit.injured(b))
	expect(FieldKit.must_leave(b, [Item.make("bandage")] as Array[Item]))
	expect_false(FieldKit.must_leave(b, [Item.make("salve")] as Array[Item]), "a salve among them: they stay and mend him")


func when_a_knight_is_barely_scratched_then_they_stay() -> void:
	var b := BodySize.body_for("knight")
	b.hurt("chest", 5.0)
	expect_false(FieldKit.must_leave(b, [] as Array[Item]))


func when_the_party_is_still_fighting_then_it_does_not_pull_out_however_hurt_its_knight() -> void:
	var b := BodySize.body_for("knight")
	b.hurt("chest", 140.0)
	b.hurt("belly", 115.0)
	expect_false(FieldKit.must_leave(b, [] as Array[Item], true), "in a fight: they stay in it")
	expect(FieldKit.must_leave(b, [] as Array[Item], false), "out of it: they go")
