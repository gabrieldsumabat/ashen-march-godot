class_name RaidHost
extends RaidPart
## The Duke's Host in a raid (the user, 2026-12-03, 2026-12-06 and 2026-12-07): it holds Aldric's
## Hold and presses down on the land below it, harder the longer the raid goes on.
##   - its garrison keeps the castle (MapDb "castle": the gate, the inner gate, the tower stair) and
##     never leaves it: those men fight whoever comes into the castle, and nobody outside it
##   - the raid opens with its patrols already out, guarding the loot: all that its budget buys at
##     the start (HostBudget.START), one on the castle road and each of the rest holding one of the
##     places nearest the castle (MapDb "host_holds"), so the best of the loot is not yours for the
##     taking
##   - what it may field is its budget (HostBudget), which starts fresh each raid and grows on the
##     ten-minute tick (TICK), with each fight its men hear (FIGHT_GROWS) and with every party it
##     loses. On the tick, and once what it has standing falls below half of that, a fresh wave
##     comes down out of the castle gate, its parties stronger the more it may field
##   - it keeps a hierarchy among its parties (HostBudget.rung_open): a party of a rung is bought
##     only while two of the rung below stand in the field
##   - each party of a wave has its errand: to go where bandits were last seen or heard, or after
##     whoever beat one of its parties; to hold one of the places nearest the castle; to walk a
##     road; or, once the pressure is up (HOLDS_FROM), to go out to a bandits' hold and fall on it
##   - a party set upon blows its horn, and the nearest party walking a road comes to it
##   - a party beaten below half falls back to the castle
##   - at the end of the raid, those of it who saw you and lived are counted as witnesses

const HORN_DELAY := Vector2(1.5, 3.0)   # seconds from a man finding one of its dead, or being set upon, to his horn
const HORN_AFTER_FALL := 30.0     # seconds after a party's first man falls that its horn sounds (Throat adds to it)
const HORN_AGAIN := 30.0          # seconds before a party blows its horn again
const HORN_REACH := 70.0          # metres a horn carries to the Host's other parties
const HORN_HEARD_BY_YOU := 1.5    # times HORN_REACH: how far off you hear a horn
const ANSWER_SEARCH := 30.0       # seconds a party that answers a horn searches round it before going back to its road
const ROAD_PATROL := "patrol"     # the template that walks a road; the first of them out at the start walks the castle road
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
const HOLDS_FROM := 22.0          # once it may field this much (the first tick), every HOLD_TURN-th party with no other errand goes out to a bandits' hold
const HOLD_TURN := 3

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
var _errands := 0                 # the parties sent with no errand but to hold, walk or go to a hold
var _hold_next := 0               # which hold the next party sent to one goes to


## Whether the Host fields its parties by its budget this raid: it is on the map, and this is no arena.
func musters() -> bool:
	return float(d.presence.get(FactionDb.HOST, 0.0)) > 0.0 and not d.sandbox and not _templates().is_empty()


## The garrison in the castle, and what is out of it when you come up: all its budget buys by its
## ladder (HostBudget.wave), the first patrol on the castle road and every other party at one of
## the loot places nearest the castle, holding it (the user, 2026-12-07: so the loot is not
## uncontested).
func open() -> void:
	budget = HostBudget.new(float(d.raid.map.get("host_budget", HostBudget.START)))
	_keep_the_castle()
	var on_the_road := false
	for t: Dictionary in budget.wave(_templates(), 0.0, d.dice):
		var b := _party(str(t.id))
		if b == null:
			continue
		_from_the_castle(b)
		if b.template == ROAD_PATROL and not on_the_road:
			on_the_road = true
			walk_a_road(b, false, CASTLE_ROAD)
			b.pos = b.road[b.road_at] if not b.road.is_empty() else d.dice.pick(d.patrol_points_for(b))
		elif _hold_a_place(b):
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


## Its errand (the user, 2026-12-06: to wherever bandits were last seen or heard, then the loot
## places nearest the castle, then out toward the holds). A hunting party (or the first of a wave
## while one of its parties is unavenged) goes after whoever beat it; the next goes to where bandits
## were last known, if that is fresh; once the pressure is up, every HOLD_TURN-th party goes out to
## a bandits' hold; a party sent to patrol walks a road; any other holds a place nobody of it holds,
## or with none left walks a road.
func _give_an_errand(b: Warband) -> void:
	if not _to_avenge.is_empty() and (b.template == HUNTING or b.template not in ["patrol", "guarding"]):
		var a: Dictionary = _to_avenge.pop_front()
		_send_after(b, a.at)
		return
	if d.raid.elapsed - _bandits_seen <= SIGHTING_FRESH and d.bandits.clear_of_lord(_bandits_at):
		_bandits_seen = -INF
		_send_after(b, _bandits_at)
		return
	_errands += 1
	if budget.most >= HOLDS_FROM and _errands % HOLD_TURN == 0 and _go_to_a_hold(b):
		return
	if b.template != ROAD_PATROL and _hold_a_place(b):
		return
	walk_a_road(b)


func _send_after(b: Warband, at: Vector2) -> void:
	b.adopt("avenge")
	b.hunt_point = at
	b.search_left = 0.0


## It goes out to a bandits' hold, the one nearest the castle first and each in its turn, and falls
## on whoever keeps it. False on a map with no holds.
func _go_to_a_hold(b: Warband) -> bool:
	var holds: Array = (d.raid.map.get("holds", []) as Array).duplicate()
	if holds.is_empty():
		return false
	var gate: Vector2 = castle().gate_pos
	holds.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return gate.distance_to(p.pos) < gate.distance_to(q.pos))
	var hold: Dictionary = holds[_hold_next % holds.size()]
	_hold_next += 1
	_send_after(b, hold.get("house", hold.pos))   # to its leader's door: he fights nobody outside his house
	d.record.note(d.raid.elapsed, "errand", "A party of the Duke's is sent against %s" % str(hold.name), -1, hold.pos)
	return true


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


## It walks a road, the one fewest of it walk (or the road asked for by name), kept to the stretch out
## of the bandit lord's sight; on a map without roads it patrols the usual way. from_here: it takes the
## road up at the point of it nearest where it stands (an avenging party done searching, a wave come
## out of the castle), not at one at random.
func walk_a_road(b: Warband, from_here := false, named := "") -> void:
	b.adopt("walk_road")
	var roads: Array = d.raid.map.get("anchors", {}).get("roads", [])
	var best: Array[Vector2] = []
	var fewest := INF
	for r: Dictionary in roads:
		if named != "" and str(r.get("name", "")) != named:
			continue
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
