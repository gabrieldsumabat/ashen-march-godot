extends TestCase

const FAR_OFF: Array[Vector2] = [Vector2(140, 95)]


## A director with one bought party of the Rock Woods band, set down in the village with a body the
## director does not move (as the scene's men would be, standing stuck).
func _lost_party() -> Array:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 5, "start_id": "cellar"})
	var d := RaidDirector.new(raid, {FactionDb.BANDITS: 1.0}, Dice.new(5))
	d.populate()
	var g := d.bandits.gangs.at_hold("rock_woods")
	var b := d.bandits.supply.send_out(g)
	b.pos = Vector2(0, 4)
	b.bodily = true
	b.set_objective(LeaveObjective.KIND)
	return [d, b, g]


func _run(d: RaidDirector, seconds: int, players: Array[Vector2]) -> void:
	for i in seconds:
		d.tick(1.0, players)
		d.raid.advance(1.0)


func when_a_party_stands_lost_on_its_way_home_and_nobody_watches_then_it_gets_there_unseen() -> void:
	var s := _lost_party()
	var b: Warband = s[1]
	var g: Gang = s[2]
	var bank := g.bank
	_run(s[0], int(RaidDirector.STUCK_AFTER) * (LeaveObjective.LOST_AFTER + 1) + 5, FAR_OFF)
	expect(b.left, "it is home")
	expect(g.bank > bank, "and its men's price is back in the bank")


func when_a_party_stands_lost_in_your_sight_then_it_stays_where_you_can_see_it() -> void:
	var s := _lost_party()
	var b: Warband = s[1]
	var watching: Array[Vector2] = [b.pos + Vector2(20, 0)]
	_run(s[0], int(RaidDirector.STUCK_AFTER) * (LeaveObjective.LOST_AFTER + 2), watching)
	expect_false(b.left)


func when_a_party_makes_headway_then_it_is_not_counted_lost() -> void:
	var s := _lost_party()
	var b: Warband = s[1]
	b.bodily = false
	_run(s[0], 40, FAR_OFF)
	expect_eq(b.gave_up, 0)
	expect_false(b.left, "it is still walking home")
