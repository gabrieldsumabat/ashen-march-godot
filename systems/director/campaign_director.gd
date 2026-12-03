class_name CampaignDirector
extends RefCounted
## The factions across the campaign: how strong each is on each map, and how much is left to
## find there. Between raids the factions move:
##   - your kills thin a faction on that map; it recovers toward its usual strength
##   - looting thins a map; it refills slowly while nobody picks it over
##   - bandits drift toward the map with the most left to take (their incentive)
##   - the Host is as strong on a map as it knows you to be dangerous (HostNotice): the more of its
##     men you kill and the more who see you and live, the more of the map is the Host's
##   - the Order of the White Hart comes to a map on the day its entry names (MapDb
##     "church_sides_from"), the Sultan's men hard on its heels; wherever both are, they fight over
##     the church (ChurchWar)
##   - the bandit gangs rise, feud, swallow each other and are replaced (Gangs)

const KILL_DENT := 0.04
const SEARCH_DENT := 0.02
const RECOVERY := 0.03
const REFILL := 0.08
const MIN_ABUNDANCE := 0.25
const MAX_ABUNDANCE := 1.2
const BANDIT_PULL := 0.05
const CHURCH_SIDE_COMES := 0.3   # how strong the Order and the Sultan's men are on a map the day they come

var influence := {}   # map id -> faction id -> 0..1
var abundance := {}   # map id -> how much is left (1 = as found)
var gangs := Gangs.new()
var church := ChurchWar.new()
var notice := HostNotice.new()   # how well the Duke's Host knows you
var _host_blood := false         # a man of the Host fell to you since the last night: not a quiet day
var heard: Array[Dictionary] = []   # news since the camp last asked, with what it is about (take_heard)


func setup(dice: Dice = null) -> void:
	for map_id in MapDb.ORDER:
		influence[map_id] = (MapDb.get_map(map_id).presence as Dictionary).duplicate()
		abundance[map_id] = 1.0
	gangs.setup(dice if dice else Dice.new(1))
	for map_id in MapDb.ORDER:
		if has_church(map_id) and strength(map_id, FactionDb.THE_ORDER) > 0.0 and strength(map_id, FactionDb.MAMLUKS) > 0.0:
			church.contest(map_id)


func strength(map_id: String, faction_id: String) -> float:
	return float(influence.get(map_id, {}).get(faction_id, 0.0))


func abundance_of(map_id: String) -> float:
	return float(abundance.get(map_id, 1.0))


## 1 on the first days, up to 5: how hard the raids hit back.
static func threat(day: int) -> int:
	return mini(5, 1 + int((day - 1) / 5))


## The faction weights a raid on this map is built from.
func presence_for_raid(map_id: String, day: int) -> Dictionary:
	var out := {}
	for f in FactionDb.ORDER:
		var w := strength(map_id, f)
		if f == FactionDb.HOST and w > 0.0:
			w += notice.power_bonus()   # it comes in strength where it knows you
		if f in FactionDb.CHURCH_SIDES and not FactionDb.church_war:
			w = 0.0
		out[f] = w
	return out




func strongest_on(map_id: String, among: Array) -> String:
	var best := ""
	var best_w := 0.0
	for f in among:
		if strength(map_id, f) > best_w:
			best_w = strength(map_id, f)
			best = f
	return best


## What a raid did to the world. Returns lines to tell (the gangs' news).
func on_raid(result: RaidResult, containers_searched: int, dice: Dice = null) -> Array[String]:
	var m: Dictionary = influence.get(result.map_id, {})
	for k in result.kills:
		if m.has(k.faction) and k.faction != FactionDb.HOST:
			m[k.faction] = maxf(0.05, float(m[k.faction]) - KILL_DENT)
	church.apply(result.map_id, result.chronicle)
	var news: Array[String] = []
	_tell(news, _host_notice(result), "host")
	abundance[result.map_id] = maxf(MIN_ABUNDANCE, abundance_of(result.map_id) - SEARCH_DENT * containers_searched)
	_tell(news, gangs.apply(result.chronicle, dice if dice else Dice.new(1)), "gangs")
	return news


## What the raid told the Host about you (HostNotice): its men you killed, those who saw you and
## lived, a way out it held that you broke through, its hunters you got away from, and your fall.
func _host_notice(result: RaidResult) -> Array[String]:
	var kills := result.chronicle.filter(func(e: Dictionary) -> bool: return e.kind == "death" and e.faction == FactionDb.HOST and e.by == "player")
	var witnesses := 0
	for e: Dictionary in result.chronicle:
		if e.kind == "witnesses":
			witnesses += int(e.n)
	var has := func(kind: String) -> bool: return result.chronicle.any(func(e: Dictionary) -> bool: return e.kind == kind)
	var captain_fell := kills.any(func(e: Dictionary) -> bool: return e.rank == LeaderRank.CAPTAIN)
	_host_blood = _host_blood or not kills.is_empty()
	return notice.after_raid(kills, witnesses, has.call("broke_through"), result.outcome == RaidOutcome.DIED, has.call("hunted"), captain_fell)


## The world moves on overnight. Returns news for the camp's morning report.
func advance_day(day: int, dice: Dice = null) -> Array[String]:
	var news: Array[String] = []
	_tell(news, gangs.advance_day(dice if dice else Dice.new(day)), "gangs")
	_tell(news, notice.advance_day(not _host_blood), "host")
	_host_blood = false
	for map_id in MapDb.ORDER:
		var base: Dictionary = MapDb.get_map(map_id).presence
		for f in base:
			var cur := strength(map_id, f)
			var target := float(base[f])
			influence[map_id][f] = move_toward(cur, target, RECOVERY)
		abundance[map_id] = minf(MAX_ABUNDANCE, abundance_of(map_id) + REFILL)
	var richest := _richest_map()
	for map_id in MapDb.ORDER:
		var b := strength(map_id, FactionDb.BANDITS)
		if map_id == richest and float(MapDb.get_map(map_id).presence.get(FactionDb.BANDITS, 0.0)) > 0.0:
			influence[map_id].bandits = minf(1.0, b + BANDIT_PULL)
	if richest != "" and day % 3 == 0:
		_tell(news, ["Bandits are drifting toward %s: there is still plenty to pick over." % MapDb.get_map(richest).name], "roads")
	for map_id in MapDb.ORDER:
		var came: Array[String] = []
		_church_sides_come(map_id, day, came)
		_tell(news, came, "church")
	if church.casket_with == FactionDb.MAMLUKS:
		for map_id in MapDb.ORDER:
			influence[map_id].mamluks = maxf(0.0, strength(map_id, FactionDb.MAMLUKS) - ChurchWar.LEAVING)
	for map_id in MapDb.ORDER:
		if has_church(map_id) and strength(map_id, FactionDb.THE_ORDER) > 0.0 and strength(map_id, FactionDb.MAMLUKS) > 0.0:
			church.contest(map_id)
		else:
			church.end(map_id)
	if FactionDb.church_war:
		_tell(news, church.advance_day(dice if dice else Dice.new(day), func(map_id: String) -> String: return _church_name(map_id)), "church")
	return news


## News goes into the morning report, and is heard by the camp as what it is about (Chronicle).
func _tell(news: Array[String], lines: Array[String], about: String) -> void:
	news.append_array(lines)
	for line in lines:
		heard.append({"text": line, "about": about})


## The news heard since last asked: [{"text", "about"}]. Asking clears it.
func take_heard() -> Array[Dictionary]:
	var out := heard
	heard = []
	return out


## Who holds the church on this map in the next raid ("order", "mamluks"), or "" if they are not
## both there.
func church_holder(map_id: String) -> String:
	return church.holder(map_id) if FactionDb.church_war else ""


## A map whose entry names the day the church's two sides come to it (MapDb "church_sides_from"):
## the Order of the White Hart that day, the Sultan's men on its heels unless they have gone home
## with the casket, and both stay from then on.
func _church_sides_come(map_id: String, day: int, news: Array[String]) -> void:
	if not FactionDb.church_war:
		return
	var m := MapDb.get_map(map_id)
	var from := int(m.get("church_sides_from", 0))
	if from <= 0 or day < from:
		return
	if day == from:
		news.append("White surcoats on the north road. The Order of the White Hart has come to %s." % m.name)
		if church.casket_with != FactionDb.MAMLUKS:
			news.append("Yellow banners a mile behind them: the Sultan's men, who have chased the Order across half the world.")
	influence[map_id].order = maxf(strength(map_id, FactionDb.THE_ORDER), CHURCH_SIDE_COMES)
	if church.casket_with != FactionDb.MAMLUKS:
		if day > from and strength(map_id, FactionDb.MAMLUKS) <= 0.0:
			news.append("Yellow banners on the north road: the Sultan's men have run the Order of the White Hart to ground at %s." % m.name)
		influence[map_id].mamluks = maxf(strength(map_id, FactionDb.MAMLUKS), CHURCH_SIDE_COMES)


static func has_church(map_id: String) -> bool:
	return not MapDb.church_zone(map_id).is_empty()


static func _church_name(map_id: String) -> String:
	var m := MapDb.get_map(map_id)
	return str(m.get("church_called", Wording.mid(str(MapDb.church_zone(map_id).get("name", "the church"))) + " at " + str(m.name)))


func _richest_map() -> String:
	var best := ""
	var best_a := -1.0
	for map_id in MapDb.ORDER:
		if abundance_of(map_id) > best_a:
			best_a = abundance_of(map_id)
			best = map_id
	return best


func to_dict() -> Dictionary:
	return {"influence": influence.duplicate(true), "abundance": abundance.duplicate(), "gangs": gangs.to_dict(), "church": church.to_dict(), "notice": notice.to_dict(), "host_blood": _host_blood}


func load_from(d: Dictionary) -> void:
	setup()
	var raw_influence := SaveRead.dict_at(d, "influence")
	var raw_abundance := SaveRead.dict_at(d, "abundance")
	for map_id in MapDb.ORDER:
		var raw_inf := SaveRead.dict_at(raw_influence, map_id)
		for f in FactionDb.ORDER:
			if raw_inf.has(f):
				influence[map_id][f] = clampf(SaveRead.number_at(raw_inf, f), 0.0, 1.0)
		abundance[map_id] = clampf(SaveRead.number_at(raw_abundance, map_id, 1.0), MIN_ABUNDANCE, MAX_ABUNDANCE)
	gangs.load_from(SaveRead.dict_at(d, "gangs"), Dice.new(1))
	church.load_from(SaveRead.dict_at(d, "church"))
	notice.load_from(SaveRead.dict_at(d, "notice"))
	_host_blood = SaveRead.flag_at(d, "host_blood")
