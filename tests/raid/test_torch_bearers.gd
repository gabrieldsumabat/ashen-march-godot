extends TestCase


func when_a_party_has_a_man_with_a_hand_to_spare_then_the_first_such_carries_the_torch() -> void:
	expect_eq(TorchBearers.pick([false, true, true]), 1)


func when_nobody_in_a_party_has_a_hand_to_spare_then_it_goes_without_a_torch() -> void:
	expect_eq(TorchBearers.pick([false, false, false]), -1)
	expect_eq(TorchBearers.pick([]), -1)


func when_a_party_is_big_then_it_still_carries_one_torch() -> void:
	expect_eq(TorchBearers.pick([true, false, true, true, true, true]), 0)


func when_a_raid_begins_then_it_is_bright_enough_to_go_without_a_torch() -> void:
	expect(not TorchBearers.lit(0.0))
	expect(not TorchBearers.lit(TorchBearers.DARK_ENOUGH - 0.01))


func when_night_has_fallen_then_torches_are_lit() -> void:
	expect(TorchBearers.lit(TorchBearers.DARK_ENOUGH))
	expect(TorchBearers.lit(1.0))
