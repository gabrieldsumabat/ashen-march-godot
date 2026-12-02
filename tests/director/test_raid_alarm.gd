extends TestCase


func _director(factions := {FactionDb.HOST: 1.0}) -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 3, "day": 1, "start_id": "south_ford", "minutes": 18.0})
	return RaidDirector.new(raid, factions, Dice.new(2))


func _patrolling(d: RaidDirector, at: Vector2) -> Warband:
	var b := d.make_band(FactionDb.HOST, "levy_pair")
	b.set_objective(PatrolObjective.KIND)
	b.pos = at
	d.add(b)
	return b


func _wait_out_the_delay(d: RaidDirector) -> void:
	for i in int(RaidAlarm.DELAY[1]) + 2:
		d.alarm.step()


func when_a_horn_is_raised_then_nobody_goes_hunting_before_its_delay_has_run() -> void:
	var d := _director()
	var b := _patrolling(d, Vector2(10, 10))
	d.alarm.raise(Vector2.ZERO, FactionDb.HOST)
	d.alarm.step()
	expect_eq(b.objective_kind(), PatrolObjective.KIND, "the horn has not yet been heard")


func when_the_horn_is_heard_then_the_nearest_free_party_hunts_the_place_savagely() -> void:
	var d := _director()
	var near := _patrolling(d, Vector2(10, 0))
	var far := _patrolling(d, Vector2(-40, 0))
	d.alarm.raise(Vector2.ZERO, FactionDb.HOST)
	_wait_out_the_delay(d)
	expect_eq(near.objective_kind(), HuntObjective.KIND)
	expect_eq(near.hunt_point, Vector2.ZERO)
	expect_eq(near.aggression, Aggression.SAVAGE)
	expect_eq(far.objective_kind(), PatrolObjective.KIND, "only the nearest is sent")
	expect(d.events.any(func(e: Dictionary) -> bool: return str(e.text).begins_with("A horn")), "the raid hears of it")


func when_every_party_of_the_faction_holds_a_post_or_fights_then_the_horn_sends_nobody() -> void:
	var d := _director()
	var guard := _patrolling(d, Vector2(10, 0))
	guard.set_objective(GuardObjective.KIND)
	var fighting := _patrolling(d, Vector2(20, 0))
	fighting.engaged = true
	d.alarm.raise(Vector2.ZERO, FactionDb.HOST)
	_wait_out_the_delay(d)
	expect_eq(guard.objective_kind(), GuardObjective.KIND)
	expect_eq(fighting.objective_kind(), PatrolObjective.KIND)
	expect(d.events.is_empty(), "no horn was answered")


func when_a_horn_is_already_on_its_way_then_a_second_one_is_ignored() -> void:
	var d := _director()
	var b := _patrolling(d, Vector2(10, 0))
	d.alarm.raise(Vector2(5, 5), FactionDb.HOST)
	d.alarm.raise(Vector2(-30, -30), FactionDb.HOST)
	_wait_out_the_delay(d)
	expect_eq(b.hunt_point, Vector2(5, 5), "the first horn is the one heard")


func when_another_factions_party_is_nearer_then_it_does_not_answer_the_horn() -> void:
	var d := _director({FactionDb.HOST: 1.0, FactionDb.BANDITS: 1.0})
	var ours := _patrolling(d, Vector2(-40, 0))
	var theirs := d.make_band(FactionDb.BANDITS, "pickers")
	theirs.set_objective(PatrolObjective.KIND)
	theirs.pos = Vector2(1, 0)
	d.add(theirs)
	d.alarm.raise(Vector2.ZERO, FactionDb.HOST)
	_wait_out_the_delay(d)
	expect_eq(ours.objective_kind(), HuntObjective.KIND)
	expect_eq(theirs.objective_kind(), PatrolObjective.KIND)
