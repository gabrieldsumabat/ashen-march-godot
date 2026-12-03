class_name Brawls
extends RefCounted
## Fights between hostile parties, played out in 3D wherever on the map they meet: nothing is
## settled on paper. When two parties come close, a bandit party first weighs whether to fight at all
## (RaidGangs.meets, BanditNerve): it may go round, or run with its loot; a party already set upon
## fights. In the fight every man is given his foe afresh twice a second (FoeChoice): whoever is at
## his throat, whoever his fellows are not on yet, by his party's way of fighting. Strike one of them
## and he turns on you instead. A fight is heard far off (RaidDirector.hear), and draws the crows.

const START_RANGE := 12.0
const FOE_RANGE := 25.0
const PROVOKED_RANGE := 8.0

var bridge: WarbandBridge
var fighting := {}   # band id -> true while it brawls with another party
var began := {}      # band id -> raid seconds its brawl began (its dead since then are stripped after)
var foe_of := {}     # band id -> the faction it fought (a church clash settles when one side wins)
var _told := {}


func _init(b: WarbandBridge) -> void:
	bridge = b


func step() -> void:
	_start_new()
	_keep_going()


func is_brawling(band_id: int) -> bool:
	return fighting.has(band_id)


## Two hostile parties near each other fall on each other, but not in the raid's first minutes
## (FightAftermath.AFTER): the parties that were there when you came are not already at it.
func _start_new() -> void:
	if bridge.raid.elapsed < FightAftermath.AFTER:
		return
	var live := bridge.director.live_bands()
	for i in live.size():
		for j in range(i + 1, live.size()):
			var a := live[i]
			var b := live[j]
			if a.breaking or b.breaking or not FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no):
				continue
			if not bridge.director.church.may_fall_out(a, b):
				continue
			if fighting.has(a.id) and fighting.has(b.id):
				continue
			if _closest(a, b) > START_RANGE * (2.0 if bridge.director.bandits.feuding(a, b) else 1.0):
				continue
			var a_will := _will_fight(a, b)
			var b_will := _will_fight(b, a)
			if not (a_will or b_will):
				continue   # each goes its way round the other
			_set_upon(a, b)
			_set_upon(b, a)
			var key := "%d:%d" % [a.id, b.id]
			if not _told.has(key):
				_told[key] = true
				bridge.director.say("%s have fallen on %s." % [a.called(), b.called()], "info", "")


## Whether a party falls on another it has come near: one already fighting it or set upon does; a
## gang's party weighs the odds, its loot and whether the other is busy (RaidGangs.meets).
func _will_fight(band: Warband, other: Warband) -> bool:
	if fighting.has(band.id) and str(foe_of.get(band.id, "")) == other.faction:
		return true
	var busy := fighting.has(other.id) or other.engaged
	return bridge.director.bandits.meets(band, other.pos, BanditNerve.strength(other.alive_units()), busy)


## A party joins a fight on its own account (a side sworn to you, falling on those you fight).
func join(band: Warband, foes: Warband) -> void:
	_set_upon(band, foes)
	bridge.director.say("%s come to your side against %s." % [Wording.sentence(band.called()), foes.called()], "good", band.faction)


func _set_upon(band: Warband, foes: Warband) -> void:
	fighting[band.id] = true
	if not began.has(band.id):
		began[band.id] = bridge.raid.elapsed
	foe_of[band.id] = foes.faction
	bridge.director.report_engaged(band.id, true)
	var their := bridge.members(foes)
	for r in bridge.members(band):
		var foe := _nearest(r, their)
		if foe:
			r.retarget(foe)
			r.engage()


## Each brawler is given his foe afresh (FoeChoice); the provoked turn on you; a party with no foes
## left goes back to minding you (the bridge lets it go if you're far away).
func _keep_going() -> void:
	for band_id in fighting.keys():
		var band := bridge.director.band(band_id)
		if band == null or band.is_gone():
			fighting.erase(band_id)
			began.erase(band_id)
			continue
		bridge.director.hear(band.pos, "fight")
		var mine := bridge.members(band)
		var foes := _foes_of(band)
		var intent := FoeChoice.intent_of(band.tactic)
		var foes_left := false
		for r in mine:
			if bridge.is_player(r.last_attacker) and r.target != r.last_attacker and r.global_position.distance_to(r.last_attacker.global_position) < PROVOKED_RANGE:
				r.retarget(r.last_attacker)
				continue
			if bridge.is_player(r.target) and is_instance_valid(r.target) and not r.target.dead:
				continue
			var near: Array[Raider] = []
			for o in foes:
				if o.global_position.distance_to(r.global_position) <= FOE_RANGE:
					near.append(o)
			if near.is_empty():
				if r.target == null or not is_instance_valid(r.target) or r.target.dead:
					r.retarget(bridge.nearest_player(r.global_position))
				continue
			foes_left = true
			var k := FoeChoice.pick(near.map(func(o: Raider) -> Dictionary: return _candidate(r, o, mine)), intent)
			if near[k] != r.target:
				r.retarget(near[k])
				r.engage()
		if not foes_left:
			fighting.erase(band_id)
			bridge.fight_won(band, float(began.get(band_id, bridge.raid.elapsed)), str(foe_of.get(band_id, "")))
			began.erase(band_id)
			foe_of.erase(band_id)


## The living men of every party hostile to this one.
func _foes_of(band: Warband) -> Array[Raider]:
	var out: Array[Raider] = []
	for other in bridge.director.live_bands():
		if other != band and FactionDb.are_hostile(band.faction, other.faction, band.band_no, other.band_no):
			for o in bridge.members(other):
				if o and not o.dead:
					out.append(o)
	return out


## What FoeChoice weighs of one foe `o` for the man `r`, among his own party `mine`.
func _candidate(r: Raider, o: Raider, mine: Array[Raider]) -> Dictionary:
	var to_r := r.global_position - o.global_position
	to_r.y = 0.0
	var marks := 0
	for m in mine:
		if m != r and m.target == o:
			marks += 1
	return {"dist": to_r.length(), "at_me": o.target == r, "marks": marks,
		"back_to_me": to_r.length() > 0.01 and o.facing().dot(to_r.normalized()) < FoeChoice.BEHIND_COS, "current": r.target == o}


func _nearest(r: Raider, among: Array[Raider]) -> Raider:
	var best: Raider = null
	for o in among:
		if best == null or o.global_position.distance_to(r.global_position) < best.global_position.distance_to(r.global_position):
			best = o
	return best


func _closest(a: Warband, b: Warband) -> float:
	var best := INF
	for ra in bridge.members(a):
		for rb in bridge.members(b):
			best = minf(best, ra.global_position.distance_to(rb.global_position))
	return best
