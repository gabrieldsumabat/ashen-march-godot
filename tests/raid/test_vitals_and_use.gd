extends TestCase


func when_a_raid_minute_passes_then_hunger_and_thirst_drain() -> void:
	var v := Vitals.new()
	v.tick(60.0)
	expect_near(v.energy, 100.0 - Vitals.ENERGY_PER_MINUTE, 0.001)
	expect_near(v.water, 100.0 - Vitals.WATER_PER_MINUTE, 0.001)


func when_thirst_runs_low_then_breath_recovers_slower() -> void:
	var v := Vitals.new()
	v.water = Vitals.LOW - 1.0
	expect_near(v.breath_recovery_mult(), Vitals.LOW_BREATH_MULT, 0.001)
	expect_eq(v.level("water"), "low")


func when_food_runs_out_then_your_breath_and_its_recovery_are_halved() -> void:
	var v := Vitals.new()
	expect_near(v.breath_cap_mult(), 1.0, 0.0001)
	v.energy = 0.0
	expect_near(v.breath_cap_mult(), 0.5, 0.0001)
	expect_near(v.breath_recovery_mult(), 0.5, 0.0001)
	expect_eq(v.level("energy"), "empty")
	expect_near(v.thirst_per_second(), 0.0, 0.0001, "hunger alone wears no limb")


func when_water_runs_out_then_every_limb_slowly_wears_away() -> void:
	var v := Vitals.new()
	expect_near(v.thirst_per_second(), 0.0, 0.0001)
	v.water = 0.0
	expect(v.thirst_per_second() > 0.0)
	expect(v.thirst_per_second() < 0.5, "slowly")
	expect_near(v.breath_cap_mult(), 1.0, 0.0001, "thirst alone keeps your breath")


func when_the_belly_is_ruined_then_food_and_water_run_out_twice_as_fast() -> void:
	var whole := Vitals.new()
	var lost := Vitals.new()
	whole.tick(60.0)
	lost.tick(60.0, true)
	expect_near(100.0 - lost.energy, (100.0 - whole.energy) * Vitals.BELLY_DRAIN, 0.001)
	expect_near(100.0 - lost.water, (100.0 - whole.water) * Vitals.BELLY_DRAIN, 0.001)


func when_bread_is_eaten_then_one_comes_off_the_stack_and_hunger_eases() -> void:
	var v := Vitals.new()
	v.energy = 50.0
	var bread := Item.make("bread", 2)
	var res := ItemUse.use(bread, v, Body.new())
	expect(res.ok)
	expect_false(res.used_up)
	expect_eq(bread.count, 1)
	expect_near(v.energy, 70.0, 0.001)


func when_the_last_of_a_pot_is_spent_then_it_is_used_up_and_mends_what_was_left() -> void:
	var pot := Item.make("poultice")
	pot.uses = 5
	var body := Body.new()
	body.hurt("left_arm", 20.0)
	var res := ItemUse.use(pot, Vitals.new(), body)
	expect(res.used_up)
	expect_near(body.hp.left_arm, 45.0, 0.001)


func when_raw_grain_is_used_then_it_refuses() -> void:
	expect_false(ItemUse.use(Item.make("grain"), Vitals.new(), Body.new()).ok)


func when_restored_past_full_then_it_caps_at_one_hundred() -> void:
	var v := Vitals.new()
	v.restore(50.0, 50.0)
	expect_near(v.energy, 100.0, 0.001)


func when_a_bandage_is_used_while_not_bleeding_then_it_refuses_and_keeps_the_bandage() -> void:
	var bandage := Item.make("bandage", 2)
	var res := ItemUse.use(bandage, Vitals.new(), Body.new())
	expect_false(res.ok)
	expect_eq(res.text, "You are not bleeding.")
	expect_eq(bandage.count, 2)


func when_a_salve_mends_ten_health_then_ten_comes_out_of_its_pool() -> void:
	var salve := Item.make("salve")
	var body := Body.new()
	body.hurt("chest", 10.0)
	ItemUse.use(salve, Vitals.new(), body)
	expect_eq(salve.uses, 20)


func when_one_is_pressed_while_bleeding_then_the_bandage_you_carry_is_chosen() -> void:
	var g := ItemGrid.new(4, 4)
	g.add(Item.make("bread"))
	g.add(Item.make("bandage"))
	var body := Body.new()
	body.light.chest = 1
	var q := ItemUse.quick(1, [g] as Array[ItemGrid], body)
	expect_eq((q.item as Item).id, "bandage")


func when_one_is_pressed_without_a_bandage_then_it_says_so() -> void:
	var q := ItemUse.quick(1, [ItemGrid.new(2, 2)] as Array[ItemGrid], Body.new())
	expect_eq(q.why, "You carry nothing for that.")


func when_h_is_pressed_with_a_heavy_bleed_then_the_ligature_is_used_before_the_salve() -> void:
	var g := ItemGrid.new(4, 4)
	g.add(Item.make("salve"))
	g.add(Item.make("ligature"))
	var body := Body.new()
	body.heavy.chest = true
	var q := ItemUse.treat_worst([g] as Array[ItemGrid], body)
	expect_eq((q.item as Item).id, "ligature")


func when_eight_is_pressed_then_food_is_eaten_and_seven_drinks() -> void:
	var g := ItemGrid.new(4, 4)
	g.add(Item.make("bread"))
	g.add(Item.make("ale"))
	expect_eq((ItemUse.quick(ItemUse.EAT, [g] as Array[ItemGrid], Body.new()).item as Item).id, "bread")
	expect_eq((ItemUse.quick(ItemUse.DRINK, [g] as Array[ItemGrid], Body.new()).item as Item).id, "ale")


func when_a_whetstone_is_used_then_the_weapon_gets_its_edge_back() -> void:
	var sword := Item.make("arming_sword")
	sword.condition = 0.5
	var stone := Item.make("whetstone")
	ItemUse.use(stone, Vitals.new(), Body.new(), sword)
	expect_near(sword.condition, 0.8, 0.001)


func when_food_or_drink_is_offered_then_it_says_eat_or_drink() -> void:
	expect_eq(ItemUse.verb(Item.make("bread")), "Eat")
	expect_eq(ItemUse.verb(Item.make("waterskin")), "Drink")
	expect_eq(ItemUse.verb(Item.make("bandage")), "Use")
	expect_eq(ItemUse.verb(Item.make("whetstone")), "Sharpen your weapon")
	expect_eq(ItemUse.verb(Item.make("arming_sword")), "")
