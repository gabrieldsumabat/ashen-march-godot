class_name Brawls
extends RefCounted
## Fights between hostile parties, played out in 3D wherever on the map they meet: nothing is
## settled on paper. When two parties come near (BanditNerve.NOTICE), a bandit party weighs whether
## to fight at all (RaidGangs.weigh, BanditNerve.fight_chance): it may go round, go after them, or run
## with its loot; a party already set upon fights. In the fight every man is given his foe afresh
## twice a second (FoeChoice): whoever is at his throat, whoever his fellows are not on yet, by his
## party's way of fighting. Strike one of them and he turns on you instead.
## A fight is heard far off (RaidDirector.hear), and draws the crows.

const START_RANGE := 12.0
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
	if bridge.raid.elapsed < FightAftermath.AFTER and not bridge.director.sandbox:
		return
	var live := bridge.director.live_bands()
	for i in live.size():
		for j in range(i + 1, live.size()):
			var a := live[i]
			var b := live[j]
			if a.breaking or b.breaking or not FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no):
				continue
			if not bridge.director.bandits.hall_allows(a, b):
				continue   # the lord's men fall on nobody outside his hall
			if not bridge.director.church.may_fall_out(a, b):
				continue
			if fighting.has(a.id) and fighting.has(b.id):
				continue
			var dist := _closest(a, b)
			if dist > START_RANGE * (2.0 if bridge.director.bandits.feuding(a, b) else 1.0):
				if dist <= BanditNerve.NOTICE:
					_sees_coming(a, b, dist)
					_sees_coming(b, a, dist)
				continue
			var a_will := _will_fight(a, b, dist)
			var b_will := _will_fight(b, a, dist)
			if not (a_will or b_will):
				continue   # each goes its way round the other
			_set_upon(a, b)
			_set_upon(b, a)
			var key := "%d:%d" % [a.id, b.id]
			if not _told.has(key):
				_told[key] = true
				bridge.director.say("%s have fallen on %s." % [a.called(), b.called()], "info", "")


## A party not yet fighting sees another coming (BanditNerve.NOTICE): a gang's goes round it, or
## goes after it (RaidGangs.weigh).
func _sees_coming(band: Warband, other: Warband, dist: float) -> void:
	if not fighting.has(band.id):
		bridge.director.bandits.weigh(band, other, dist)


## Whether a party falls on another it has come near: one already fighting it or set upon does; a
## gang's party weighs the odds, what each carries and whether the other is busy (RaidGangs.weigh).
func _will_fight(band: Warband, other: Warband, dist: float) -> bool:
	if fighting.has(band.id) and str(foe_of.get(band.id, "")) == other.faction:
		return true
	return bridge.director.bandits.weigh(band, other, dist)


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
	bridge.alarms.call_for_help(band)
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
		for r in mine:
			if bridge.is_player(r.last_attacker) and r.target != r.last_attacker and r.global_position.distance_to(r.last_attacker.global_position) < PROVOKED_RANGE:
				r.retarget(r.last_attacker)
		var foes_left := PartyFight.choose_foes(mine, _foes_of(band), band.tactic)
		for r in mine:
			if r.target == null or not is_instance_valid(r.target) or r.target.dead:
				r.retarget(bridge.nearest_player(r.global_position))
		if not foes_left:
			fighting.erase(band_id)
			bridge.fight_won(band, float(began.get(band_id, bridge.raid.elapsed)), str(foe_of.get(band_id, "")))
			began.erase(band_id)
			foe_of.erase(band_id)


## The living men of every party hostile to this one that it would fight where they now stand: a fight
## the bandits and a church side began at the church ends once they are away from it, and the lord's
## men let go of a foe who leaves his hall (RaidChurch.may_fall_out, RaidGangs.hall_allows).
func _foes_of(band: Warband) -> Array[Raider]:
	var out: Array[Raider] = []
	for other in bridge.director.live_bands():
		if other != band and FactionDb.are_hostile(band.faction, other.faction, band.band_no, other.band_no) and bridge.director.church.may_fall_out(band, other) and bridge.director.bandits.hall_allows(band, other):
			for o in bridge.members(other):
				if o and not o.dead:
					out.append(o)
	return out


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
