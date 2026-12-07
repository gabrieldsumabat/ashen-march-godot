extends TestCase


func _laden(units: Array, rings: int) -> Warband:
	var b := Warband.of(FactionDb.BANDITS, units)
	for i in rings:
		b.loot.append(Item.make("silver_ring"))
	return b


func when_a_man_of_a_laden_party_falls_then_his_share_of_the_haul_is_on_him() -> void:
	var b := _laden(["bandit_levy", "bandit_levy", "bandit_levy"], 9)
	b.kill(0)
	expect_eq(b.fallen_share(0).size(), 3, "one of three alike carried a third")
	expect_eq(b.loot.size(), 6, "the rest goes on with the living")


func when_the_man_with_the_bigger_sack_falls_then_more_of_the_haul_is_on_him() -> void:
	var b := _laden(["bandit_thrall", "bandit_levy"], 12)
	var his := float(FactionDb.carry_of("bandit_thrall"))
	b.kill(0)
	expect_eq(b.fallen_share(0).size(), int(ceilf(12.0 * his / (his + float(FactionDb.carry_of("bandit_levy"))))))


func when_the_last_man_falls_then_all_that_is_left_is_on_him() -> void:
	var b := _laden(["bandit_levy", "bandit_levy"], 5)
	b.kill(0)
	var first := b.fallen_share(0).size()
	b.kill(1)
	expect_eq(b.fallen_share(1).size(), 5 - first)
	expect(b.loot.is_empty())


func when_a_piece_is_bigger_than_a_mans_share_then_it_stays_with_the_living() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy", "bandit_thrall", "bandit_thrall"])
	b.loot.append(Item.make("bearded_axe"))
	b.kill(0)
	expect(b.fallen_share(0).is_empty(), "three cells, and a fifth of them his")
	expect_eq(b.loot.size(), 1)


func when_a_party_is_wiped_out_then_what_fell_with_its_men_before_the_last_is_counted() -> void:
	var b := _laden(["bandit_levy", "bandit_levy"], 6)
	var whole := GangBank.wiped_out(b)
	b.kill(0)
	b.fallen_share(0)
	b.kill(1)
	expect_near(GangBank.wiped_out(b), whole, 0.01)


func when_a_party_gets_out_then_it_brings_only_what_it_still_carries() -> void:
	var b := _laden(["bandit_levy", "bandit_levy"], 6)
	b.prices.assign([0.0, 0.0])
	b.kill(0)
	b.fallen_share(0)
	expect_near(GangBank.got_out(b), GangBank.OUT_PAYS * 3.0 * Item.make("silver_ring").value(), 0.01)
