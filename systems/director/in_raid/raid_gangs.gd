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

const LEADER_COMES := Vector2(20.0, 60.0)   # seconds after a gang's loss before its next leader comes in
const GRUDGE_HUNTS := 0.5          # a party of a gang that wants you dead comes looking for you
const FEUD_SEEK := 90.0            # metres a party seeks out a gang it has a grudge against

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
	_run_leaders()


## Parties of a gang with a grudge against a gang that is here go after it, and say so once.
func after_moves() -> void:
	if d.raid.elapsed < OffMapFights.AFTER:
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
	var strategies: Array = s.strategies
	b.strategy = str(d.dice.pick_weighted(strategies.map(func(x: Array) -> String: return x[0]), strategies.map(func(x: Array) -> float: return float(x[1]))))
	if g.has_grudge("player") and d.dice.chance(GRUDGE_HUNTS):
		b.strategy = "manhunt"
		b.hunt_point = d.players[0] if not d.players.is_empty() else d.hub()
	b.follow(b.strategy, StrategyBook.tactic_of(b.strategy), StrategyBook.objective_of(b.strategy))
	b.want = str(d.dice.pick(s.wants))
	if g.has_grudge("player"):
		b.aggression = Aggression.SAVAGE
	return b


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


func _run_leaders() -> void:
	for due: Dictionary in _leaders_due.duplicate():
		if d.raid.elapsed < float(due.at):
			continue
		_leaders_due.erase(due)
		var g := gangs.gang(int(due.gang)) if gangs else null
		if g == null:
			continue
		var b := _leader_band(g, str(due.rank), str(due.name))
		if b == null:
			continue
		b.hunt_point = due.where   # they come to see what became of their men
		var way := d.quiet_way_in()
		if way.is_empty():
			continue
		b.pos = way.pos
		d.add(b)
		d.new_bands.append(b)
		var from := Wording.mid(str(way.name))
		if due.rank == LeaderRank.BOSS:
			d.say("%s has lost his lieutenants. He comes in himself from %s, with his best men." % [g.boss, from], "threat", FactionDb.BANDITS)
		else:
			d.say("%s have lost men. %s comes in from %s with his own." % [Wording.sentence(g.called()), due.name, from], "threat", FactionDb.BANDITS)


## A gang's lieutenant or boss with his party, come to see to its losses: more men than its scouts,
## and better (Gang.party_units); the boss leads his best.
func _leader_band(g: Gang, rank: String, name: String) -> Warband:
	var units: Array = g.party_units(d.dice).filter(func(u: String) -> bool: return d.can_build(u))
	if rank == LeaderRank.BOSS:
		units.push_front(Gang.BOSS_UNIT)
		units.append(str(GangStyles.style(g.style).elite))
	if units.is_empty():
		return null
	var b := Warband.of(FactionDb.BANDITS, units)
	_join(b, g)
	b.title = name
	b.leader_rank = rank
	if rank == LeaderRank.BOSS:
		b.boss_id = g.who()
	b.aggression = maxi(Aggression.BOLD, int(GangStyles.style(g.style).aggression))
	b.follow("manhunt", "line", "hunt")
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
	b.follow("hold_post", "line", "guard")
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
