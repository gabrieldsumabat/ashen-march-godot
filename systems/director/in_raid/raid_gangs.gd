class_name RaidGangs
extends RaidPart
## The bandit gangs in a raid (Gangs, GangStyles):
##   - whoever holds the hall (the map's boss post) sits there with his guard from the start: Black
##     Tom while he lives, then the boss of whichever gang holds it
##   - each party is bought from its gang's bank (GangBank, the user, 2026-12-03), the gangs taking
##     turns: the best it can afford while it keeps back its last two parties. Down to two, its
##     lieutenant comes out with the cheapest; down to one, its boss (the hall's keeps to his hall).
##     A party that gets out brings its living men's cost and twice its haul back; one wiped out,
##     half its haul
##   - one party comes in by each free road at first; each party gone, got out or wiped out, is
##     followed by a fresh one in its own time, one at a time, by the road least used (step)
##   - a gang with a grudge against you is savage and sends some of its parties looking for you
##   - parties of gangs with a grudge between them seek each other out
##   - no party but the lord's own goes into his hall (may_go)

const GRUDGE_HUNTS := 0.5          # a party of a gang that wants you dead comes looking for you
const FEUD_SEEK := BanditNerve.NOTICE   # metres within which a party finds a gang it has a grudge against, or keeps after its prey
const LORD_CLEAR := 45.0           # metres the Host keeps from the bandit lord in his hall: out of each other's sight
const HALL_ZONE := "reeve_hall"
const HALL_KEEP_OFF := 4.0         # metres past the lord's hall another gang's party keeps
const HOST_SHY := 20.0             # metres a gang's party keeps its looting from a place the Duke's men hold
const WAYS_CLEAR := 40.0           # a gang's party comes in by a way no nearer than this to the Host or the lord
const FROM_YOUR_WAY := 60.0        # nor nearer than this to the way you came in by
const RETHINK := 15.0              # seconds a party keeps to its mind about another before weighing it again
const WAVE_GRACE := 30.0           # seconds a gang party's coming keeps from the Duke's waves, either way (the user, 2026-12-04)
const REPLACE_AFTER := Vector2(120.0, 150.0)   # seconds after a party is gone that the one taking its place comes in: two minutes at least (45 to 90 until the user, 2026-12-05)
const ARRIVAL_GAP := Vector2(20.0, 30.0)     # seconds between one gang party coming in and the next

var gangs: Gangs = null           # the campaign's gangs; without them (tests, the arena) a fresh set
var _named := {}                  # bosses and lieutenants on the map this raid
var _turn := 0                    # whose turn it is to send a party (make_band)
var _feuds_told := {}
var _minds := {}                  # "party:other" -> whether it means to fall on it, and until when (weigh)
var _owed: Array[float] = []      # when each party owed for one gone comes in (step)
var _gap := 0.0                   # seconds the next party keeps from the last (ARRIVAL_GAP)
var last_arrival := -INF          # when a gang party last came in after the start
var _road_used := {}              # road id -> when a gang party last came in by it
var replace_after := REPLACE_AFTER   # seconds, least and most (a test run sets its own: --gang-respawn)


func begin() -> void:
	if gangs == null:
		gangs = Gangs.fresh(d.dice.fork("gangs"))
	var boss: Dictionary = d.raid.map.get("boss", {})
	if not boss.is_empty():
		_add_hall_band(boss.pos)


## Parties of a gang with a grudge against a gang that is here go after it, and say so once.
func after_moves() -> void:
	for b in d.bands:
		if b.is_gone() or b.engaged or b.breaking or b.gang_id < 0 or b.objective_kind() in [LeaveObjective.KIND, FeudObjective.KIND] or b.in_hall:
			continue
		var rival := nearest_rival(b)
		if rival == null or not _mind(b, rival, b.pos.distance_to(rival.pos)):
			continue   # a rival it is no match for, or not yet: it keeps at its errand
		b.set_objective(FeudObjective.KIND)
		var key := "%d:%d" % [b.gang_id, rival.gang_id]
		if not _feuds_told.has(key):
			_feuds_told[key] = true
			d.say("%s have caught wind of %s: there is bad blood between them." % [b.called(), rival.called()], "info", "")


## One of a gang's men has fallen: if he was the last of his party, his gang gets half its haul. If
## he led it, what he held together goes with him (GangLeaders): a Sergeant's line breaks at once, a
## King of the Ditch's men are no longer sure to stand.
func on_death(b: Warband, index: int, _by_player: bool, _at: Vector2) -> void:
	if index == 0 and b.leader_rank != "" and b.alive_count() > 0:
		_leader_falls(b)
	if d.sandbox or b.alive_count() > 0 or b.in_hall:
		return
	_wiped_out(b)


func _leader_falls(b: Warband) -> void:
	var way := b.leader_way()
	if way.get("rally", false):
		var s := GangStyles.style(b.style)
		b.morale = float(s.morale)
		b.aggression = int(s.aggression)
	if way.get("line_breaks", false) and not b.breaking:
		b.breaking = true
		b.engaged = false
		d.say("%s has fallen, and %s break at once." % [b.title, b.called()], "good", b.faction)


## A gang leader who breaks off when hurt (GangLeaders "flees_hurt", the Carrion Lord) is down to that
## share of his health: his party runs with him. The scene tells it (WarbandBridge).
func leader_hurt(b: Warband, health_share: float) -> void:
	var at := float(b.leader_way().get("flees_hurt", 0.0))
	if at <= 0.0 or health_share >= at or b.breaking or b.is_gone():
		return
	b.breaking = true
	b.engaged = false
	d.say("%s is hurt and slips away, and %s go with him." % [b.title, b.called()], "info", b.faction)


func has_gangs() -> bool:
	return gangs != null and not gangs.list.is_empty()


func gang_of(b: Warband) -> Gang:
	return gangs.gang(b.gang_id) if gangs and b.gang_id >= 0 else null


## The next party of the gangs, the gangs taking turns: the next one in turn that can pay for one
## buys it (buy_party). Null if none can.
func make_band() -> Warband:
	for i in gangs.list.size():
		var g: Gang = gangs.list[_turn % gangs.list.size()]
		_turn += 1
		var b := buy_party(g)
		if b:
			return b
	return null


## A party bought from a gang's bank (GangBank.choose): the best it can afford while it keeps back
## its last two; down to two, its lieutenant comes out with the cheapest (each of them once a raid),
## down to one its boss (unless he holds the hall). Its style's way of fighting and what it comes for;
## savage, and some of its parties out looking for you, if it holds a grudge against you. Null if the
## gang cannot pay for a party.
func buy_party(g: Gang) -> Warband:
	var choice := GangBank.choose(g.style, g.bank, d.dice)
	if choice.is_empty():
		return null
	var men: Array = (choice.units as Array).filter(func(u: String) -> bool: return d.can_build(u))
	if men.is_empty():
		return null
	var lead := ""
	var leader := ""
	if choice.lead == GangBank.BOSS and not g.holds_hall and not _named.has(g.boss) and d.can_build(Gang.BOSS_UNIT):
		lead = LeaderRank.BOSS
		leader = g.boss
	elif choice.lead != GangBank.PARTY:
		for l in g.lieutenants:
			if not _named.has(l) and d.can_build(Gang.LIEUTENANT_UNIT):
				lead = LeaderRank.LIEUTENANT
				leader = l
				break
	var s := GangStyles.style(g.style)
	var units: Array = ([Gang.BOSS_UNIT if lead == LeaderRank.BOSS else Gang.LIEUTENANT_UNIT] if lead != "" else []) + men
	var b := Warband.of(FactionDb.BANDITS, units)
	_join(b, g)
	b.prices.assign(units.map(func(u: String) -> float: return 0.0 if u in [Gang.BOSS_UNIT, Gang.LIEUTENANT_UNIT] else GangBank.man_price(u, g.style)))
	if lead != "":
		_named[leader] = true
		b.title = leader
		b.leader_rank = lead
		if lead == LeaderRank.BOSS:
			b.boss_id = g.who()
	b.aggression = maxi(int(s.aggression), Aggression.BOLD if lead != "" else 0)
	b.strategy = str(s.strategy)
	if g.has_grudge("player") and d.dice.chance(GRUDGE_HUNTS):
		b.strategy = StrategyBook.MANHUNT
		b.hunt_point = d.players[0] if not d.players.is_empty() else d.hub()
	b.adopt(b.strategy)
	b.want = str(d.dice.pick(s.wants))
	if g.has_grudge("player"):
		b.aggression = Aggression.SAVAGE
	if b.leader_way().get("rally", false):   # King of the Ditch: his men are savage and stand while he does
		b.aggression = Aggression.SAVAGE
		b.morale = 0.0
	var cost := 0.0
	for p in b.prices:
		cost += p
	g.bank -= cost
	_tell_bank(g, "%s pay %.0f for %s%s" % [Wording.sentence(g.called()), cost, "1 man" if men.size() == 1 else "%d men" % men.size(), ", with %s at their head" % leader if leader != "" else ""], b)
	return b


## A party of a gang has walked off the map: its living men's cost and twice its haul come back.
func on_left(b: Warband) -> void:
	var g := gang_of(b)
	if g == null or b.in_hall:
		return
	_owe_one(b)
	var back := GangBank.got_out(b)
	g.bank += back
	_tell_bank(g, "%s get out with %.0f worth: %.0f back to %s" % [RaidLog.name_of(b), GangBank.haul(b), back, g.called()], b, b.pos)


## The raid is over: every party of the gangs still out gets away with what it carries, as if it had
## left by a road (the user, 2026-12-04). Settled once, whichever comes first: the raid log's last
## writing or the chronicle.
func closing(_exit_id: String, _outcome: String) -> void:
	settle_the_rest()


func settle_the_rest() -> void:
	for b in d.bands:
		if b.gang_id < 0 or b.in_hall or b.is_gone():
			continue
		b.left = true
		d.record.note(d.raid.elapsed, "left", "%s are still out when the raid ends and get away with %s" % [RaidLog.name_of(b), "%d men" % b.alive_count()], b.id, b.pos)
		d.note_left(b)


## A party's last man has fallen: its gang gets half of what it had looted.
func _wiped_out(b: Warband) -> void:
	_owe_one(b)
	var g := gang_of(b)
	if g == null:
		return
	var back := GangBank.wiped_out(b)
	g.bank += back
	_tell_bank(g, "%s are wiped out with %.0f worth: %.0f back to %s" % [RaidLog.name_of(b), GangBank.haul(b), back, g.called()], b, b.pos)


## Into the raid log: what a gang's bank did, and what it holds now.
func _tell_bank(g: Gang, what: String, b: Warband, at := Vector2.INF) -> void:
	d.record.note(d.raid.elapsed, "bank", "%s (bank %.0f)" % [what, g.bank], b.id if b.id > 0 else -1, at)


## A party of a gang meets you, of this strength, at `at` (BanditNerve.decide): it fights (true), or
## goes round you and keeps at its errand, or makes for a way out round you with what it carries
## (false). A party of no gang (the Host, the arena's) always fights. foe_busy: you are fighting
## someone else.
func meets(b: Warband, at: Vector2, theirs: int, foe_busy: bool) -> bool:
	if b.style == "" or b.in_hall or not d.weigh_odds:
		return true
	var choice := BanditNerve.decide(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), theirs, b.fill(), foe_busy, b.engaged)
	if choice == BanditNerve.FIGHT:
		return true
	_steer_clear(b, at, choice == BanditNerve.FLEE)
	return false


## A party of a gang has come within `dist` metres of another party (BanditNerve.NOTICE): whether it
## means to fall on it (BanditNerve.fight_chance, rolled once and kept for RETHINK). If it does not,
## it goes round, or off with what it carries; if it does and that party is a gang's, it goes after
## it (FeudObjective). A party of no gang (the Host) always means to.
func weigh(b: Warband, other: Warband, dist: float) -> bool:
	if b.style == "" or b.in_hall or not d.weigh_odds:
		return true
	if _mind(b, other, dist):
		return true
	_steer_clear(b, other.pos, LootObjective.done(b) or b.fill() >= BanditNerve.FLEES_WITH)
	return false


## Whether it means to fall on another party `dist` metres off: rolled (fight_chance) and kept for
## RETHINK; meaning to, it goes after a gang's party (_go_after).
func _mind(b: Warband, other: Warband, dist: float) -> bool:
	if b.engaged or b.prey == other.id:
		return true
	var key := "%d:%d" % [b.id, other.id]
	var mind: Dictionary = _minds.get(key, {})
	if mind.is_empty() or d.raid.elapsed >= float(mind.until):
		var kind := kind_of(b, other)
		var chance := BanditNerve.fight_chance(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), BanditNerve.strength(other.alive_units()),
			b.fill(), other.engaged, kind, GangBank.haul(other) / maxf(1.0, GangBank.cost_of(b)), dist)
		mind = {"until": d.raid.elapsed + RETHINK, "fight": d.dice.chance(chance), "kind": kind}
		_minds[key] = mind
		if mind.fight and kind != BanditNerve.HOST:
			_go_after(b, other, kind)
	return bool(mind.fight)


## What another party is to a gang's: a rival gang's, another gang's, or the Duke's (anyone of no gang).
func kind_of(b: Warband, other: Warband) -> String:
	if other.gang_id < 0 or other.style == "":
		return BanditNerve.HOST
	return BanditNerve.RIVAL if feuding(b, other) else BanditNerve.GANG


func _go_after(b: Warband, other: Warband, kind: String) -> void:
	if b.objective_kind() == LeaveObjective.KIND or b.breaking:
		return
	b.prey = other.id
	b.set_objective(FeudObjective.KIND)
	if kind == BanditNerve.GANG:
		d.record.note(d.raid.elapsed, "errand", "%s go after %s for what they carry" % [RaidLog.name_of(b), RaidLog.name_of(other)], b.id, b.pos)


## It goes round a party at `at` and keeps at its errand, or (off) makes for a way out round it.
func _steer_clear(b: Warband, at: Vector2, off: bool) -> void:
	if b.is_going_round():
		return
	if off and b.objective_kind() != LeaveObjective.KIND:
		b.set_objective(LeaveObjective.KIND)
		if d.near_player(b.pos, LeaveObjective.SEEN_LEAVING):
			d.say("%s think better of it and make off with what they carry." % b.called(), "info", b.faction)
	if off or b.objective_kind() == LeaveObjective.KIND:
		b.shunned = at
		off = true
	var way := d.nearest_way_out(b.pos, b) if off else (b.dest if b.has_dest else d.hub())
	b.go_round(at, way, Warband.HURRY if off else Warband.WALK)


## Whether a place is out of sight of the bandit lord in his hall (or there is no lord there).
func clear_of_lord(at: Vector2) -> bool:
	for b in d.bands:
		if b.in_hall and not b.is_gone() and b.post.distance_to(at) < LORD_CLEAR:
			return false
	return true


## A party of one of the gangs comes in by each road into the map with no party near it (RaidArrivals.roads_in,
## road_free), each come for what its gang wants
## (the user, 2026-12-02): never by the way you came in, nor in sight of you or of the Host. Each is
## bought from its gang's bank, the gangs taking their turn (next_gang, buy_party). arriving: the raid
## is under way (with the Duke's waves, RaidHost), so the scene is to give them bodies. most: the most
## parties sent, by ways picked at random; -1 for one by every way.
func send_in_by_the_ways(start_id: String, kept_from: Array[Vector2], arriving := false, most := -1) -> void:
	if not has_gangs():
		return
	var yours := Vector2.INF
	for e: Dictionary in d.raid.map.get("starts", []):
		if e.id == start_id:
			yours = e.pos
	var ways := []
	for e: Dictionary in d.arrivals.roads_in():
		if e.id == start_id or not d.arrivals.road_free(e.pos):
			continue
		if d.near_player(e.pos, RaidArrivals.CLEAR) or (yours != Vector2.INF and yours.distance_to(e.pos) < FROM_YOUR_WAY):
			continue
		if kept_from.any(func(p: Vector2) -> bool: return p.distance_to(e.pos) < WAYS_CLEAR):
			continue
		ways.append(e)
	if most >= 0:
		ways = d.dice.shuffled(ways)
		ways.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(_road_used.get(a.id, -INF)) < float(_road_used.get(b.id, -INF)))
		ways = ways.slice(0, most)
	for e: Dictionary in ways:
		var b := make_band()
		if b == null:
			return   # no gang can pay for another party
		b.pos = e.pos
		d.add(b)
		_road_used[e.id] = d.raid.elapsed
		if arriving:
			d.new_bands.append(b)
		if b.leader_rank != "":
			var g := gang_of(b)
			var from := Wording.mid(str(e.name))
			if b.leader_rank == LeaderRank.BOSS:
				d.say("%s is down to his last men. He comes in himself from %s." % [g.boss, from], "threat", FactionDb.BANDITS)
			else:
				d.say("%s are running short. %s comes in from %s to look after what is left." % [Wording.sentence(g.called()), b.title, from], "threat", FactionDb.BANDITS)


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
## and HALL_KEEP_OFF past it (the user, 2026-12-03); and every gang's keeps out of the church, which
## the Order and the Sultan's men fight over and the gangs leave to them (the user, 2026-12-04).
func may_go(b: Warband, at: Vector2) -> bool:
	if b.faction != FactionDb.BANDITS:
		return true
	for ground in _kept_off(b):
		if at.distance_to(ground.pos) <= float(ground.radius) + HALL_KEEP_OFF:
			return false
	return true


## Whether a place is within HOST_SHY of a party of the Duke's that holds ground there: a gang's
## party loots elsewhere (LootObjective; the user, 2026-12-04: the Duke's men are not worth the risk).
func held_by_the_host(at: Vector2) -> bool:
	for o in d.bands:
		if o.faction == "host" and o.holds != "" and not o.is_gone() and o.pos.distance_to(at) < HOST_SHY:
			return true
	return false


## A gang's party sent somewhere in the lord's hall or the church (after you, after a rival, to a
## noise) stops at its edge instead (may_go).
func keep_out_of_the_hall(b: Warband) -> void:
	if not b.has_dest or may_go(b, b.dest):
		return
	for ground in _kept_off(b):
		var middle: Vector2 = ground.pos
		if b.dest.distance_to(middle) > float(ground.radius) + HALL_KEEP_OFF:
			continue
		var off := b.dest - middle
		if off.length() < 0.1:
			off = b.pos - middle
		b.dest = d.clamp_to_map(middle + off.normalized() * (float(ground.radius) + HALL_KEEP_OFF + 1.0))


## The places a gang's party keeps out of (may_go): the church, and the lord's hall unless it is his.
func _kept_off(b: Warband) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var church := MapDb.zone_in(d.raid.map, "church")
	if not church.is_empty():
		out.append({"pos": church.pos, "radius": float(church.get("radius", 8.0))})
	var hall := hall_ground()
	if not hall.is_empty() and not b.in_hall:
		out.append(hall)
	return out


## Whether a place is inside the lord's hall: his men set on nobody outside it (the user, 2026-12-03).
func in_the_hall(at: Vector2) -> bool:
	var hall := hall_ground()
	return not hall.is_empty() and at.distance_to(hall.pos) <= float(hall.radius)


## Whether two parties may come to blows as far as the lord's hall goes: his men in it fall only on a
## party inside it; nobody outside draws them out.
func hall_allows(a: Warband, b: Warband) -> bool:
	return not ((a.in_hall and not in_the_hall(b.pos)) or (b.in_hall and not in_the_hall(a.pos)))


## Each party of the gangs that is gone from the map, got out or wiped out, sends a fresh one after it
## in its own time (REPLACE_AFTER, the user, 2026-12-04), so a party that loots has the time to finish
## and get away before the next comes. They come in one at a time, ARRIVAL_GAP apart and WAVE_GRACE
## from the Duke's waves either way, each by the road the gangs have gone longest without using.
func step() -> void:
	if _owed.is_empty() or not may_send_now():
		return
	if _owed.min() > d.raid.elapsed:
		return
	var kept_from: Array[Vector2] = []
	for b in d.live_bands():
		kept_from.append(b.pos)
	var before := d.bands.size()
	send_in_by_the_ways("", kept_from, true, 1)
	if d.bands.size() == before:
		return   # no free road, or no gang can pay: it waits
	_owed.erase(_owed.min())
	last_arrival = d.raid.elapsed
	_gap = d.dice.range_f(ARRIVAL_GAP.x, ARRIVAL_GAP.y)
	var b: Warband = d.bands[before]
	d.record.note(d.raid.elapsed, "wave", "%s come in to take the place of a party gone" % RaidLog.name_of(b), b.id, b.pos)


## Whether a gang's party may come in now: there is time left, the last came ARRIVAL_GAP ago, and the
## Duke's last wave and his next are WAVE_GRACE away.
func may_send_now() -> bool:
	if not has_gangs() or d.sandbox or d.raid.time_left() < RaidArrivals.STOP:
		return false
	if d.raid.elapsed - last_arrival < _gap:
		return false
	if d.raid.elapsed - d.host.last_wave < WAVE_GRACE:
		return false
	return not (d.host.wave_at >= 0.0 and d.host.wave_at - d.raid.elapsed < WAVE_GRACE)


## A party of the gangs is gone from the map: another comes after it, in REPLACE_AFTER.
func _owe_one(b: Warband) -> void:
	if b.gang_id >= 0 and not b.in_hall and not d.sandbox:
		_owed.append(d.raid.elapsed + d.dice.range_f(replace_after.x, replace_after.y))


## When the parties owed are due, soonest first.
func owed() -> Array[float]:
	var out := _owed.duplicate()
	out.sort()
	return out
