extends TestCase


func when_a_party_has_a_man_with_a_hand_to_spare_then_the_first_such_carries_the_torch() -> void:
	expect_eq(TorchBearers.pick([false, true, true]), [1] as Array[int])


func when_nobody_in_a_party_has_a_hand_to_spare_then_it_goes_without_a_torch() -> void:
	expect_eq(TorchBearers.pick([false, false, false]), [] as Array[int])
	expect_eq(TorchBearers.pick([]), [] as Array[int])


func when_a_party_is_big_then_it_carries_two_torches_at_its_two_ends() -> void:
	expect_eq(TorchBearers.pick([true, false, true, true, true]), [0, 4] as Array[int])


func when_a_big_party_has_one_man_with_a_hand_to_spare_then_it_carries_one_torch() -> void:
	expect_eq(TorchBearers.pick([false, false, true, false, false, false]), [2] as Array[int])
