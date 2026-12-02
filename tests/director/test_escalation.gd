extends TestCase

const NOBODY: Array[Vector2] = [Vector2(69, 69)]


func _raid() -> RaidDirector:
	var raid := RaidSetup.create({"map_id": "dunmere", "seed": 21, "start_id": "south_ford"})
	var d := RaidDirector.new(raid, {FactionDb.BANDITS: 1.0, FactionDb.HOST: 0.0, FactionDb.THE_ORDER: 0.0}, Dice.new(21))
	d.populate()
	return d


func _run(d: RaidDirector, seconds: int) -> void:
	for i in seconds:
		d.tick(1.0, NOBODY)
		d.raid.advance(1.0)


func _roaming(d: RaidDirector, gang_id: int) -> Array:
	return d.bands.filter(func(b: Warband) -> bool: return b.gang_id == gang_id and not b.in_hall and not b.is_gone())


func _wipe(d: RaidDirector, b: Warband) -> void:
	for i in b.units.size():
		d.report_death(b.id, i, false, b.pos)


func when_a_raid_begins_then_no_gang_leader_roams_the_map() -> void:
	var d := _raid()
	for b: Warband in d.bands:
		if b.faction == FactionDb.BANDITS and not b.in_hall:
			expect_eq(b.leader_rank, "", "%s led by %s" % [b.gang_name, b.title])


func when_a_gangs_scouts_are_wiped_out_then_its_lieutenant_comes_in_after_a_while() -> void:
	var d := _raid()
	var scouts: Warband = d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS and not b.in_hall)[0]
	var g := d.bandits.gangs.gang(scouts.gang_id)
	_wipe(d, scouts)
	_run(d, 2)
	expect(_roaming(d, g.id).filter(func(b: Warband) -> bool: return b.leader_rank == LeaderRank.LIEUTENANT).is_empty(), "word takes time to reach him")
	_run(d, int(RaidGangs.LEADER_COMES.y) + 2)
	var lt := _roaming(d, g.id).filter(func(b: Warband) -> bool: return b.leader_rank == LeaderRank.LIEUTENANT)
	expect_eq(lt.size(), 1)
	expect_has(g.lieutenants, (lt[0] as Warband).title)
	expect_eq((lt[0] as Warband).objective_kind(), HuntObjective.KIND, "he comes to see what became of them")


func when_its_lieutenants_fall_then_the_boss_himself_comes() -> void:
	var d := _raid()
	var scouts: Warband = d.bands.filter(func(b: Warband) -> bool: return b.faction == FactionDb.BANDITS and not b.in_hall and not d.bandits.gangs.gang(b.gang_id).holds_hall)[0]
	var g := d.bandits.gangs.gang(scouts.gang_id)
	d.bands = d.bands.filter(func(b: Warband) -> bool: return b == scouts)   # nobody else about to fall on them
	d.arrivals.next_in = INF   # nor anyone coming in by the roads
	_wipe(d, scouts)
	for i in g.lieutenants.size():
		_run(d, int(RaidGangs.LEADER_COMES.y) + 2)
		var lt: Warband = _roaming(d, g.id).filter(func(b: Warband) -> bool: return b.leader_rank == LeaderRank.LIEUTENANT and b.alive[0])[0]
		d.report_death(lt.id, 0, true, lt.pos)
	_run(d, int(RaidGangs.LEADER_COMES.y) + 2)
	var boss := _roaming(d, g.id).filter(func(b: Warband) -> bool: return b.leader_rank == LeaderRank.BOSS)
	expect_eq(boss.size(), 1)
	expect_eq((boss[0] as Warband).title, g.boss)
	d.report_death((boss[0] as Warband).id, 0, true, Vector2.ZERO)
	expect_eq(str(d.bandits.gang_step[g.id]), "spent", "he is the last it sends")


func when_the_gang_holding_the_hall_loses_its_lieutenants_then_its_boss_stays_in_the_hall() -> void:
	var d := _raid()
	var hall: Gang = d.bandits.gangs.hall_holder()
	if hall == null:
		return
	for l in hall.lieutenants:
		d.bandits.send_for_next(hall, Vector2.ZERO)
		_run(d, int(RaidGangs.LEADER_COMES.y) + 2)
		for b: Warband in _roaming(d, hall.id).filter(func(x: Warband) -> bool: return x.leader_rank == LeaderRank.LIEUTENANT):
			d.report_death(b.id, 0, true, b.pos)
	d.bandits.send_for_next(hall, Vector2.ZERO)
	expect_eq(str(d.bandits.gang_step[hall.id]), "spent")
	expect(_roaming(d, hall.id).filter(func(b: Warband) -> bool: return b.leader_rank == LeaderRank.BOSS).is_empty())
