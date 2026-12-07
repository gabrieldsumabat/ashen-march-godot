class_name RaidHost
extends RaidPart
## The Duke's Host in a raid (the user, 2026-12-03, 2026-12-06 and 2026-12-07): it holds Aldric's
## Hold and keeps the village from being looted, harder the longer the raid goes on.
##   - its garrison keeps the castle (MapDb "castle": the gate, the inner gate, the tower stair) and
##     never leaves it: those men fight whoever comes into the castle, and nobody outside it
##   - its goal is to protect the village from looting (the user, 2026-12-07): it keeps two or three
##     guard parties at the places worth most (GUARDS; MapDb "host_holds", the mayor's house and the
##     toll house first) and two or three patrols on the roads (PATROLS). The raid opens with them
##     out already, so the best of the loot is not yours for the taking
##   - a patrol follows the roads: at the end of the one it walks it takes up a road that meets it
##     there (RoadNet), never into the bandit lord's sight, a bandits' hold or the church the Order
##     and the Sultan fight over. So it meets the bands' parties where they come and go
##   - a patrol that sees bandits at their looting goes to stop it (SEES_LOOTING); the guards stand
##     on what they guard, and whoever comes for it comes to them. Nobody of it is sent against a
##     hold for nothing: its fights are over the loot
##   - what it may field is its budget (HostBudget), which starts fresh each raid and grows on the
##     ten-minute tick (TICK), with each fight its men hear (FIGHT_GROWS) and with every party it
##     loses. On the tick, and once what it has standing falls below half of that, a fresh wave
##     comes down out of the castle gate, its parties stronger the more it may field
##   - it keeps a hierarchy among its parties (HostBudget.rung_open): a party of a rung is bought
##     only while two of the rung below stand in the field
##   - each party of a wave has its errand: to go after whoever beat one of its parties; to go where
##     bandits were last seen or heard; to take a guard's place that stands empty; or to walk the
##     roads
##   - a party set upon blows its horn, and the nearest party walking a road comes to it
##   - a party beaten below half falls back to the castle
##   - at the end of the raid, those of it who saw you and lived are counted as witnesses

const HORN_DELAY := Vector2(1.5, 3.0)   # seconds from a man finding one of its dead, or being set upon, to his horn
const HORN_AFTER_FALL := 30.0     # seconds after a party's first man falls that its horn sounds (Throat adds to it)
const HORN_AGAIN := 30.0          # seconds before a party blows its horn again
const HORN_REACH := 70.0          # metres a horn carries to the Host's other parties
const HORN_HEARD_BY_YOU := 1.5    # times HORN_REACH: how far off you hear a horn
const ANSWER_SEARCH := 30.0       # seconds a party that answers a horn searches round it before going back to its road
const ROAD_PATROL := "patrol"     # the template that walks the roads
const GUARD := "guarding"         # the template that keeps a place
const PATROLS := Vector2i(2, 3)   # the patrols it keeps on the roads, least and most: how many is rolled each raid
const GUARDS := Vector2i(2, 3)    # and the guard parties it keeps at the places worth most
const SEES_LOOTING := 35.0        # metres within which a patrol sees bandits at their looting and goes to stop it
const ROAD_SHY := 10.0            # metres past a bandits' hold or the church that no patrol's road runs
const GARRISON := ["combat", "linemen", "captain_squad"]   # who keeps each of the castle's posts (MapDb "castle" garrison), the gate first
const CASTLE_ROAD := "the castle road"
const HUNTING := "hunting"        # the template it sends after whoever beat one of its parties
const HOLDS := ["smithy", "tithe_barn", "mill", "green"]   # the places it holds, the first first (a map names its own, nearest the castle first: "host_holds")
const WAVE_AFTER := Vector2(20.0, 40.0)   # seconds from its strength falling below half to its fresh wave coming out (the user kept it when the gangs went to two minutes, 2026-12-05)
const WAVE_GAP := 180.0          # seconds at least from one wave to the next (120 until 2026-12-05: the user, waves spaced out more)
const WAVE_PARTIES := 2           # the most parties of the Host in one wave
const HOLD_REACH := 15.0          # metres round the place it holds that its men keep to (RaidDirector.ground_kept)
const TICK := 600.0               # seconds of a raid between rises of its pressure: the tick the holds are paid on
const TICK_GROWS := 6.0           # what each tick adds to what it may field
const FIGHT_GROWS := 1.0          # and each fight its men hear
const FIGHT_HEARD_EVERY := 60.0   # seconds before another fight heard adds to it again
const SIGHTING_FRESH := 180.0     # seconds a sighting of bandits is worth sending a party to

var notice: HostNotice = null     # how well it knows you (CampaignDirector); the faction pass will use it
var witness_share := 1.0          # Ghost: those who saw you count for this share of witnesses
var budget := HostBudget.new()
var wave_at := -1.0               # when its fresh wave comes out, once it is short
var last_wave := -INF            # when its last wave came out
var _to_avenge: Array[Dictionary] = []   # {"at": Vector2}: where whoever beat one of its parties was last known
var _beaten := {}                 # band id -> true once counted beaten
var _ticks := 0                   # how many times the tick has raised its pressure
var _tick_wave := false           # the tick has raised it since its last wave: a wave is due whatever stands
var _fight_heard := -INF          # when a fight heard last raised it
var _bandits_at := Vector2.INF    # where bandits were last seen or heard by its men
var _bandits_seen := -INF         # and when
var patrols_wanted := PATROLS.y   # the patrols it keeps on the roads this raid
var guards_wanted := GUARDS.y     # and the guard parties at the places worth most
var _roads: Array = []            # the roads its patrols follow: each the points of a road clear of the lord, the holds and the church (roads)
var _road_names: Array[String] = []
var _roads_read := false


## Whether the Host fields its parties by its budget this raid: it is on the map, and this is no arena.
func musters() -> bool:
	return float(d.presence.get(FactionDb.HOST, 0.0)) > 0.0 and not d.sandbox and not _templates().is_empty()


## The garrison in the castle, and what is out of it when you come up: its patrols on the roads and
## its guards at the places worth most (the user, 2026-12-07), as many of each as this raid's roll
## and its budget allow, the patrols first (its ladder: two patrols before a guard party).
func open() -> void:
	budget = HostBudget.new(float(d.raid.map.get("host_budget", HostBudget.START)))
	_keep_the_castle()
	patrols_wanted = d.dice.range_i(PATROLS.x, PATROLS.y)
	guards_wanted = d.dice.range_i(GUARDS.x, GUARDS.y)
	var left := budget.most
	for i in patrols_wanted + guards_wanted:
		var b := _party(ROAD_PATROL if i < patrols_wanted else GUARD)
		if b == null or b.cost > left:
			continue
		left -= b.cost
		_from_the_castle(b)
		if b.template == GUARD and _hold_a_place(b):
			b.pos = b.post
		else:
			walk_a_road(b)
			b.pos = b.road[b.road_at] if not b.road.is_empty() else d.dice.pick(d.patrol_points_for(b))
		d.add(b)


## The Duke's castle on this map (MapDb "castle", with "gate_pos", "ward_pos" and "posts"), or {}.
func castle() -> Dictionary:
	return d.raid.map.get("castle", {})


## The castle's ground: {"pos", "radius"}, or {} on a map without one.
func castle_ground() -> Dictionary:
	var z := MapDb.zone_in(d.raid.map, str(castle().get("zone", "")))
	return {} if z.is_empty() else {"pos": z.pos, "radius": float(z.radius)}


## The garrison: a party at each of the castle's posts, which keeps to the castle whatever happens
## outside it. They cost the Duke nothing of what he may field.
func _keep_the_castle() -> void:
	var posts: Array = castle().get("posts", [])
	for i in posts.size():
		var b := _party(GARRISON[mini(i, GARRISON.size() - 1)])
		if b == null:
			continue
		b.cost = 0.0
		b.adopt("hold_place")
		b.holds = str(castle().zone)
		b.post = posts[i]
		b.pos = posts[i]
		b.ground = castle_ground()
		_from_the_castle(b)
		d.add(b)


## A party of his is the castle's: when it leaves, it goes back there.
func _from_the_castle(b: Warband) -> void:
	if castle().is_empty():
		return
	b.home = castle().ward_pos
	b.home_name = "the castle"


func step() -> void:
	if not musters():
		return
	_send_back_the_weak()
	_count_the_beaten()
	_feel_the_pressure()
	_stop_the_looting()
	if wave_at >= 0.0:
		if d.raid.elapsed >= wave_at:
			wave_at = -1.0
			last_wave = d.raid.elapsed
			_tick_wave = false
			_send_a_wave()
		return
	if d.raid.time_left() > RaidArrivals.STOP and (_tick_wave or budget.wants_more(standing())):
		wave_at = maxf(d.raid.elapsed + d.dice.range_f(WAVE_AFTER.x, WAVE_AFTER.y), maxf(last_wave + WAVE_GAP, d.bandits.last_arrival + RaidGangs.WAVE_GRACE))


## What he may field rises on the tick, and with each fight his men hear (once in FIGHT_HEARD_EVERY).
## A fight with bandits in it is where they were last known to be.
func _feel_the_pressure() -> void:
	while d.raid.elapsed >= (_ticks + 1) * TICK:
		_ticks += 1
		_tick_wave = true
		budget.grow(TICK_GROWS)
		d.record.note(d.raid.elapsed, "wave", "The Duke's patience is shorter: he may field %.0f now" % budget.most)
	var heard := false
	for n: Dictionary in d.noises:
		if n.what != "fight" or not _parties().any(func(o: Warband) -> bool: return o.pos.distance_to(n.at) <= RaidDirector.HEARS_FIGHT):
			continue
		heard = true
		if str(n.get("side", "")) == FactionDb.BANDITS:
			_bandits_at = n.at
			_bandits_seen = d.raid.elapsed
	if heard and d.raid.elapsed - _fight_heard >= FIGHT_HEARD_EVERY:
		_fight_heard = d.raid.elapsed
		budget.grow(FIGHT_GROWS)
		d.record.note(d.raid.elapsed, "wave", "The Duke's men hear fighting: he may field %.0f now" % budget.most)


## A party of it with fewer than half its men still up falls back to the castle: what it cost is free
## for a fresh one, though it adds nothing to what it may field (the user, 2026-12-03). Nothing else
## breaks it, and the garrison stands where it is.
func _send_back_the_weak() -> void:
	for b in _parties():
		if not b.breaking and b.ground.is_empty() and b.alive_count() * 2 < b.units.size():
			b.breaking = true
			b.engaged = false


## How many of its parties stand in the field on each rung of its ladder (HostBudget.rung_open):
## rung -> parties. The garrison is not counted, nor a party falling back.
func rungs_standing() -> Dictionary:
	var out := {}
	for b in _parties():
		if b.breaking or not b.ground.is_empty():
			continue
		for t: Dictionary in _templates():
			if t.id == b.template:
				out[HostBudget.rung_of(t)] = int(out.get(HostBudget.rung_of(t), 0)) + 1
	return out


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


## A fresh wave comes down out of the castle gate (the user, 2026-12-06: his patrols come down from
## the castle, not in by the roads): up to what it may field (HostBudget.wave), a hunting party first
## if one of its parties is to be avenged. The gangs send theirs apart from it (RaidGangs.step).
func _send_a_wave() -> void:
	if castle().is_empty():
		return
	var before := standing()
	var first := HUNTING if not _to_avenge.is_empty() else ""
	var picks := budget.wave(_templates(), standing(), d.dice, first, WAVE_PARTIES, rungs_standing())
	var came: Array[String] = []
	for t: Dictionary in picks:
		var b := _party(str(t.id))
		if b == null:
			continue
		b.pos = castle().ward_pos
		_from_the_castle(b)
		_give_an_errand(b)
		d.add(b)
		d.new_bands.append(b)
		came.append("%s (%s)" % [t.id, StrategyBook.STRATEGIES[b.strategy].label])
	if came.is_empty():
		return
	d.say("Horns from the castle: the Duke sends %s down into the village." % ("a party" if came.size() == 1 else "%d parties" % came.size()), "threat", FactionDb.HOST)
	d.record.note(d.raid.elapsed, "wave", "The Duke sends a wave from the castle: %s (budget %.0f, %.1f standing before it)" % [", ".join(PackedStringArray(came)), budget.most, before], -1, castle().gate_pos)


## Its errand. A hunting party (or the first of a wave while one of its parties is unavenged) goes
## after whoever beat it; the next goes to where bandits were last known, if that is fresh; a party
## that is no patrol takes a guard's place that stands empty; any other walks the roads. Nobody is
## sent against a bandits' hold for nothing (the user, 2026-12-07: "the fights should be more
## purposeful": the one party a raid that went was cut down at the gate).
func _give_an_errand(b: Warband) -> void:
	if not _to_avenge.is_empty() and (b.template == HUNTING or b.template not in [ROAD_PATROL, GUARD]):
		var a: Dictionary = _to_avenge.pop_front()
		_send_after(b, a.at)
		return
	if d.raid.elapsed - _bandits_seen <= SIGHTING_FRESH and d.bandits.clear_of_lord(_bandits_at):
		_bandits_seen = -INF
		_send_after(b, _bandits_at)
		return
	if b.template != ROAD_PATROL and guards() < guards_wanted and _hold_a_place(b):
		return
	walk_a_road(b)


func _send_after(b: Warband, at: Vector2) -> void:
	b.adopt("avenge")
	b.hunt_point = at
	b.search_left = 0.0


## How many of its parties keep a place out of the castle now.
func guards() -> int:
	return _parties().filter(func(o: Warband) -> bool: return o.holds != "" and o.ground.is_empty() and not o.breaking).size()


## How many of its parties walk the roads now.
func patrols() -> int:
	return _parties().filter(func(o: Warband) -> bool: return o.objective_kind() == RoadPatrolObjective.KIND and not o.breaking).size()


## A patrol of his that sees a band's party at its looting goes to stop it: the nearest patrol within
## SEES_LOOTING hurries there, searches round it a while if they are gone, and takes up its road
## again. The guards stay on what they guard.
func _stop_the_looting() -> void:
	for looters in d.bands:
		if looters.faction != FactionDb.BANDITS or looters.is_gone() or looters.objective_kind() != LootObjective.KIND or looters.work <= 0.0:
			continue
		if not d.bandits.clear_of_lord(looters.pos):
			continue
		var nearest: Warband = null
		for o in _parties():
			if o.engaged or o.breaking or o.search_left > 0.0 or o.objective_kind() != RoadPatrolObjective.KIND or o.pos.distance_to(looters.pos) > SEES_LOOTING:
				continue
			if nearest == null or o.pos.distance_to(looters.pos) < nearest.pos.distance_to(looters.pos):
				nearest = o
		if nearest == null:
			continue
		nearest.hunt_point = looters.pos
		nearest.search_left = ANSWER_SEARCH
		nearest.send(looters.pos, Warband.HURRY)
		_bandits_at = looters.pos
		_bandits_seen = d.raid.elapsed
		d.record.note(d.raid.elapsed, "errand", "%s see %s at their looting and go to stop it" % [RaidLog.name_of(nearest), RaidLog.name_of(looters)], nearest.id, looters.pos)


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


## It walks the roads: it takes up the road fewest of its parties walk (the longest of those; or the
## road asked for by name), at a point of it at random, and follows the roads on from there
## (take_the_next_road). On a map without roads it patrols the usual way. from_here: it takes the
## road up at the point of it nearest where it stands (an avenging party done searching), not at one
## at random.
func walk_a_road(b: Warband, from_here := false, named := "") -> void:
	b.adopt("walk_road")
	var all := roads()
	var best := -1
	for i in all.size():
		if named != "" and _road_names[i] != named:
			continue
		if best < 0 or _walking(all[i]) < _walking(all[best]) or (_walking(all[i]) == _walking(all[best]) and RoadNet.length(all[i]) > RoadNet.length(all[best])):
			best = i
	if best < 0:
		b.adopt(StrategyBook.PATROL_LINE, StrategyBook.CLOSE)
		return
	b.road = all[best]
	b.road_at = d.dice.range_i(0, b.road.size() - 1)
	if from_here:
		for i in b.road.size():
			if b.road[i].distance_to(b.pos) < b.road[b.road_at].distance_to(b.pos):
				b.road_at = i
	b.road_step = 1 if d.dice.chance(0.5) else -1


## A patrol come to the end of its road takes up a road that meets it there, the one fewest of its
## parties walk (any of those), and goes on along it. False where no road meets it: it turns back.
func take_the_next_road(b: Warband) -> bool:
	var all := roads()
	var ways := RoadNet.onward(all, all.find(b.road), b.road[b.road_at])
	if ways.is_empty():
		return false
	var fewest := INF
	for w in ways:
		fewest = minf(fewest, float(_walking(all[int(w.road)])))
	var way: Dictionary = d.dice.pick(ways.filter(func(w: Dictionary) -> bool: return float(_walking(all[int(w.road)])) <= fewest))
	b.road = all[int(way.road)]
	b.road_at = int(way.at)
	b.road_step = int(way.step)
	return true


## The roads its patrols follow: each of the map's roads as the stretch of it clear of the bandit
## lord's sight, of every bandits' hold and of the church the Order and the Sultan fight over.
func roads() -> Array:
	if _roads_read:
		return _roads
	_roads_read = true
	for r: Dictionary in d.raid.map.get("anchors", {}).get("roads", []):
		var clear: Array[Vector2] = []
		for p: Vector2 in r.points:
			if _a_patrol_may_walk(p):
				clear.append(p)
		if clear.size() >= 2:
			_roads.append(clear)
			_road_names.append(str(r.get("name", "")))
	return _roads


func _a_patrol_may_walk(p: Vector2) -> bool:
	if not d.bandits.clear_of_lord(p):
		return false
	for hold: Dictionary in d.raid.map.get("holds", []):
		if p.distance_to(MapDb.zone_in(d.raid.map, str(hold.id)).get("pos", hold.pos)) <= float(hold.radius) + ROAD_SHY:
			return false
	var church := MapDb.church_zone_in(d.raid.map)
	return church.is_empty() or p.distance_to(church.pos) > float(church.get("radius", 8.0)) + ROAD_SHY


## How many of its parties walk a road.
func _walking(road: Array) -> int:
	return _parties().filter(func(o: Warband) -> bool: return o.road == road).size()


func _templates() -> Array:
	return FactionDb.FACTIONS[FactionDb.HOST].templates.filter(func(t: Dictionary) -> bool: return (t.units as Array).all(func(u: String) -> bool: return d.can_build(u)))
