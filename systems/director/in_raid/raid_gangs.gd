class_name RaidGangs
extends RaidPart
## The bandit gangs in a raid (Gangs, GangStyles):
##   - whoever holds the hall (the map's boss post) sits there with his guard from the start: Black
##     Tom while he lives, then the boss of whichever gang holds it
##   - a gang sends scouts first: small parties of its common men, no named leader. When a party of
##     its scouts is wiped out (whoever did it), its lieutenant comes in by a road with his men to
##     see to it; when he falls, the next lieutenant, and when the last has fallen, the boss himself
##     with his best men. Once the boss is down or gone, the gang sends no one else this raid. The
##     gang that holds the hall keeps its boss there, so it stops at its lieutenants
##   - a gang with a grudge against you is savage and sends some of its parties looking for you
##   - parties of gangs with a grudge between them seek each other out
##   - with the Duke's waves, the gangs come in only with them, two parties a wave, a leader sent for
##     first (the user, 2026-12-03)
##   - no party but the lord's own goes into his hall (may_go)

const LEADER_COMES := Vector2(20.0, 60.0)   # seconds after a gang's loss before its next leader comes in
const GRUDGE_HUNTS := 0.5          # a party of a gang that wants you dead comes looking for you
const FEUD_SEEK := 90.0            # metres a party seeks out a gang it has a grudge against
const LORD_CLEAR := 45.0           # metres the Host keeps from the bandit lord in his hall: out of each other's sight
const HALL_ZONE := "reeve_hall"
const HALL_KEEP_OFF := 4.0         # metres past the lord's hall another gang's party keeps
const WAYS_CLEAR := 40.0           # a gang's party comes in by a way no nearer than this to the Host or the lord
const FROM_YOUR_WAY := 60.0        # nor nearer than this to the way you came in by

var gangs: Gangs = null           # the campaign's gangs; without them (tests, the arena) a fresh set
var gang_step := {}               # gang id -> its next leader to come this raid: "lieutenant", "boss", "spent"
var _named := {}                  # bosses and lieutenants on the map this raid
var _leaders_due: Array[Dictionary] = []   # {"gang": id, "rank", "name", "at": raid seconds, "where": Vector2}
var _feuds_told := {}


func begin() -> void:
	if gangs == null:
		gangs = Gangs.fresh(d.dice.fork("gangs"))
	var boss: Dictionary = d.raid.map.get("boss", {})
	if not boss.is_empty():
		_add_hall_band(boss.pos)


func step() -> void:
	if not d.host.musters():
		_run_leaders()


## Parties of a gang with a grudge against a gang that is here go after it, and say so once.
func after_moves() -> void:
	if d.raid.elapsed < FightAftermath.AFTER:
		return
	for b in d.bands:
		if b.is_gone() or b.engaged or b.breaking or b.gang_id < 0 or b.objective_kind() in [LeaveObjective.KIND, FeudObjective.KIND] or b.in_hall:
			continue
		var rival := nearest_rival(b)
		if rival == null:
			continue
		b.set_objective(FeudObjective.KIND)
		var key := "%d:%d" % [b.gang_id, rival.gang_id]
		if not _feuds_told.has(key):
			_feuds_told[key] = true
			d.say("%s have caught wind of %s: there is bad blood between them." % [b.called(), rival.called()], "info", "")


## One of a gang's men has fallen: if it ends a party of scouts, or it is its leader, the next leader
## of the gang is sent for.
func on_death(b: Warband, index: int, _by_player: bool, at: Vector2) -> void:
	if d.sandbox:
		return   # in the arena no leader comes to see to his men
	var g := gang_of(b)
	if g == null:
		return
	var rank := b.rank_of(index)
	if rank == LeaderRank.BOSS:
		gang_step[g.id] = "spent"
		return
	if rank == LeaderRank.LIEUTENANT or (b.leader_rank == "" and b.alive_count() == 0):
		send_for_next(g, at)


func has_gangs() -> bool:
	return gangs != null and not gangs.list.is_empty()


func gang_of(b: Warband) -> Gang:
	return gangs.gang(b.gang_id) if gangs and b.gang_id >= 0 else null


## A party of one of the gangs, the bigger ones more often.
func make_band() -> Warband:
	var list := gangs.list
	return make_gang_band(d.dice.pick_weighted(list, list.map(func(g: Gang) -> float: return 1.0 + g.renown)))


## A party of a gang's scouts: men from its roster (more and better as it grows), its style's way of
## fighting and what it comes for; bold, and some of its parties out looking for you, if it holds a
## grudge against you.
func make_gang_band(g: Gang) -> Warband:
	var s := GangStyles.style(g.style)
	var b := Warband.of(FactionDb.BANDITS, g.scout_units(d.dice).filter(func(u: String) -> bool: return d.can_build(u)))
	if b.units.is_empty():
		return null
	_join(b, g)
	b.aggression = int(s.aggression)
	b.strategy = str(s.strategy)
	if g.has_grudge("player") and d.dice.chance(GRUDGE_HUNTS):
		b.strategy = StrategyBook.MANHUNT
		b.hunt_point = d.players[0] if not d.players.is_empty() else d.hub()
	b.adopt(b.strategy)
	b.want = str(d.dice.pick(s.wants))
	if g.has_grudge("player"):
		b.aggression = Aggression.SAVAGE
	return b


## A party of a gang meets a foe of this strength at `at` (BanditNerve): it fights (true), or goes
## round it and keeps at its errand, or makes for a way out round it with what it carries (false).
## A party of no gang (the Host, the arena's) always fights. foe_busy: the foe is fighting someone else.
func meets(b: Warband, at: Vector2, theirs: int, foe_busy: bool) -> bool:
	if b.style == "" or b.in_hall or not d.weigh_odds:
		return true
	var choice := BanditNerve.decide(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), theirs, b.fill(), foe_busy, b.engaged)
	if choice == BanditNerve.FIGHT:
		return true
	if b.is_going_round():
		return false
	if choice == BanditNerve.FLEE and b.objective_kind() != LeaveObjective.KIND:
		b.set_objective(LeaveObjective.KIND)
		if d.near_player(b.pos, LeaveObjective.SEEN_LEAVING):
			d.say("%s think better of it and make off with what they carry." % b.called(), "info", b.faction)
	var way := d.nearest_way_out(b.pos) if choice == BanditNerve.FLEE else (b.dest if b.has_dest else d.hub())
	b.go_round(at, way, Warband.HURRY if choice == BanditNerve.FLEE else Warband.WALK)
	return false


## Whether a place is out of sight of the bandit lord in his hall (or there is no lord there).
func clear_of_lord(at: Vector2) -> bool:
	for b in d.bands:
		if b.in_hall and not b.is_gone() and b.post.distance_to(at) < LORD_CLEAR:
			return false
	return true


## A party of one of the gangs comes in by each way into the map, each come for what its gang wants
## (the user, 2026-12-02): never by the way you came in, nor in sight of you or of the Host. arriving:
## the raid is under way (with the Duke's waves, RaidHost), so the scene is to give them bodies, and a
## leader his gang has sent for comes first, in place of its scouts.
## most: the most parties sent, by ways picked at random; -1 for one by every way.
func send_in_by_the_ways(start_id: String, kept_from: Array[Vector2], arriving := false, most := -1) -> void:
	if not has_gangs():
		return
	var seen := {}
	var turn := 0
	var yours := Vector2.INF
	for e: Dictionary in d.raid.map.get("starts", []):
		if e.id == start_id:
			yours = e.pos
	var ways := []
	for list_name in ["starts", "exits"]:
		for e: Dictionary in d.raid.map.get(list_name, []):
			if seen.has(e.id) or e.id == start_id:
				continue
			seen[e.id] = true
			if d.near_player(e.pos, RaidArrivals.CLEAR) or (yours != Vector2.INF and yours.distance_to(e.pos) < FROM_YOUR_WAY):
				continue
			if kept_from.any(func(p: Vector2) -> bool: return p.distance_to(e.pos) < WAYS_CLEAR):
				continue
			ways.append(e)
	if most >= 0:
		ways = d.dice.shuffled(ways).slice(0, most)
	if arriving:
		while not ways.is_empty() and not _leaders_due.is_empty():   # a leader sent for comes first
			if _send_leader(_leaders_due.pop_front(), ways.front()):
				ways.pop_front()
	for e: Dictionary in ways:
		var g: Gang = gangs.list[turn % gangs.list.size()]
		turn += 1
		var b := make_gang_band(g)
		if b == null:
			continue
		b.pos = e.pos
		d.add(b)
		if arriving:
			d.new_bands.append(b)


## A gang that wants your blood: how its parties are announced when they come in.
func hunts_you(b: Warband) -> bool:
	var g := gang_of(b)
	return g != null and g.has_grudge("player")


## The nearest party of a gang this party's gang holds a grudge against, within FEUD_SEEK.
func nearest_rival(b: Warband) -> Warband:
	var g := gang_of(b)
	if g == null or g.grudges.is_empty():
		return null
	var best: Warband = null
	for o in d.bands:
		if o.is_gone() or o == b or not g.has_grudge(o.who()):
			continue
		if o.pos.distance_to(b.pos) <= FEUD_SEEK and (best == null or o.pos.distance_to(b.pos) < best.pos.distance_to(b.pos)):
			best = o
	return best


## Two parties whose gangs have a grudge between them, either way.
func feuding(a: Warband, b: Warband) -> bool:
	if gangs == null:
		return false
	var ga := gang_of(a)
	var gb := gang_of(b)
	return (ga != null and ga.has_grudge(b.who())) or (gb != null and gb.has_grudge(a.who()))


func send_for_next(g: Gang, at: Vector2) -> void:
	if str(gang_step.get(g.id, "")) == "spent" or _leaders_due.any(func(due: Dictionary) -> bool: return int(due.gang) == g.id):
		return
	for l in g.lieutenants:
		if not _named.has(l):
			_named[l] = true
			gang_step[g.id] = LeaderRank.LIEUTENANT
			_leaders_due.append({"gang": g.id, "rank": LeaderRank.LIEUTENANT, "name": l, "at": d.raid.elapsed + d.dice.range_f(LEADER_COMES.x, LEADER_COMES.y), "where": at})
			return
	if g.holds_hall or _named.has(g.boss) or not d.can_build(Gang.BOSS_UNIT):
		gang_step[g.id] = "spent"
		return
	_named[g.boss] = true
	gang_step[g.id] = LeaderRank.BOSS
	_leaders_due.append({"gang": g.id, "rank": LeaderRank.BOSS, "name": g.boss, "at": d.raid.elapsed + d.dice.range_f(LEADER_COMES.x, LEADER_COMES.y), "where": at})


## Each leader whose time has come comes in by a quiet way (without the Duke's waves; with them he
## comes with the next wave, send_in_by_the_ways).
func _run_leaders() -> void:
	for due: Dictionary in _leaders_due.duplicate():
		if d.raid.elapsed < float(due.at):
			continue
		_leaders_due.erase(due)
		var way := d.quiet_way_in()
		if not way.is_empty():
			_send_leader(due, way)


## A gang's lieutenant or boss comes in with his party by a way, to see what became of its men. False
## if his gang or his body is not to be had.
func _send_leader(due: Dictionary, way: Dictionary) -> bool:
	var g := gangs.gang(int(due.gang)) if gangs else null
	if g == null:
		return false
	var b := _leader_band(g, str(due.rank), str(due.name))
	if b == null:
		return false
	b.hunt_point = due.where   # they come to see what became of their men
	b.pos = way.pos
	d.add(b)
	d.new_bands.append(b)
	var from := Wording.mid(str(way.name))
	if due.rank == LeaderRank.BOSS:
		d.say("%s has lost his lieutenants. He comes in himself from %s, with his best men." % [g.boss, from], "threat", FactionDb.BANDITS)
	else:
		d.say("%s have lost men. %s comes in from %s with his own." % [Wording.sentence(g.called()), due.name, from], "threat", FactionDb.BANDITS)
	return true


## A gang's lieutenant or boss with his party, come to see to its losses: he leads as many men as it
## sends, more as it grows (Gang.party_units).
func _leader_band(g: Gang, rank: String, name: String) -> Warband:
	var leader := Gang.BOSS_UNIT if rank == LeaderRank.BOSS else Gang.LIEUTENANT_UNIT
	if not d.can_build(leader):
		return null
	var units: Array = [leader] + Array(g.party_units(d.dice)).filter(func(u: String) -> bool: return d.can_build(u))
	var b := Warband.of(FactionDb.BANDITS, units)
	_join(b, g)
	b.title = name
	b.leader_rank = rank
	if rank == LeaderRank.BOSS:
		b.boss_id = g.who()
	b.aggression = maxi(Aggression.BOLD, int(GangStyles.style(g.style).aggression))
	b.adopt(StrategyBook.MANHUNT, StrategyBook.tactic_of(str(GangStyles.style(g.style).strategy)))
	b.want = str(d.dice.pick(GangStyles.style(g.style).wants))
	if g.has_grudge("player"):
		b.aggression = Aggression.SAVAGE
	return b


## Whoever holds the hall sits there with his guard: Black Tom while he lives, then the boss of
## whichever gang holds it.
func _add_hall_band(at: Vector2) -> void:
	var g := gangs.hall_holder()
	if g == null:
		return
	var b: Warband = null
	if g.boss == Gangs.BLACK_TOM:
		b = _boss_band("black_tom")
	elif d.can_build(Gang.BOSS_UNIT):
		b = Warband.of(FactionDb.BANDITS, [Gang.BOSS_UNIT] + g.party_units(d.dice).filter(func(u: String) -> bool: return d.can_build(u)))
		b.boss_id = g.who()
	if b == null:
		return
	_join(b, g)
	b.title = g.boss
	b.leader_rank = LeaderRank.BOSS
	b.in_hall = true
	_named[g.boss] = true
	b.aggression = Aggression.SAVAGE
	b.adopt(StrategyBook.HOLD_POST)
	b.post = at
	b.pos = at
	b.want = "silver"
	d.add(b)


## A boss from FactionDb.BOSSES with his guard, or null if his body can't be built.
func _boss_band(boss_id: String) -> Warband:
	var def: Dictionary = FactionDb.BOSSES.get(boss_id, {})
	if def.is_empty() or not d.can_build(def.unit):
		return null
	var b := Warband.of(def.faction, [def.unit] + (def.guard as Array).filter(func(u: String) -> bool: return d.can_build(u)))
	b.boss_id = boss_id
	return b


func _join(b: Warband, g: Gang) -> void:
	b.gang_id = g.id
	b.band_no = g.id
	b.gang_name = g.called()
	b.style = g.style
	b.morale = float(GangStyles.style(g.style).morale)


## The hall the bandit lord holds (the zone "reeve_hall"): {"pos", "radius"}, or {} if the map has none.
func hall_ground() -> Dictionary:
	var hall := MapDb.zone_in(d.raid.map, HALL_ZONE)
	return {} if hall.is_empty() else {"pos": hall.pos, "radius": float(hall.radius)}


## Whether a party may go to a place: a gang's party that is not the lord's own keeps out of his hall,
## and HALL_KEEP_OFF past it (the user, 2026-12-03).
func may_go(b: Warband, at: Vector2) -> bool:
	if b.faction != FactionDb.BANDITS or b.in_hall:
		return true
	var hall := hall_ground()
	return hall.is_empty() or at.distance_to(hall.pos) > float(hall.radius) + HALL_KEEP_OFF


## A gang's party sent somewhere in the lord's hall (after you, after a rival, to a noise) stops at
## its edge instead (may_go).
func keep_out_of_the_hall(b: Warband) -> void:
	if not b.has_dest or may_go(b, b.dest):
		return
	var hall := hall_ground()
	var middle: Vector2 = hall.pos
	var off := b.dest - middle
	if off.length() < 0.1:
		off = b.pos - middle
	b.dest = d.clamp_to_map(middle + off.normalized() * (float(hall.radius) + HALL_KEEP_OFF + 1.0))


## Whether a place is inside the lord's hall: his men set on nobody outside it (the user, 2026-12-03).
func in_the_hall(at: Vector2) -> bool:
	var hall := hall_ground()
	return not hall.is_empty() and at.distance_to(hall.pos) <= float(hall.radius)


## Whether two parties may come to blows as far as the lord's hall goes: his men in it fall only on a
## party inside it; nobody outside draws them out.
func hall_allows(a: Warband, b: Warband) -> bool:
	return not ((a.in_hall and not in_the_hall(b.pos)) or (b.in_hall and not in_the_hall(a.pos)))
