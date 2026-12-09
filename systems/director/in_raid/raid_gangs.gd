class_name RaidGangs
extends RaidPart
## The bandits in a raid (Gangs, GangStyles; the user, 2026-12-06 and 2026-12-07,
## docs/world-redesign.md):
##   - each band keeps its hold (MapDb "holds"): its leader sits in the hold's main house with his
##     guard and fights whoever comes into it; its lieutenant keeps the gate with a few men, and
##     fights whoever comes into the hold. Everyone else of the band goes out into the world. The
##     leader's death breaks the band: no more parties, no more income (and after the raid a new
##     band rises in its place, Gangs)
##   - the hold pays its band an income at the start of the raid and every INCOME_EVERY after
##   - the band's hoard, in its hold, is part of its bank: what you take from it, the bank loses
##   - each party is bought from its band's bank (GangBank), of a kind picked for it (GangStyles: the
##     kinds of gang are kinds of party now): of the kinds it can pay for, the one the bands have
##     sent fewest of this raid, so the kinds stay in balance (_kind_to_buy); of that kind, the best
##     it can afford while it keeps back its last two. Down to its last party's worth, the leader is
##     forced out of his house himself, with his guard. A party that gets home brings its living
##     men's cost and twice its haul back; one wiped out, half its haul
##   - a party sets out from its hold at first; each party gone, come home or wiped out, is followed
##     by a fresh one from the same hold in its own time, one at a time (step)
##   - whoever keeps the Reeve's Hall (HallBosses: Black Tom, until he is killed) sits there with
##     his guard. He is a boss of the quests and no band's man
##   - a band with a grudge against you is savage and sends some of its parties looking for you
##   - parties of bands with a grudge between them seek each other out
##   - no party but the lord's own goes into his hall, and none into the castle, the church the
##     Order and the Sultan fight over, or another band's hold (may_go)

const GRUDGE_HUNTS := 0.5          # a party of a gang that wants you dead comes looking for you
const FEUD_SEEK := BanditNerve.NOTICE   # metres within which a party finds a gang it has a grudge against, or keeps after its prey
const LORD_CLEAR := 45.0           # metres the Host keeps from the bandit lord in his hall: out of each other's sight
const HALL_ZONE := "reeve_hall"
const HALL_KEEP_OFF := 4.0         # metres past the lord's hall another gang's party keeps
const HOST_SHY := 20.0             # metres a gang's party keeps its looting from a place the Duke's men hold
const RETHINK := 15.0              # seconds a party keeps to its mind about another before weighing it again
const WAVE_GRACE := 30.0           # seconds a gang party's coming keeps from the Duke's waves, either way (the user, 2026-12-04)
const REPLACE_AFTER := Vector2(120.0, 150.0)   # seconds after a party is gone that the one taking its place comes out: two minutes at least (45 to 90 until the user, 2026-12-05)
const ARRIVAL_GAP := Vector2(20.0, 30.0)     # seconds between one gang party coming out and the next
const INCOME_EVERY := 600.0        # seconds of a raid between a hold's payments to its band (the user, 2026-12-06: every 10 minutes)
const HOARD_SHARE := 0.5           # of a band's bank, the share that lies in its hoard as silver when a raid begins
const HOARD_PURSE := 60            # silver to one purse in a hoard
const GATE_WATCH := 45.0           # metres from its hold's gate within which the Duke's men on the move keep a party from setting out
const HOUSE_GROUND := 8.0          # metres round the middle of a hold's main house that its leader keeps to: the house and its doorstep
const HALL_STYLE := "deserters"    # how the hall's boss and his guard fight, if FactionDb.BOSSES does not say

var gangs: Gangs = null           # the campaign's gangs; without them (tests, the arena) a fresh set
var hall_boss: String = HallBosses.CANDIDATES[0]   # who keeps the Reeve's Hall this raid (HallBosses.holder); "" for nobody
var _feuds_told := {}
var _minds := {}                  # "party:other" -> whether it means to fall on it, and until when (weigh)
var _owed: Array[Dictionary] = [] # {"at", "gang"}: when the party owed for one gone comes out, and whose (step)
var _gap := 0.0                   # seconds the next party keeps from the last (ARRIVAL_GAP)
var last_arrival := -INF          # when a gang party last came out after the start
var replace_after := REPLACE_AFTER   # seconds, least and most (a test run sets its own: --gang-respawn)
var _paid := 0                    # how many times the holds have paid their bands this raid
var _hoards := {}                 # gang id -> {"id": its hoard's container, "worth": the silver last counted in it}
var _broken := {}                 # gang id -> true once its leader has fallen this raid
var _at_home := {}                # gang id -> the party its leader keeps the hold's house with
var _at_gate := {}                # gang id -> the party its lieutenant keeps the hold's gate with
var _sent := {}                   # kind of party (GangStyles) -> how many the bands have sent out this raid
var _picked_clean := {}           # "gang:what it came for" -> {container id: true}: what its parties have left nothing of that in, this raid


func begin() -> void:
	if gangs == null:
		gangs = Gangs.fresh(d.dice.fork("gangs"))
	var boss: Dictionary = d.raid.map.get("boss", {})
	if not boss.is_empty():
		_add_hall_band(boss.pos)
	if d.sandbox:
		return
	for g in gangs.list:
		var hold := hold_of(g)
		if hold.is_empty():
			continue
		_keep_the_house(g, hold)
		_keep_the_gate(g, hold)
		_fill_hoard(g, hold)
	_pay_the_bands()


## Parties of a gang with a grudge against a gang that is here go after it, and say so once.
func after_moves() -> void:
	for b in d.bands:
		if b.is_gone() or b.engaged or b.breaking or b.gang_id < 0 or b.objective_kind() in [LeaveObjective.KIND, FeudObjective.KIND] or b.in_hall or not b.ground.is_empty():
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
## King of the Ditch's men are no longer sure to stand. If he was the band's leader, the band is
## broken (_band_breaks).
func on_death(b: Warband, index: int, _by_player: bool, _at: Vector2) -> void:
	if index == 0 and b.leader_rank != "" and b.alive_count() > 0:
		_leader_falls(b)
	var g := gang_of(b)
	if index == 0 and g != null and b.leader_rank == LeaderRank.BOSS and b.title == g.boss:
		_band_breaks(g)
	if d.sandbox or b.alive_count() > 0 or b.in_hall or _at_home.get(b.gang_id) == b or _at_gate.get(b.gang_id) == b:
		return
	_wiped_out(b)


## A band's leader is dead: it sends no more parties and draws no more income this raid, and every
## man of it still out loses heart and runs (the campaign empties its hold: Gangs.apply).
func _band_breaks(g: Gang) -> void:
	if _broken.has(g.id):
		return
	_broken[g.id] = true
	_owed = _owed.filter(func(o: Dictionary) -> bool: return int(o.gang) != g.id)
	for o in d.bands:
		if o.gang_id == g.id and not o.is_gone() and not o.breaking:
			o.ground = {}
			o.breaking = true
			o.engaged = false
	d.say("%s is dead. %s are broken: %s is anyone's now." % [g.boss, Wording.sentence(g.called()), Gangs.hold_name(g.hold)], "good", FactionDb.BANDITS)
	d.record.note(d.raid.elapsed, "bank", "%s is dead: %s are broken" % [g.boss, g.called()])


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


## A band's hold on this map ({"id", "name", "income", "pos", "gate", "house", "radius"}), or {}.
func hold_of(g: Gang) -> Dictionary:
	return MapDb.hold_in(d.raid.map, g.hold) if g != null else {}


## Whether a band still sends parties this raid: it keeps a hold here and its leader lives.
func in_the_field(g: Gang) -> bool:
	return not hold_of(g).is_empty() and not _broken.has(g.id)


## The band's leader and his guard, inside the main house of the hold (the user, 2026-12-07): they
## fight whoever comes into the house, and nobody outside it.
func _keep_the_house(g: Gang, hold: Dictionary) -> void:
	if not d.can_build(Gang.BOSS_UNIT):
		return
	var b := Warband.of(FactionDb.BANDITS, [Gang.BOSS_UNIT] + g.party_units(d.dice).filter(func(u: String) -> bool: return d.can_build(u)))
	_join(b, g, g.style)
	b.boss_id = g.who()
	b.title = g.boss
	b.leader_rank = LeaderRank.BOSS
	var house: Vector2 = hold.get("house", hold.pos)
	_keeps(b, hold, house, {"pos": house, "radius": HOUSE_GROUND}, "hold_place")
	_at_home[g.id] = b


## The band's lieutenant and a few of its men (its cheapest party) at the gate of the hold: they
## fight whoever comes into the hold, and nobody outside it. A band with no lieutenant left has its
## men keep the gate without one.
func _keep_the_gate(g: Gang, hold: Dictionary) -> void:
	var led := not g.lieutenants.is_empty() and d.can_build(Gang.LIEUTENANT_UNIT)
	var men: Array = (GangBank.parties(g.style)[0] as Array).filter(func(u: String) -> bool: return d.can_build(u))
	var units: Array = ([Gang.LIEUTENANT_UNIT] if led else []) + men
	if units.is_empty():
		return
	var b := Warband.of(FactionDb.BANDITS, units)
	_join(b, g, g.style)
	if led:
		b.title = g.lieutenants[0]
		b.leader_rank = LeaderRank.LIEUTENANT
	_keeps(b, hold, hold.gate, hold_ground(g, hold), StrategyBook.HOLD_POST)
	_at_gate[g.id] = b


## A party of a band stays at a post in its hold and keeps to the ground about it.
func _keeps(b: Warband, hold: Dictionary, post: Vector2, ground: Dictionary, strategy: String) -> void:
	b.aggression = Aggression.SAVAGE
	b.adopt(strategy)
	b.post = post
	b.pos = post
	b.ground = ground
	b.home = hold.gate
	b.home_name = str(hold.name)
	b.want = "anything"
	d.add(b)


## The ground of a band's hold: {"pos", "radius"}.
func hold_ground(g: Gang, hold: Dictionary) -> Dictionary:
	return {"pos": MapDb.zone_in(d.raid.map, g.hold).get("pos", hold.pos), "radius": float(hold.radius)}


## The band's hoard, in its hold: HOARD_SHARE of its bank lies in it as silver.
func _fill_hoard(g: Gang, hold: Dictionary) -> void:
	for c: RaidContainer in d.raid.containers.values():
		if c.kind != "hoard" or c.pos.distance_to(hold.pos) > float(hold.radius) + 10.0:
			continue
		var silver := int(g.bank * HOARD_SHARE)
		while silver > 0:
			c.grid.add(Item.found("coin", mini(silver, HOARD_PURSE)))
			silver -= HOARD_PURSE
		_hoards[g.id] = {"id": c.id, "worth": _silver_in(c)}
		return


static func _silver_in(c: RaidContainer) -> float:
	var n := 0.0
	for it in c.grid.items():
		n += it.value()
	return n


## What has gone from a band's hoard since it was last counted comes off its bank.
func _count_the_hoards() -> void:
	for id: int in _hoards:
		var g := gangs.gang(id)
		var c := d.raid.container(str(_hoards[id].id))
		if g == null or c == null:
			continue
		var worth := _silver_in(c)
		var gone := float(_hoards[id].worth) - worth
		_hoards[id].worth = worth
		if gone > 0.0:
			g.bank = maxf(0.0, g.bank - gone)
			d.record.note(d.raid.elapsed, "bank", "%.0f silver is gone from the hoard at %s: %s can send out that much less (bank %.0f)" % [gone, Gangs.hold_name(g.hold), g.called(), g.bank], -1, c.pos)


## Each hold pays its band its income: at the start of the raid, and every INCOME_EVERY after.
func _pay_the_bands() -> void:
	while d.raid.elapsed >= _paid * INCOME_EVERY:
		_paid += 1
		for g in gangs.list:
			var hold := hold_of(g)
			if hold.is_empty() or _broken.has(g.id):
				continue
			g.bank += float(hold.income)
			d.record.note(d.raid.elapsed, "bank", "%s pays %s %.0f (bank %.0f)" % [Wording.sentence(str(hold.name)), g.called(), float(hold.income), g.bank], -1, hold.pos)


## The next party of the bands, for whoever asks for one (the arena, a guest's reinforcements): the
## first band that can pay.
func make_band() -> Warband:
	for g in gangs.list:
		var b := buy_party(g)
		if b:
			return b
	return null


## A party of a band sets out from its hold, bought from its bank (buy_party); with its last party's
## worth left, the leader is forced out of his house himself, with his guard, instead. arriving: the
## raid is under way, so the scene is to give it bodies. Null if the band sends nothing.
func send_out(g: Gang, arriving := false) -> Warband:
	var hold := hold_of(g)
	if hold.is_empty() or _broken.has(g.id):
		return null
	var home: Warband = _at_home.get(g.id)
	if home != null and not home.is_gone() and not home.engaged and not home.ground.is_empty() and GangBank.parties_left(g.bank, g.style) <= 1:
		return _leader_comes_out(g, home)
	var b := buy_party(g)
	if b == null:
		return null
	b.pos = hold.gate
	b.home = hold.gate
	b.home_name = str(hold.name)
	d.add(b)
	if arriving:
		d.new_bands.append(b)
	return b


## The band is down to its last: its leader is forced out of his house, and leaves the hold with his
## guard to loot as a party does. If he dies out there the band is finished (_band_breaks).
func _leader_comes_out(g: Gang, home: Warband) -> Warband:
	var s := GangStyles.style(g.style)
	home.ground = {}
	home.strategy = str(s.strategy)
	home.adopt(home.strategy)
	home.want = str(d.dice.pick(s.wants))
	d.say("%s is down to his last men. He comes out of %s himself." % [g.boss, Gangs.hold_name(g.hold)], "threat", FactionDb.BANDITS)
	d.record.note(d.raid.elapsed, "bank", "%s leaves %s with his guard (bank %.0f)" % [g.boss, Gangs.hold_name(g.hold), g.bank], home.id, home.pos)
	return home


## The kind of party a band buys next (GangStyles): of the kinds its bank can pay for, the one the
## bands have sent fewest of this raid, so the kinds out in the world stay in balance while there
## is silver for them (the user, 2026-12-07); between kinds sent as few, any. "" if it can pay for none.
func _kind_to_buy(bank: float) -> String:
	var kinds: Array = GangStyles.STYLES.keys().filter(func(kind: String) -> bool: return GangBank.parties_left(bank, kind) >= 1)
	if kinds.is_empty():
		return ""
	var fewest := INF
	for kind: String in kinds:
		fewest = minf(fewest, float(_sent.get(kind, 0)))
	return str(d.dice.pick(kinds.filter(func(kind: String) -> bool: return float(_sent.get(kind, 0)) <= fewest)))


## A party bought from a band's bank, of the kind it is to buy next (_kind_to_buy): the best of that
## kind it can afford while it keeps back its last two (GangBank.choose). The kind's way of fighting
## and what it comes for; savage, and some of its parties out looking for you, if the band holds a
## grudge against you. Null if the band cannot pay for a party.
func buy_party(g: Gang) -> Warband:
	var kind := _kind_to_buy(g.bank)
	if kind == "":
		return null
	var choice := GangBank.choose(kind, g.bank, d.dice)
	var men: Array = (choice.units as Array).filter(func(u: String) -> bool: return d.can_build(u))
	if men.is_empty():
		return null
	var s := GangStyles.style(kind)
	var b := Warband.of(FactionDb.BANDITS, men)
	_join(b, g, kind)
	_sent[kind] = int(_sent.get(kind, 0)) + 1
	b.prices.assign(men.map(func(u: String) -> float: return GangBank.man_price(u, kind)))
	b.aggression = int(s.aggression)
	b.strategy = str(s.strategy)
	if g.has_grudge("player") and d.dice.chance(GRUDGE_HUNTS):
		b.strategy = StrategyBook.MANHUNT
		b.hunt_point = d.players[0] if not d.players.is_empty() else d.hub()
	b.adopt(b.strategy)
	b.want = str(d.dice.pick(s.wants))
	if g.has_grudge("player"):
		b.aggression = Aggression.SAVAGE
	var cost := 0.0
	for p in b.prices:
		cost += p
	g.bank -= cost
	_tell_bank(g, "%s pay %.0f for %s of the %s" % [Wording.sentence(g.called()), cost, "1 man" if men.size() == 1 else "%d men" % men.size(), kind], b)
	return b


## A party of a band has got home: its living men's cost and twice its haul come back.
func on_left(b: Warband) -> void:
	var g := gang_of(b)
	if g == null or b.in_hall or _broken.has(b.gang_id):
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
		if b.gang_id < 0 or b.in_hall or b.is_gone() or not b.ground.is_empty():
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
	if b.style == "" or b.in_hall or not b.ground.is_empty() or not d.weigh_odds:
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
	if b.style == "" or b.in_hall or not b.ground.is_empty() or not d.weigh_odds:
		return true
	if _mind(b, other, dist) or _came_for_its_charge(b, other):
		return true
	_steer_clear(b, other.pos, LootObjective.done(b) or b.fill() >= BanditNerve.FLEES_WITH)
	return false


## Whether a party is on its way to what this party of the Duke's guards: it weighed the guard when
## it chose the place (shies_from) and has come to take it on, so it does not go round them now
## (until 2026-12-07 it then rolled as for any of the Duke's men, three times in ten at best, and
## mostly went round the guard it had come for).
func _came_for_its_charge(b: Warband, other: Warband) -> bool:
	var c := d.raid.container(b.target_container)
	return c != null and guard_at(c.pos) == other and not shies_from(b, c.pos)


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
	else:
		LootObjective.turned_back(b, at, d.raid)
	var way := d.way_home(b) if off else (b.dest if b.has_dest else d.hub())
	b.go_round(at, way, Warband.HURRY if off else Warband.WALK)


## Whether a place is out of sight of the bandit lord in his hall (or there is no lord there).
func clear_of_lord(at: Vector2) -> bool:
	for b in d.bands:
		if b.in_hall and not b.is_gone() and b.post.distance_to(at) < LORD_CLEAR:
			return false
	return true


## A party of each band sets out from its hold as the raid begins, come for what its kind wants
## (the user, 2026-12-06: they contest you for the loot).
func send_out_the_first() -> void:
	if not has_gangs() or d.sandbox:
		return
	for g in gangs.list:
		send_out(g)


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


## Whoever keeps the hall sits there with his guard (hall_boss: Black Tom until he is killed, then
## the next of HallBosses, or nobody). He is a boss of the quests: no band's man, with no bank, no
## parties and no hold.
func _add_hall_band(at: Vector2) -> void:
	var b := _boss_band(hall_boss)
	if b == null:
		return
	b.title = str(FactionDb.BOSSES[hall_boss].name)
	b.style = str(FactionDb.BOSSES[hall_boss].get("style", HALL_STYLE))
	b.morale = float(GangStyles.style(b.style).morale)
	b.gang_name = "%s's men" % b.title
	b.band_no = 0
	b.leader_rank = LeaderRank.BOSS
	b.in_hall = true
	b.ground = hall_ground()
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


## A party is its band's: kind, the kind of party it is (GangStyles).
func _join(b: Warband, g: Gang, kind: String) -> void:
	b.gang_id = g.id
	b.band_no = g.id
	b.gang_name = g.called()
	b.style = kind
	b.morale = float(GangStyles.style(kind).morale)


## The hall the bandit lord holds (the zone "reeve_hall"): {"pos", "radius"}, or {} if the map has none.
func hall_ground() -> Dictionary:
	var hall := MapDb.zone_in(d.raid.map, HALL_ZONE)
	return {} if hall.is_empty() else {"pos": hall.pos, "radius": float(hall.radius)}


## Whether a party may go to a place: a gang's party that is not the lord's own keeps out of his hall,
## and HALL_KEEP_OFF past it (the user, 2026-12-03); every gang's keeps out of the church, which
## the Order and the Sultan's men fight over and the gangs leave to them (the user, 2026-12-04); and
## out of the Duke's castle and every hold but its own.
func may_go(b: Warband, at: Vector2) -> bool:
	if b.faction != FactionDb.BANDITS:
		return true
	for ground in _kept_off(b):
		if at.distance_to(ground.pos) <= float(ground.radius) + HALL_KEEP_OFF:
			return false
	return true


## The party of the Duke's that guards a place (it holds ground within HOST_SHY of it), or null.
func guard_at(at: Vector2) -> Warband:
	for o in d.bands:
		if o.faction == FactionDb.HOST and o.holds != "" and not o.is_gone() and o.pos.distance_to(at) < HOST_SHY:
			return o
	return null


## Whether a gang's party keeps its looting from a place the Duke's men guard: it does unless it
## would take the guard on (BanditNerve.decide: its kind's nerve, the odds, what it carries). A
## party that would comes for what they guard, and that is what the two fight over (the user,
## 2026-12-07: "I'd want them to fight but the fights should be more purposeful"); one that would
## not loots elsewhere, as every party did (2026-12-04).
func shies_from(b: Warband, at: Vector2) -> bool:
	var guard := guard_at(at)
	if guard == null:
		return false
	return BanditNerve.decide(GangStyles.style(b.style), BanditNerve.strength(b.alive_units()), BanditNerve.strength(guard.alive_units()), b.fill(), guard.engaged, false) != BanditNerve.FIGHT


## A gang's party has been through a container and left nothing it came for in it: no party of its
## gang after the same goes back to it this raid (picked_clean), so the next looks further off.
func note_picked_clean(b: Warband, container_id: String) -> void:
	if b.gang_id >= 0:
		_picked_clean.get_or_add(_agenda(b), {})[container_id] = true


func picked_clean(b: Warband, container_id: String) -> bool:
	return b.gang_id >= 0 and _picked_clean.get(_agenda(b), {}).has(container_id)


static func _agenda(b: Warband) -> String:
	return "%d:%s" % [b.gang_id, b.want]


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


## The places a gang's party keeps out of (may_go): the church, the lord's hall unless it is his, the
## castle, and every hold but its own.
func _kept_off(b: Warband) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var church := MapDb.church_zone_in(d.raid.map)
	if not church.is_empty():
		out.append({"pos": church.pos, "radius": float(church.get("radius", 8.0))})
	for side: String in FactionDb.CHURCH_SIDES:   # and the base of each side of the holy war that is still in it
		if d.war.here(side):
			out.append(d.war.ground(side))
	var hall := hall_ground()
	if not hall.is_empty() and not b.in_hall:
		out.append(hall)
	var castle := MapDb.zone_in(d.raid.map, str(d.raid.map.get("castle", {}).get("zone", "")))
	if not castle.is_empty():
		out.append({"pos": castle.pos, "radius": float(castle.radius)})
	var own := str(hold_of(gang_of(b)).get("id", ""))
	for hold: Dictionary in d.raid.map.get("holds", []):
		if str(hold.id) != own:
			out.append({"pos": MapDb.zone_in(d.raid.map, str(hold.id)).get("pos", hold.pos), "radius": float(hold.radius)})
	return out


## Whether a place is inside the lord's hall: his men set on nobody outside it (the user, 2026-12-03).
func in_the_hall(at: Vector2) -> bool:
	var hall := hall_ground()
	return not hall.is_empty() and at.distance_to(hall.pos) <= float(hall.radius)


## Whether two parties may come to blows as far as the ground each keeps goes (Warband.ground): the
## lord's men in his hall, a band at home in its hold and the castle's garrison fall only on a party
## that has come onto their ground; nobody outside draws them out.
func hall_allows(a: Warband, b: Warband) -> bool:
	return on_its_ground(a, b.pos) and on_its_ground(b, a.pos)


## Whether a place is on the ground a party keeps to, or the party keeps to none.
static func on_its_ground(b: Warband, at: Vector2) -> bool:
	return b.ground.is_empty() or at.distance_to(b.ground.pos) <= float(b.ground.radius)


## The holds pay their bands on the tick, and what has gone from a hoard comes off its band's bank.
## Each party of a band that is gone, come home or wiped out, sends a fresh one after it from the
## same hold in its own time (REPLACE_AFTER, the user, 2026-12-04), so a party that loots has the
## time to finish and get home before the next comes. They come out one at a time, ARRIVAL_GAP apart
## and WAVE_GRACE from the Duke's waves either way.
func step() -> void:
	if not has_gangs() or d.sandbox:
		return
	_pay_the_bands()
	_count_the_hoards()
	if _owed.is_empty() or not may_send_now():
		return
	for o: Dictionary in _owed:
		if float(o.at) > d.raid.elapsed:
			continue
		var g := gangs.gang(int(o.gang))
		if g != null and not gate_is_clear(g):
			continue   # its men watch the road from the gate, and wait
		var b: Warband = send_out(g, true) if g != null else null
		if b == null:
			continue   # its band cannot pay yet: it waits for the hold's next payment
		_owed.erase(o)
		last_arrival = d.raid.elapsed
		_gap = d.dice.range_f(ARRIVAL_GAP.x, ARRIVAL_GAP.y)
		d.record.note(d.raid.elapsed, "wave", "%s set out from %s to take the place of a party gone" % [RaidLog.name_of(b), b.home_name], b.id, b.pos)
		if d.near_player(b.pos, RaidArrivals.CLEAR * 2.0):
			d.say("Voices at %s: %s are setting out, looking for %s." % [b.home_name, b.called(), FactionDb.seeking(b.want)], "threat", b.faction)
		return


## Whether a band's gate is clear for a party to set out: none of the Duke's men on the move (a
## patrol, a party falling back; not a guard at his place) is within GATE_WATCH of it (the user,
## 2026-12-07). The Fortified Outpost's gate opens 25 m from a junction his patrols pass, and its
## parties walked out into them: it lost three and four of five in a raid.
func gate_is_clear(g: Gang) -> bool:
	var hold := hold_of(g)
	if hold.is_empty():
		return true
	for o in d.bands:
		if o.faction == FactionDb.HOST and not o.is_gone() and o.ground.is_empty() and o.holds == "" and o.pos.distance_to(hold.gate) < GATE_WATCH:
			return false
	return true


## Whether a gang's party may come out now: there is time left, the last came ARRIVAL_GAP ago, and the
## Duke's last wave and his next are WAVE_GRACE away.
func may_send_now() -> bool:
	if not has_gangs() or d.sandbox or d.raid.time_left() < RaidArrivals.STOP:
		return false
	if d.raid.elapsed - last_arrival < _gap:
		return false
	if d.raid.elapsed - d.host.last_wave < WAVE_GRACE:
		return false
	return not (d.host.wave_at >= 0.0 and d.host.wave_at - d.raid.elapsed < WAVE_GRACE)


## A party of a band is gone from the map: another comes out after it, in REPLACE_AFTER.
func _owe_one(b: Warband) -> void:
	if b.gang_id >= 0 and not b.in_hall and not d.sandbox and not _broken.has(b.gang_id):
		_owed.append({"at": d.raid.elapsed + d.dice.range_f(replace_after.x, replace_after.y), "gang": b.gang_id})


## When the parties owed are due, soonest first.
func owed() -> Array[float]:
	var out: Array[float] = []
	for o: Dictionary in _owed:
		out.append(float(o.at))
	out.sort()
	return out
