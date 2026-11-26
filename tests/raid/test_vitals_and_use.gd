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


func when_food_runs_out_then_health_drains() -> void:
	var v := Vitals.new()
	expect_near(v.health_drain_per_second(), 0.0, 0.0001)
	v.energy = 0.0
	expect(v.health_drain_per_second() > 0.0)
	expect_eq(v.level("energy"), "empty")


func when_bread_is_eaten_then_one_comes_off_the_stack_and_hunger_eases() -> void:
	var v := Vitals.new()
	v.energy = 50.0
	var bread := Item.make("bread", 2)
	var res := ItemUse.use(bread, v)
	expect(res.ok)
	expect_false(res.used_up)
	expect_eq(bread.count, 1)
	expect_near(v.energy, 70.0, 0.001)


func when_the_last_use_of_a_pot_is_spent_then_it_is_used_up() -> void:
	var pot := Item.make("poultice")
	pot.uses = 1
	var res := ItemUse.use(pot, Vitals.new())
	expect(res.used_up)
	expect_near(res.heal, 25.0, 0.001)


func when_raw_grain_is_used_then_it_refuses() -> void:
	expect_false(ItemUse.use(Item.make("grain"), Vitals.new()).ok)


func when_restored_past_full_then_it_caps_at_one_hundred() -> void:
	var v := Vitals.new()
	v.restore(50.0, 50.0)
	expect_near(v.energy, 100.0, 0.001)
