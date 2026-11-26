class_name CampaignDirector
extends RefCounted
## The factions across the campaign: how strong each is on each map, and how much is left to
## find there. Between raids the factions move:
##   - your kills thin a faction on that map; it recovers toward its usual strength
##   - looting thins a map; it refills slowly while nobody picks it over
##   - bandits drift toward the map with the most left to take (their incentive)
##   - the Host starts strong and grows every day; every man it loses on a map (to anyone) drains
##     it there, and half of what it loses goes to the gangs and the Order on that map
##   - the Order of the White Hart reaches Dunmere on day ORDER_ARRIVES
##   - the bandit gangs rise, feud, swallow each other and are replaced (Gangs)

const KILL_DENT := 0.04
const SEARCH_DENT := 0.02
const RECOVERY := 0.03
const REFILL := 0.08
const MIN_ABUNDANCE := 0.25
const MAX_ABUNDANCE := 1.2
const BANDIT_PULL := 0.05
const ORDER_ARRIVES := 8
const HOST_DAILY := 0.012        # how much stronger the Host grows each day, on every map it holds
const HOST_MOST := 1.0
const HOST_LOSS := 0.012          # what each man it loses costs it on that map

var influence := {}   # map id -> faction id -> 0..1
var abundance := {}   # map id -> how much is left (1 = as found)
var gangs := Gangs.new()


func setup(dice: Dice = null) -> void:
	for map_id in MapDb.ORDER:
		influence[map_id] = (MapDb.get_map(map_id).presence as Dictionary).duplicate()
		abundance[map_id] = 1.0
	gangs.setup(dice if dice else Dice.new(1))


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
		if f == "host":
			w *= 1.0 + 0.1 * (threat(day) - 1)
		out[f] = w
	return out


## The Host's dead on a map, whoever killed them: it is weaker there, and the others rise into the
## room it leaves.
func _host_losses(m: Dictionary, chronicle: Array) -> void:
	if not m.has("host"):
		return
	var dead := chronicle.filter(func(e: Dictionary) -> bool: return e.kind == "death" and e.faction == "host").size()
	var loss := minf(float(m.host) - 0.05, HOST_LOSS * dead)
	if loss <= 0.0:
		return
	m.host = float(m.host) - loss
	var others := ["bandits", "order"].filter(func(f: String) -> bool: return m.has(f) and float(m[f]) > 0.0)
	for f in others:
		m[f] = minf(1.0, float(m[f]) + loss * 0.5 / others.size())


## Where the Host would stand on a map by today: its usual strength and a little more each day.
func host_target(map_id: String, day: int) -> float:
	var base := float(MapDb.get_map(map_id).presence.get("host", 0.0))
	return minf(HOST_MOST, base + HOST_DAILY * (day - 1)) if base > 0.0 else 0.0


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
		if m.has(k.faction) and k.faction != "host":
			m[k.faction] = maxf(0.05, float(m[k.faction]) - KILL_DENT)
	_host_losses(m, result.chronicle)
	abundance[result.map_id] = maxf(MIN_ABUNDANCE, abundance_of(result.map_id) - SEARCH_DENT * containers_searched)
	return gangs.apply(result.chronicle, dice if dice else Dice.new(1))


## The world moves on overnight. Returns news for the camp's morning report.
func advance_day(day: int, dice: Dice = null) -> Array[String]:
	var news: Array[String] = []
	news.append_array(gangs.advance_day(dice if dice else Dice.new(day)))
	for map_id in MapDb.ORDER:
		var base: Dictionary = MapDb.get_map(map_id).presence
		for f in base:
			var cur := strength(map_id, f)
			var target := host_target(map_id, day) if f == "host" else float(base[f])
			influence[map_id][f] = move_toward(cur, target, RECOVERY)
		abundance[map_id] = minf(MAX_ABUNDANCE, abundance_of(map_id) + REFILL)
	var richest := _richest_map()
	for map_id in MapDb.ORDER:
		var b := strength(map_id, "bandits")
		if map_id == richest and float(MapDb.get_map(map_id).presence.get("bandits", 0.0)) > 0.0:
			influence[map_id].bandits = minf(1.0, b + BANDIT_PULL)
	if richest != "" and day % 3 == 0:
		news.append("Bandits are drifting toward %s: there is still plenty to pick over." % MapDb.get_map(richest).name)
	if day == ORDER_ARRIVES:
		influence.dunmere.order = 0.3
		news.append("White surcoats on the north road. The Order of the White Hart has come to Dunmere.")
	if day >= ORDER_ARRIVES:
		influence.dunmere.order = maxf(strength("dunmere", "order"), 0.3)
	return news


func _richest_map() -> String:
	var best := ""
	var best_a := -1.0
	for map_id in MapDb.ORDER:
		if abundance_of(map_id) > best_a:
			best_a = abundance_of(map_id)
			best = map_id
	return best


func to_dict() -> Dictionary:
	return {"influence": influence.duplicate(true), "abundance": abundance.duplicate(), "gangs": gangs.to_dict()}


func load_from(d: Dictionary) -> void:
	setup()
	for map_id in MapDb.ORDER:
		var raw_inf: Dictionary = d.get("influence", {}).get(map_id, {})
		for f in FactionDb.ORDER:
			if raw_inf.has(f):
				influence[map_id][f] = clampf(float(raw_inf[f]), 0.0, 1.0)
		abundance[map_id] = clampf(float(d.get("abundance", {}).get(map_id, 1.0)), MIN_ABUNDANCE, MAX_ABUNDANCE)
	gangs.load_from(d.get("gangs", {}), Dice.new(1))
