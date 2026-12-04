class_name RaidHost
extends RaidPart
## The Duke's Host in a raid (the user, 2026-12-03): it holds the village. It opens with small parties
## of levies and footmen, some holding the places that matter (the smithy, the barn, the mill: never the
## church, which it leaves to the Order and the Sultan's men, nor the Reeve's Hall, kept clear of the
## bandit lord), the rest walking the roads. What it may field is its budget (HostBudget): each party
## costs what its template says, and every party it loses lets it field more. Once what it has standing
## falls below half of that, it sends a fresh wave out of your sight, each party by a way in of its
## own, its parties stronger the more it has lost, and the bandit gangs send theirs in by the other
## ways (RaidGangs). Each party of a wave has its errand: to hold a place, to walk a road, or to go
## after whoever beat one of its parties, search where they were last known to be, and then walk a road.
##   - a party set upon blows its horn, and the nearest party walking a road comes to it
##   - at the end of the raid, those of it who saw you and lived are counted as witnesses, and a way out
##     it held that you left by as a break-through

const HORN_DELAY := Vector2(1.5, 3.0)   # seconds from a man finding one of its dead, or being set upon, to his horn
const HORN_AFTER_FALL := 30.0     # seconds after a party's first man falls that its horn sounds (Throat adds to it)
const HORN_AGAIN := 30.0          # seconds before a party blows its horn again
const HORN_REACH := 70.0          # metres a horn carries to the Host's other parties
const HORN_HEARD_BY_YOU := 1.5    # times HORN_REACH: how far off you hear a horn
const ANSWER_SEARCH := 30.0       # seconds a party that answers a horn searches round it before going back to its road
const OPENING := ["patrol", "patrol", "patrol", "guarding", "guarding"]   # the parties it holds the village with when you come
const HUNTING := "hunting"        # the template it sends after whoever beat one of its parties
const HOLDS := ["smithy", "tithe_barn", "mill", "green"]   # the places it holds, the first first (a map may name its own: "host_holds")
const WAVE_AFTER := Vector2(20.0, 40.0)   # seconds from its strength falling below half to its fresh wave coming in
const WAVE_GAP := 120.0          # seconds at least from one wave to the next
const WAVE_PARTIES := 2           # the most parties of the Host in one wave
const WAVE_GANGS := 3             # and of the gangs, by other ways in, alongside it (the user, 2026-12-03)
const HOLD_REACH := 15.0          # metres round the place it holds that its men keep to (RaidDirector.ground_kept)

var notice: HostNotice = null     # how well it knows you (CampaignDirector); the faction pass will use it
var witness_share := 1.0          # Ghost: those who saw you count for this share of witnesses
var budget := HostBudget.new()
var wave_at := -1.0               # when its fresh wave comes in, once it is short
var last_wave := -INF            # when its last wave came in
var _to_avenge: Array[Dictionary] = []   # {"at": Vector2}: where whoever beat one of its parties was last known
var _beaten := {}                 # band id -> true once counted beaten


## Whether the Host fields its parties by its budget this raid: it is on the map, and this is no arena.
func musters() -> bool:
	return float(d.presence.get(FactionDb.HOST, 0.0)) > 0.0 and not d.sandbox and not _templates().is_empty()


## The parties it holds the village with when you come (OPENING): those holding a place stand at it,
## those walking a road somewhere along it.
func open() -> void:
	budget = HostBudget.new(float(d.raid.map.get("host_budget", HostBudget.START)))
	for id: String in OPENING:
		var b := _party(id)
		if b == null:
			continue
		if id == "guarding":
			_hold_a_place(b)
		else:
			walk_a_road(b)
		b.pos = b.post if b.objective_kind() == GuardObjective.KIND else (b.road[b.road_at] if not b.road.is_empty() else d.dice.pick(d.patrol_points_for(b)))
		d.add(b)


func step() -> void:
	if not musters():
		return
	_send_back_the_weak()
	_count_the_beaten()
	if wave_at >= 0.0:
		if d.raid.elapsed >= wave_at:
			wave_at = -1.0
			last_wave = d.raid.elapsed
			_send_a_wave()
		return
	if d.raid.time_left() > RaidArrivals.STOP and budget.wants_more(standing()):
		wave_at = maxf(d.raid.elapsed + d.dice.range_f(WAVE_AFTER.x, WAVE_AFTER.y), last_wave + WAVE_GAP)


## A party of it with fewer than half its men still up falls back off the map: what it cost is free
## for a fresh one, though it adds nothing to what it may field (the user, 2026-12-03). Nothing else breaks it.
func _send_back_the_weak() -> void:
	for b in _parties():
		if not b.breaking and b.alive_count() * 2 < b.units.size():
			b.breaking = true
			b.engaged = false


## What it has standing in the field, by its parties' cost and the share of each still up.
func standing() -> float:
	var n := 0.0
	for b in _parties():
		if not b.breaking:
			n += HostBudget.standing_worth(b.cost, b.alive_count(), b.units.size())
	return n


## A man of it has fallen: if he was the last of his party, whoever beat it is to be gone after from
## where they were last known (never into the bandit lord's hall).
func on_death(b: Warband, _index: int, by_player: bool, at: Vector2) -> void:
	if b.faction != FactionDb.HOST or b.alive_count() > 0:
		return
	var killer := d.last_killer
	var where := at if by_player or killer == null else killer.pos
	var ground := MapDb.layout(d.raid.map_id)
	if ground:
		where = ground.nearest_walkable(where)   # never a place inside a wall
	if d.bandits.clear_of_lord(where):
		_to_avenge.append({"at": where})


## The raid is over: those of the Host who saw you and live, and whether you broke through a way out it
## held, go into the chronicle (HostNotice reads them).
func closing(exit_id: String, outcome: String) -> void:
	var n := 0
	for b in d.bands:
		if b.faction != FactionDb.HOST:
			continue
		for i in mini(b.saw_you.size(), b.alive.size()):
			if b.saw_you[i] and b.alive[i]:
				n += 1
	n = roundi(n * witness_share / float(d.party_size))   # a bigger party is seen by bigger parties: each counts its share
	if n > 0:
		d.chronicle.append({"kind": "witnesses", "faction": FactionDb.HOST, "n": n})
	if outcome == RaidOutcome.EXTRACTED and str(d.raid.held_exits.get(exit_id, "")) == FactionDb.HOST:
		d.chronicle.append({"kind": "broke_through", "exit": exit_id})


## A party of the Host has seen you: its men are witnesses unless they die.
func saw_you(b: Warband) -> void:
	if b.saw_you.size() != b.units.size():
		b.saw_you.resize(b.units.size())
		b.saw_you.fill(false)
	for i in b.units.size():
		if b.alive[i]:
			b.saw_you[i] = true


## A horn from a party of the Host (set upon, or one that found its dead): the nearest party of it
## walking a road that is not fighting hurries to it and searches round about, then goes back to its
## road. A party holding a place stays at it; nobody comes into the bandit lord's hall.
func horn(band_id: int, at: Vector2) -> void:
	var from := d.band(band_id)
	if from == null:
		return
	var best: Warband = null
	for o in _parties():
		if o == from or o.engaged or o.breaking or o.objective_kind() != RoadPatrolObjective.KIND or o.pos.distance_to(from.pos) > HORN_REACH:
			continue
		if best == null or o.pos.distance_to(at) < best.pos.distance_to(at):
			best = o
	var answered := best != null and d.bandits.clear_of_lord(at)
	d.record.note(d.raid.elapsed, "horn", "%s blow a horn: %s" % [RaidLog.name_of(from), "%s come to it" % RaidLog.name_of(best) if answered else ("nobody comes into the lord's hall" if best else "nobody walking a road is near enough to come")], from.id, at)
	if answered:
		best.hunt_point = at
		best.search_left = ANSWER_SEARCH
		best.send(at, Warband.HURRY)
	if d.near_player(from.pos, HORN_REACH * HORN_HEARD_BY_YOU):
		d.say("A horn, short and angry: the Duke's men are calling for help.", "threat", FactionDb.HOST)


## Its parties on the field.
func _parties() -> Array[Warband]:
	var out: Array[Warband] = []
	for b in d.bands:
		if b.faction == FactionDb.HOST and not b.is_gone() and b.alive_count() > 0:
			out.append(b)
	return out


## Every party of it wiped out lets it field more (HostBudget.beaten), once. One that falls back frees
## its cost (it no longer stands) but adds nothing, even if it is cut down as it goes (the user, 2026-12-03).
func _count_the_beaten() -> void:
	for b in d.bands:
		if b.faction != FactionDb.HOST or b.cost <= 0.0 or _beaten.has(b.id):
			continue
		if b.alive_count() == 0 or b.breaking:
			_beaten[b.id] = true
			if not b.breaking:
				budget.beaten(b.cost)


## A fresh wave out of your sight, each party by a way in of its own (the user, 2026-12-03: they do
## not swarm in from one side): up to what it may field (HostBudget.wave), a hunting
## party first if one of its parties is to be avenged; and the gangs send theirs in by other ways still.
func _send_a_wave() -> void:
	var ways := d.arrivals.quiet_ways_in()
	if ways.is_empty():
		return
	var before := standing()
	var first := HUNTING if not _to_avenge.is_empty() else ""
	var picks := budget.wave(_templates(), standing(), d.dice, first, mini(WAVE_PARTIES, ways.size()))
	var came: Array[String] = []
	var kept_from: Array[Vector2] = []
	for t: Dictionary in picks:
		var b := _party(str(t.id))
		if b == null:
			continue
		var way: Dictionary = ways.pop_front()
		_give_an_errand(b)
		b.pos = way.pos
		d.add(b)
		d.new_bands.append(b)
		came.append("%s by %s" % [t.id, way.name])
		kept_from.append(way.pos)
		d.say("Horns near %s: the Duke sends a party into the village." % Wording.mid(way.name), "threat", FactionDb.HOST)
	d.record.note(d.raid.elapsed, "wave", "The Duke sends a wave: %s (budget %.0f, %.1f standing before it)" % [", ".join(PackedStringArray(came)), budget.most, before], -1, kept_from[0] if not kept_from.is_empty() else Vector2.INF)
	for b in d.live_bands():
		kept_from.append(b.pos)
	d.bandits.send_in_by_the_ways("", kept_from, true, WAVE_GANGS)


## Its errand: a hunting party (or the first of a wave while one of its parties is unavenged) goes
## after whoever beat it; a party sent to patrol walks a road; any other holds a place nobody of it
## holds, or with none left walks a road.
func _give_an_errand(b: Warband) -> void:
	if not _to_avenge.is_empty() and (b.template == HUNTING or b.template not in ["patrol", "guarding"]):
		var a: Dictionary = _to_avenge.pop_front()
		b.adopt("avenge")
		b.hunt_point = a.at
		b.search_left = 0.0
		return
	if b.template != "patrol" and _hold_a_place(b):
		return
	walk_a_road(b)


## A party of a template, at its cost, its "extra" men each as likely as not along.
func _party(template_id: String) -> Warband:
	for t: Dictionary in _templates():
		if t.id != template_id:
			continue
		var units: Array = (t.units as Array).duplicate()
		for u in t.get("extra", []):
			if d.dice.chance(0.5):
				units.append(u)
		var b := Warband.of(FactionDb.HOST, units.filter(func(u: String) -> bool: return d.can_build(u)))
		if b.units.is_empty():
			return null
		b.template = template_id
		b.cost = HostBudget.cost_of(t)
		b.aggression = int(FactionDb.FACTIONS[FactionDb.HOST].aggression)
		b.want = "silver"
		return b
	return null


## It holds a place of the village nobody of it holds yet (HOLDS, or the map's own "host_holds"), out of
## the bandit lord's sight. False if every one is held.
func _hold_a_place(b: Warband) -> bool:
	var held := _parties().map(func(o: Warband) -> String: return o.holds)
	for id: String in d.raid.map.get("host_holds", HOLDS):
		var z := MapDb.zone_in(d.raid.map, id)
		if z.is_empty() or id in held or not d.bandits.clear_of_lord(z.pos):
			continue
		b.adopt("hold_place")
		b.holds = id
		b.post = z.pos
		return true
	return false


## It walks a road of the village, the one fewest of it walk, kept to the stretch out of the bandit
## lord's sight; on a map without roads it patrols the usual way. from_here: it takes the road up at
## the point of it nearest where it stands (an avenging party done searching), not at one at random.
func walk_a_road(b: Warband, from_here := false) -> void:
	b.adopt("walk_road")
	var roads: Array = d.raid.map.get("anchors", {}).get("roads", [])
	var best: Array[Vector2] = []
	var fewest := INF
	for r: Dictionary in roads:
		var clear: Array[Vector2] = []
		for p: Vector2 in r.points:
			if d.bandits.clear_of_lord(p):
				clear.append(p)
		if clear.size() < 2:
			continue
		var walking := _parties().filter(func(o: Warband) -> bool: return not o.road.is_empty() and o.road[0] == clear[0]).size()
		if walking < fewest:
			fewest = walking
			best = clear
	if best.is_empty():
		b.adopt(StrategyBook.PATROL_LINE, StrategyBook.CLOSE)
		return
	b.road = best
	b.road_at = d.dice.range_i(0, best.size() - 1)
	if from_here:
		for i in best.size():
			if best[i].distance_to(b.pos) < best[b.road_at].distance_to(b.pos):
				b.road_at = i
	b.road_step = 1 if d.dice.chance(0.5) else -1


func _templates() -> Array:
	return FactionDb.FACTIONS[FactionDb.HOST].templates.filter(func(t: Dictionary) -> bool: return (t.units as Array).all(func(u: String) -> bool: return d.can_build(u)))
