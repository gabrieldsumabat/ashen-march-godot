class_name GangSupply
extends DirectorAide
## What keeps the bandits' parties coming in a raid (RaidGangs; the user, 2026-12-06 and 2026-12-07):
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
##   - a band with a grudge against you sends some of its parties looking for you

const GRUDGE_HUNTS := 0.5          # a party of a gang that wants you dead comes looking for you
const WAVE_GRACE := 30.0           # seconds a gang party's coming keeps from the Duke's waves, either way (the user, 2026-12-04)
const REPLACE_AFTER := Vector2(120.0, 150.0)   # seconds after a party is gone that the one taking its place comes out: two minutes at least (45 to 90 until the user, 2026-12-05)
const ARRIVAL_GAP := Vector2(20.0, 30.0)     # seconds between one gang party coming out and the next
const INCOME_EVERY := 600.0        # seconds of a raid between a hold's payments to its band (the user, 2026-12-06: every 10 minutes)
const HOARD_SHARE := 0.5           # of a band's bank, the share that lies in its hoard as silver when a raid begins
const HOARD_PURSE := 60            # silver to one purse in a hoard
const GATE_WATCH := 45.0           # metres from its hold's gate within which the Duke's men on the move keep a party from setting out

var last_arrival := -INF          # when a gang party last came out after the start
var replace_after := REPLACE_AFTER   # seconds, least and most (a test run sets its own: --gang-respawn)
var _owed: Array[Dictionary] = [] # {"at", "gang"}: when the party owed for one gone comes out, and whose (step)
var _gap := 0.0                   # seconds the next party keeps from the last (ARRIVAL_GAP)
var _paid := 0                    # how many times the holds have paid their bands this raid
var _hoards := {}                 # gang id -> {"id": its hoard's container, "worth": the silver last counted in it}
var _sent := {}                   # kind of party (GangStyles) -> how many the bands have sent out this raid


## The holds pay their bands on the tick, and what has gone from a hoard comes off its band's bank.
## Each party of a band that is gone, come home or wiped out, sends a fresh one after it from the
## same hold in its own time (REPLACE_AFTER, the user, 2026-12-04), so a party that loots has the
## time to finish and get home before the next comes. They come out one at a time, ARRIVAL_GAP apart
## and WAVE_GRACE from the Duke's waves either way.
func step() -> void:
	if not d.bandits.has_gangs() or d.sandbox:
		return
	pay_the_bands()
	_count_the_hoards()
	if _owed.is_empty() or not may_send_now():
		return
	for o: Dictionary in _owed:
		if float(o.at) > d.raid.elapsed:
			continue
		var g := d.bandits.gangs.gang(int(o.gang))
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


## The band's hoard, in its hold: HOARD_SHARE of its bank lies in it as silver.
func fill_hoard(g: Gang, hold: Dictionary) -> void:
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
		var g := d.bandits.gangs.gang(id)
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
func pay_the_bands() -> void:
	while d.raid.elapsed >= _paid * INCOME_EVERY:
		_paid += 1
		for g in d.bandits.gangs.list:
			var hold := d.bandits.hold_of(g)
			if hold.is_empty() or d.bandits.is_broken(g.id):
				continue
			g.bank += float(hold.income)
			d.record.note(d.raid.elapsed, "bank", "%s pays %s %.0f (bank %.0f)" % [Wording.sentence(str(hold.name)), g.called(), float(hold.income), g.bank], -1, hold.pos)


## A party of each band sets out from its hold as the raid begins, come for what its kind wants
## (the user, 2026-12-06: they contest you for the loot).
func send_out_the_first() -> void:
	if not d.bandits.has_gangs() or d.sandbox:
		return
	for g in d.bandits.gangs.list:
		send_out(g)


## The next party of the bands, for whoever asks for one (the arena, a guest's reinforcements): the
## first band that can pay.
func make_band() -> Warband:
	for g in d.bandits.gangs.list:
		var b := buy_party(g)
		if b:
			return b
	return null


## A party of a band sets out from its hold, bought from its bank (buy_party); with its last party's
## worth left, the leader is forced out of his house himself, with his guard, instead. arriving: the
## raid is under way, so the scene is to give it bodies. Null if the band sends nothing.
func send_out(g: Gang, arriving := false) -> Warband:
	var hold := d.bandits.hold_of(g)
	if hold.is_empty() or d.bandits.is_broken(g.id):
		return null
	var home: Warband = d.bandits.leader_at_home(g)
	if home != null and not home.is_gone() and not home.engaged and home.keeps_ground() and GangBank.parties_left(g.bank, g.style) <= 1:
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
## guard to loot as a party does. If he dies out there the band is finished (RaidGangs._band_breaks).
func _leader_comes_out(g: Gang, home: Warband) -> Warband:
	var s := GangStyles.style(g.style)
	home.ground = null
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
	RaidGangs.join(b, g, kind)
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
	var cost := GangBank.cost_of(b)
	g.bank -= cost
	_tell_bank(g, "%s pay %.0f for %s of the %s" % [Wording.sentence(g.called()), cost, "1 man" if men.size() == 1 else "%d men" % men.size(), kind], b)
	return b


## A party of a band has got home: its living men's cost and twice its haul come back.
func on_left(b: Warband) -> void:
	var g := d.bandits.gang_of(b)
	if g == null or b.in_hall or d.bandits.is_broken(b.gang_id):
		return
	_owe_one(b)
	var back := GangBank.got_out(b)
	g.bank += back
	_tell_bank(g, "%s get out with %.0f worth: %.0f back to %s" % [RaidLog.name_of(b), GangBank.haul(b), back, g.called()], b, b.pos)


## A party's last man has fallen: its gang gets half of what it had looted.
func wiped_out(b: Warband) -> void:
	_owe_one(b)
	var g := d.bandits.gang_of(b)
	if g == null:
		return
	var back := GangBank.wiped_out(b)
	g.bank += back
	_tell_bank(g, "%s are wiped out with %.0f worth: %.0f back to %s" % [RaidLog.name_of(b), GangBank.haul(b), back, g.called()], b, b.pos)


## Into the raid log: what a gang's bank did, and what it holds now.
func _tell_bank(g: Gang, what: String, b: Warband, at := Vector2.INF) -> void:
	d.record.note(d.raid.elapsed, "bank", "%s (bank %.0f)" % [what, g.bank], b.id if b.id > 0 else -1, at)


## Whether a band's gate is clear for a party to set out: none of the Duke's men on the move (a
## patrol, a party falling back; not a guard at his place) is within GATE_WATCH of it (the user,
## 2026-12-07). The Fortified Outpost's gate opens 25 m from a junction his patrols pass, and its
## parties walked out into them: it lost three and four of five in a raid.
func gate_is_clear(g: Gang) -> bool:
	var hold := d.bandits.hold_of(g)
	if hold.is_empty():
		return true
	for o in d.bands:
		if o.faction == FactionDb.HOST and not o.is_gone() and not o.keeps_ground() and o.holds == "" and o.pos.distance_to(hold.gate) < GATE_WATCH:
			return false
	return true


## Whether a gang's party may come out now: there is time left, the last came ARRIVAL_GAP ago, and the
## Duke's last wave and his next are WAVE_GRACE away.
func may_send_now() -> bool:
	if not d.bandits.has_gangs() or d.sandbox or d.raid.time_left() < RaidArrivals.STOP:
		return false
	if d.raid.elapsed - last_arrival < _gap:
		return false
	if d.raid.elapsed - d.host.last_wave < WAVE_GRACE:
		return false
	return not (d.host.wave_at >= 0.0 and d.host.wave_at - d.raid.elapsed < WAVE_GRACE)


## A party of a band is gone from the map: another comes out after it, in REPLACE_AFTER.
func _owe_one(b: Warband) -> void:
	if b.gang_id >= 0 and not b.in_hall and not d.sandbox and not d.bandits.is_broken(b.gang_id):
		_owed.append({"at": d.raid.elapsed + d.dice.range_f(replace_after.x, replace_after.y), "gang": b.gang_id})


## A band is broken: nothing more is owed it.
func forget(gang_id: int) -> void:
	_owed = _owed.filter(func(o: Dictionary) -> bool: return int(o.gang) != gang_id)


## When the parties owed are due, soonest first.
func owed() -> Array[float]:
	var out: Array[float] = []
	for o: Dictionary in _owed:
		out.append(float(o.at))
	out.sort()
	return out
