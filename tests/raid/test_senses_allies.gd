extends TestCase


func when_a_man_half_sees_a_stranger_then_he_goes_to_look() -> void:
	expect(Senses.goes_to_look(Senses.SUSPECT + 0.1, false))


func when_his_side_lets_you_be_then_he_keeps_to_his_own_business() -> void:
	expect_false(Senses.goes_to_look(Senses.SURE, true))


func when_he_has_barely_noticed_then_he_does_not_go_to_look() -> void:
	expect_false(Senses.goes_to_look(Senses.SUSPECT * 0.5, false))
