extends TestCase


func when_a_man_joins_a_party_then_he_is_alive_unseen_and_cost_nothing() -> void:
	var b := Warband.of(FactionDb.BANDITS, ["bandit_levy"])
	b.add_man("bandit_thrall")
	expect_eq(b.alive, [true, true] as Array[bool])
	expect_eq(b.saw_you, [false, false] as Array[bool], "nobody has seen you")
	expect_eq(b.prices, [0.0, 0.0] as Array[float], "no gang paid for him")


func when_a_party_takes_a_post_then_it_stands_there_on_its_strategy_and_keeps_to_its_ground() -> void:
	var b := Warband.of(FactionDb.HOST, ["levy", "levy"])
	var hall := Ground.new(Vector2(10, 10), 12.0)
	b.take_post(Vector2(10, 12), hall, StrategyBook.HOLD_POST, StrategyBook.CLOSE)
	expect_eq(b.post, Vector2(10, 12))
	expect_eq(b.pos, b.post, "it stands at its post")
	expect_eq(b.ground, hall)
	expect_eq(b.objective_kind(), GuardObjective.KIND)
	expect_eq(b.tactic, StrategyBook.CLOSE, "in the way it was given")


func when_a_boss_is_called_up_then_he_leads_his_guard_under_his_name() -> void:
	var b := Warband.of_boss("black_tom", func(_u: String) -> bool: return true)
	var def: Dictionary = FactionDb.BOSSES.black_tom
	expect_eq(b.units, ([def.unit] + def.guard) as Array[String])
	expect_eq(b.title, "Black Tom")
	expect_eq(b.leader_rank, LeaderRank.BOSS)
	expect_eq(b.boss_id, "black_tom")


func when_a_boss_or_his_guard_cannot_be_given_bodies_then_those_stay_away() -> void:
	expect(Warband.of_boss("black_tom", func(_u: String) -> bool: return false) == null, "no body for him: no party")
	expect(Warband.of_boss("nobody", func(_u: String) -> bool: return true) == null, "no such boss")
	var def: Dictionary = FactionDb.BOSSES.black_tom
	var b := Warband.of_boss("black_tom", func(u: String) -> bool: return u == def.unit)
	expect_eq(b.units, [def.unit] as Array[String], "only he comes")


func when_a_party_breaks_off_then_it_runs_out_of_the_fight() -> void:
	var b := Warband.of(FactionDb.HOST, ["levy"])
	b.engaged = true
	b.break_off()
	expect(b.breaking)
	expect_false(b.engaged)
