class_name RaidArrivals
extends DirectorAide
## Parties that come in by the roads while the raid runs: the regular arrivals where the Duke does
## not muster, reinforcements for a guest who drops in, and the church's sides (RaidChurch). The
## bandits' parties set out from their holds (RaidGangs) and the Duke's from his castle (RaidHost).

const FIRST := [80.0, 140.0]
const GAP := [110.0, 190.0]
const GAP_SHORTENING := 0.25          # by the end of the raid the gaps are this much shorter
const CROWDED_FROM := 9               # live parties; above this, arrivals slow down
const CROWDED_SLOWDOWN := 1.6
const STOP := 100.0                   # no new parties in the last 100 s
const CLEAR := 45.0                   # new parties come in by a way that is this far from players
const BUSY_ROAD := 20.0               # nobody comes in by a road with a party this near it already
const ROADS := ["road", "boss_road", "dusk"]   # the exits a party comes in by (MapDb "rule"): the roads, the Old Road and the Drovers' Gate (the user, 2026-12-04); never the ferry, a tunnel or the mill race

var next_in := 0.0
var _reinforce_at := -1.0           # a guest dropped in: when their reinforcements come (raid seconds)


## Draws when the first party comes. Called once, as the director is built.
func begin() -> void:
	next_in = d.dice.range_f(FIRST[0], FIRST[1])


## A guest dropped in: a party of reinforcements comes shortly (PartyScale), if there is time.
func expect_reinforcements() -> void:
	if d.raid.time_left() > STOP:
		_reinforce_at = d.raid.elapsed + d.dice.range_f(PartyScale.REINFORCE_AFTER.x, PartyScale.REINFORCE_AFTER.y)


func step() -> void:
	if d.sandbox:
		return   # in the arena nobody comes in but whom you call up
	if d.raid.time_left() < STOP:
		return
	if _reinforce_at >= 0.0 and d.raid.elapsed >= _reinforce_at:
		_reinforce_at = -1.0
		var more := d.roller.roll_band(true)
		if more:
			_arrive(more, "")
	if d.host.musters():
		return   # the Duke's waves bring the gangs' parties in with them (RaidHost)
	next_in -= RaidDirector.STEP
	if next_in <= 0.0:
		var progress := d.raid.elapsed / maxf(1.0, d.raid.duration)
		var live := d.bands.filter(func(x: Warband) -> bool: return not x.is_gone()).size()
		next_in = d.dice.range_f(GAP[0], GAP[1]) * (1.0 - GAP_SHORTENING * progress) * (CROWDED_SLOWDOWN if live > CROWDED_FROM else 1.0)
		var b := d.roller.roll_band(true)
		if b:
			_arrive(b, "")


## A way in clear of every player: one of the map's roads.
func quiet_way_in() -> Dictionary:
	var ways := quiet_ways_in()
	return ways[0] if not ways.is_empty() else {}


## The road the church's sides come in by (MapDb "church_road"), or any quiet one.
func church_way_in() -> Dictionary:
	for e in roads_in():
		if str(e.id) == str(d.raid.map.get("church_road", "")):
			return {"pos": e.pos, "name": e.name}
	return quiet_way_in()


## Every road in clear of every player and of every party, each once, in no order ({"pos", "name"}).
func quiet_ways_in() -> Array:
	var ways := []
	for e in roads_in():
		if not d.near_player(e.pos, CLEAR) and road_free(e.pos):
			ways.append({"pos": e.pos, "name": e.name})
	return d.dice.shuffled(ways)


## The roads into the map, each once: where its roads leave it (MapDb "roads_in"); on a map that
## names none, where the players start and the ways out that are roads (ROADS). Never your cellar.
func roads_in() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if d.raid.map.has("roads_in"):
		out.assign(d.raid.map.roads_in)
		return out
	var seen := {}
	for e: Dictionary in d.raid.map.get("starts", []):
		seen[e.id] = true
		out.append(e)
	for e: Dictionary in d.raid.map.get("exits", []):
		if not seen.has(e.id) and str(e.get("rule", "")) in ROADS:
			seen[e.id] = true
			out.append(e)
	return out


## Whether no party stands within BUSY_ROAD of a road in, nor is making for it on its way out: nobody
## comes in on top of a party getting away (the user, 2026-12-04).
func road_free(at: Vector2) -> bool:
	return not d.live_bands().any(func(b: Warband) -> bool: return b.pos.distance_to(at) < BUSY_ROAD or _leaving_by(b, at))


func _leaving_by(b: Warband, at: Vector2) -> bool:
	return b.objective_kind() == LeaveObjective.KIND and b.has_dest and b.dest.distance_to(at) < BUSY_ROAD


func _arrive(b: Warband, announcement: String) -> void:
	var way := quiet_way_in()
	if way.is_empty():
		return
	b.pos = way.pos
	if b.objective_kind() == GuardObjective.KIND:
		b.adopt(StrategyBook.PATROL_LINE)
	b.aggression = maxi(b.aggression, Aggression.BOLD if b.faction != FactionDb.BANDITS else Aggression.WARY)
	d.add(b)
	d.new_bands.append(b)
	if announcement == "":
		if d.bandits.hunts_you(b):
			announcement = "Voices near %s: %s are up here, and they are looking for you." % [Wording.mid(way.name), b.called()]
		elif b.objective_kind() == LootObjective.KIND:
			announcement = "Voices near %s: %s have come up, looking for %s%s." % [Wording.mid(way.name), b.called(), FactionDb.seeking(b.want), _making_for(b.want)]
		else:
			announcement = "A horn near %s: more of %s are coming in." % [Wording.mid(way.name), b.called()]
	d.say(announcement, "threat", b.faction)


## Where a party that came for this will go first, for the news: ", making for the smithy"; "" if
## this map has no such place.
func _making_for(want: String) -> String:
	for place: String in FactionDb.places_for(want):
		for c: RaidContainer in d.raid.containers.values():
			if c.place == place:
				return ", making for " + str(LootTables.PLACES[place].name)
	return ""
