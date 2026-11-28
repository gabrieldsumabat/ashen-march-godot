class_name Brawls
extends RefCounted
## Fights between hostile parties near you, played out in 3D. When two parties' fighters come
## close, each turns on the nearest enemy of the other; when a foe falls they find the next.
## Strike one of them and he turns on you instead. Far from you, the director settles such fights
## on paper (RaidDirector.resolve_fight), so nothing is fought twice.

const START_RANGE := 12.0
const NEAR_PLAYER := 70.0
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


func _start_new() -> void:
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
			if not (_near_player(a) or _near_player(b)) or _closest(a, b) > START_RANGE * (2.0 if bridge.director.bandits.feuding(a, b) else 1.0):
				continue
			_set_upon(a, b)
			_set_upon(b, a)
			var key := "%d:%d" % [a.id, b.id]
			if not _told.has(key):
				_told[key] = true
				bridge.director.say("%s have fallen on %s." % [a.called(), b.called()], "info", "")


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


## Keep each brawler on a living foe; the provoked turn on you; a party with no foes left goes
## back to minding you (the bridge lets it go if you're far away).
func _keep_going() -> void:
	for band_id in fighting.keys():
		var band := bridge.director.band(band_id)
		if band == null or band.is_gone():
			fighting.erase(band_id)
			began.erase(band_id)
			continue
		var foes_left := false
		for r in bridge.members(band):
			if bridge.is_player(r.last_attacker) and r.target != r.last_attacker and r.global_position.distance_to(r.last_attacker.global_position) < PROVOKED_RANGE:
				r.retarget(r.last_attacker)
				continue
			if bridge.is_player(r.target):
				continue
			if r.target == null or not is_instance_valid(r.target) or r.target.dead:
				var foe := _nearest_foe(r, band)
				r.retarget(foe if foe else bridge.nearest_player(r.global_position))
				if foe:
					foes_left = true
			else:
				foes_left = true
		if not foes_left:
			fighting.erase(band_id)
			bridge.fight_won(band, float(began.get(band_id, bridge.raid.elapsed)), str(foe_of.get(band_id, "")))
			began.erase(band_id)
			foe_of.erase(band_id)


func _nearest_foe(r: Raider, band: Warband) -> Raider:
	var candidates: Array[Raider] = []
	for other in bridge.director.live_bands():
		if other != band and FactionDb.are_hostile(band.faction, other.faction, band.band_no, other.band_no):
			candidates.append_array(bridge.members(other))
	var foe := _nearest(r, candidates)
	return foe if foe and foe.global_position.distance_to(r.global_position) <= FOE_RANGE else null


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


func _near_player(band: Warband) -> bool:
	for r in bridge.members(band):
		if bridge.near_a_player(r.global_position, NEAR_PLAYER):
			return true
	return false
