class_name RaidArrivals
extends DirectorAide
## Parties that come in by the roads while the raid runs: the regular arrivals, reinforcements for a
## guest who drops in, and some days a notable.

const FIRST := [80.0, 140.0]
const GAP := [110.0, 190.0]
const GAP_SHORTENING := 0.25          # by the end of the raid the gaps are this much shorter
const CROWDED_FROM := 9               # live parties; above this, arrivals slow down
const CROWDED_SLOWDOWN := 1.6
const STOP := 100.0                   # no new parties in the last 100 s
const CLEAR := 45.0                   # new parties come in by a way that is this far from players
const NOTABLE_CHANCE := 0.5
const NOTABLE_AT := [0.25, 0.6]       # of the raid's length

var next_in := 0.0
var _reinforce_at := -1.0           # a guest dropped in: when their reinforcements come (raid seconds)
var _notable_at := -1.0


## Draws when the first party comes and whether a notable does. Called once, as the director is built.
func begin() -> void:
	next_in = d.dice.range_f(FIRST[0], FIRST[1])
	if d.dice.chance(NOTABLE_CHANCE):
		_notable_at = d.raid.duration * d.dice.range_f(NOTABLE_AT[0], NOTABLE_AT[1])


## A guest dropped in: a party of reinforcements comes shortly (PartyScale), if there is time.
func expect_reinforcements() -> void:
	if d.raid.time_left() > STOP:
		_reinforce_at = d.raid.elapsed + d.dice.range_f(PartyScale.REINFORCE_AFTER.x, PartyScale.REINFORCE_AFTER.y)


func step() -> void:
	if d.raid.time_left() < STOP:
		return
	if _reinforce_at >= 0.0 and d.raid.elapsed >= _reinforce_at:
		_reinforce_at = -1.0
		var more := d.roller.roll_band(true)
		if more:
			_arrive(more, "")
	next_in -= RaidDirector.STEP
	if next_in <= 0.0:
		var progress := d.raid.elapsed / maxf(1.0, d.raid.duration)
		var live := d.bands.filter(func(x: Warband) -> bool: return not x.is_gone()).size()
		next_in = d.dice.range_f(GAP[0], GAP[1]) * (1.0 - GAP_SHORTENING * progress) * (CROWDED_SLOWDOWN if live > CROWDED_FROM else 1.0)
		var b := d.roller.roll_band(true)
		if b:
			_arrive(b, "")
	if _notable_at >= 0.0 and d.raid.elapsed >= _notable_at:
		_notable_at = -1.0
		_arrive_notable()


## A way in clear of every player: one of the map's starts or exits.
func quiet_way_in() -> Dictionary:
	var ways := []
	for list_name in ["starts", "exits"]:
		for e in d.raid.map.get(list_name, []):
			if not d.near_player(e.pos, CLEAR):
				ways.append({"pos": e.pos, "name": e.name})
	return d.dice.pick(ways) if not ways.is_empty() else {}


func _arrive(b: Warband, announcement: String) -> void:
	var way := quiet_way_in()
	if way.is_empty():
		return
	b.pos = way.pos
	if b.objective_kind() == "guard":
		b.follow("patrol_line", "line", "patrol")
	b.aggression = maxi(b.aggression, 2 if b.faction != "bandits" else 1)
	d.add(b)
	d.new_bands.append(b)
	if announcement == "":
		if d.bandits.hunts_you(b):
			announcement = "Voices near %s: %s are up here, and they are looking for you." % [Wording.mid(way.name), b.called()]
		elif b.objective_kind() == "loot":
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


func _arrive_notable() -> void:
	var options := FactionDb.NOTABLES.filter(func(n: Dictionary) -> bool:
		return float(d.presence.get(n.faction, 0.0)) > 0.0 and d.can_build(n.unit))
	var n: Dictionary = d.dice.pick(options) if not options.is_empty() else {}
	if n.is_empty():
		return
	var b := Warband.of(n.faction, [n.unit] + n.with)
	b.title = n.name
	b.hp_mult = float(n.get("hp_mult", 1.0))
	b.aggression = 3
	b.follow("manhunt", "flank", "hunt")
	b.hunt_point = d.players[0] if not d.players.is_empty() else d.hub()
	var band_no := d.roller.new_band_no()
	b.band_no = band_no if b.faction == "bandits" else -1
	_arrive(b, n.say)
