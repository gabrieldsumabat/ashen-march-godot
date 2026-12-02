class_name RaidHost
extends RaidPart
## The Duke's Host in a raid, by how well it knows you (HostNotice):
##   - watched, it holds ways out against you
##   - it shares what it learns of you by horns and runners: a party blows its horn half a minute after
##     its first man falls (if any of it still stands), and one that finds its dead no sooner
##   - hunted (once you have broken through a way out it held), a hunting party comes in after you
##     partway through each raid, stronger every time you get away from it; at the last stage, a
##     named captain with his party too. Both track you (TrackObjective): to the last place it knew
##     you were, then by its huntsmen along your trail
##   - at the end of the raid, those of it who saw you and lived are counted as witnesses, and a way
##     out it held that you left by as a break-through

const HORN_DELAY := Vector2(1.5, 3.0)   # seconds from a man finding one of its dead to his horn, at the soonest
const HORN_AFTER_FALL := 30.0     # seconds after a party's first man falls that its horn sounds (Throat adds to it)
const HORN_AGAIN := 30.0          # seconds before a party blows its horn again
const HORN_REACH := 70.0          # metres a horn carries to the Host's other parties
const HORN_HEARD_BY_YOU := 1.5     # times HORN_REACH: how far off you hear a horn
const WAYS_LEFT_OPEN := 2         # of its ways out: the road you came in by and one more
const RUNNER_AFTER := 40.0        # seconds before a runner takes word to all of them
const HUNT_AT := Vector2(0.15, 0.35)
const CAPTAIN_AT := Vector2(0.3, 0.55)
const TRAIL_EVERY := 2.0
const TRAIL_FOR := 60.0            # seconds your trail stays fresh, twice that while you bleed

var notice: HostNotice = null     # how well it knows you (CampaignDirector); null: not at all
var witness_share := 1.0          # Ghost: those who saw you count for this share of witnesses
var last_known := Vector2.INF     # where it last knew you were (its horns and runners)
var bleeding := false             # you bleed: your trail lasts longer (the raid sets it)
var trail: Array[Dictionary] = [] # {"at": Vector2, "t": raid seconds}: where you have been (its huntsmen follow it)
var hunt_at := -1.0               # when its hunting party comes in after you
var captain_at := -1.0            # when its captain comes for you
var _runners: Array[Dictionary] = []   # {"band": id, "at": Vector2, "t": seconds}: word on its way
var _trail_t := 0.0


func setup() -> void:
	if notice:
		_watch_ways_out()
		if notice.hunts():
			hunt_at = d.raid.duration * d.dice.range_f(HUNT_AT.x, HUNT_AT.y)
		if notice.captain_comes():
			captain_at = d.raid.duration * d.dice.range_f(CAPTAIN_AT.x, CAPTAIN_AT.y)
	if d.raid.event == "hunt":
		_send_sweep()


func step() -> void:
	_run_runners()
	_run_hunters()


func on_death(b: Warband, index: int, by_player: bool, _at: Vector2) -> void:
	if b.rank_of(index) == LeaderRank.CAPTAIN:
		d.say("%s is down." % b.title if not by_player else "%s is dead at your hand. The Host will hear of it." % b.title, "good", FactionDb.HOST)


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


## How well it knows you, for its men's kit (UnitKits.host_kit): HostNotice.stage_index, 0 not at all.
func kit_stage() -> int:
	return notice.stage_index() if notice else 0


## Whether it sends a party of this kind (FactionDb "templates"): each waits on how well it knows
## you (its "notice" stage); a levy or two it always sends.
func sends(template: Dictionary) -> bool:
	var needs := str(template.get("notice", "unknown"))
	return needs == "unknown" or (notice != null and notice.at_least(needs))


## A hunting party sweeping the map from end to end (the day's event "hunt").
func _send_sweep() -> void:
	var b := d.make_band(FactionDb.HOST)
	if b == null:
		return
	b.adopt(StrategyBook.MANHUNT)
	var far := d.patrol_points()
	b.pos = far[0]
	b.hunt_point = far[far.size() - 1]
	d.add(b)
	d.say("A hunting party of the Duke's Host is sweeping the village from end to end.", "threat", FactionDb.HOST)


## Watched: Host squads hold ways out against you, never all of them (the road you came in by and one
## more stay open).
func _watch_ways_out() -> void:
	var most := maxi(0, d.raid.map.get("exits", []).size() - WAYS_LEFT_OPEN)
	var held := d.bands.filter(func(b: Warband) -> bool: return b.gate != "").size()
	for i in mini(notice.gates_held(), most - held):
		var b := d.make_band(FactionDb.HOST)
		if b == null:
			continue
		b.adopt(StrategyBook.HOLD_GATE)
		b.gate = d.free_gate(b)
		if b.gate == "":
			return
		b.post = d.gate_post(b.gate)
		b.pos = b.post
		d.add(b)


## A party of the Host has seen you: its men are witnesses unless they die.
func saw_you(b: Warband) -> void:
	if b.saw_you.size() != b.units.size():
		b.saw_you.resize(b.units.size())
		b.saw_you.fill(false)
	for i in b.units.size():
		if b.alive[i]:
			b.saw_you[i] = true


## A horn from a man of the Host who saw you (or found one of its dead): every party of it in earshot
## that is not fighting hurries to where you were, and a runner takes word to the rest later.
func horn(band_id: int, at: Vector2) -> void:
	var from := d.band(band_id)
	if from == null:
		return
	last_known = at
	for o in d.bands:
		if o != from and o.faction == FactionDb.HOST and not o.is_gone() and o.pos.distance_to(from.pos) <= HORN_REACH:
			_send_after_you(o, at)
	_runners.append({"band": band_id, "at": at, "t": RUNNER_AFTER})
	if d.near_player(from.pos, HORN_REACH * HORN_HEARD_BY_YOU):
		d.say("A horn, short and angry: the Host knows you are here.", "threat", FactionDb.HOST)


func _run_runners() -> void:
	for r: Dictionary in _runners.duplicate():
		r.t = float(r.t) - RaidDirector.STEP
		if float(r.t) > 0.0:
			continue
		_runners.erase(r)
		var from := d.band(int(r.band))
		if from == null or from.alive_count() == 0:
			continue   # nobody left to carry word
		for o in d.bands:
			if o.faction == FactionDb.HOST and not o.is_gone():
				_send_after_you(o, r.at)
		d.say("A rider goes off at a gallop toward the Host's camp. Word of you is out.", "threat", FactionDb.HOST)


## Sends a party of the Host to where you were, unless it is fighting or holds a post it must not leave.
func _send_after_you(o: Warband, at: Vector2) -> void:
	if o.engaged or o.breaking or o.objective_kind() in [HoldGateObjective.KIND, StripObjective.KIND] or o.in_hall:
		return
	if o.objective_kind() in [TrackObjective.KIND]:
		o.hunt_point = at
		return
	o.send_hunting(at)


func _run_hunters() -> void:
	lay_trail()
	if hunt_at >= 0.0 and d.raid.elapsed >= hunt_at:
		hunt_at = -1.0
		_send_hunters(notice.hunt_units(), "")
		d.say("Hounds giving tongue on the road: a hunting party of the Host has your scent.", "threat", FactionDb.HOST)
	if captain_at >= 0.0 and d.raid.elapsed >= captain_at:
		captain_at = -1.0
		var c := notice.current_captain(d.dice)
		var b := _send_hunters(notice.captain_units(), str(c.name))
		if b:
			d.say("A banner on the road: %s has come for you, with %d men." % [c.name, b.units.size() - 1], "threat", FactionDb.HOST)


## A party of the Host come in by a road to track you. title: a captain's name ("" for none).
func _send_hunters(units: Array[String], title: String) -> Warband:
	var way := d.quiet_way_in()
	if way.is_empty():
		return null
	var b := Warband.of(FactionDb.HOST, units.filter(func(u: String) -> bool: return d.can_build(u)))
	if b.units.is_empty():
		return null
	b.adopt(StrategyBook.MANHUNT)
	b.set_objective(TrackObjective.KIND)
	b.aggression = Aggression.SAVAGE
	b.morale = 0.0
	b.pos = way.pos
	b.hunt_point = last_known if last_known != Vector2.INF else Vector2.ZERO
	if title != "":
		b.title = title
		b.leader_rank = LeaderRank.CAPTAIN
		b.tactic = StrategyBook.LINE
	b.want = "silver"
	d.add(b)
	d.new_bands.append(b)
	if not d.chronicle.any(func(e: Dictionary) -> bool: return e.kind == "hunted"):
		d.chronicle.append({"kind": "hunted"})
	return b


## Where you have been, every few seconds, kept while it is fresh (longer while you bleed).
func lay_trail() -> void:
	_trail_t -= RaidDirector.STEP
	if _trail_t <= 0.0 and not d.players.is_empty():
		_trail_t = TRAIL_EVERY
		trail.append({"at": d.players[0], "t": d.raid.elapsed})
	var keep := TRAIL_FOR * (2.0 if bleeding else 1.0)
	trail = trail.filter(func(p: Dictionary) -> bool: return d.raid.elapsed - float(p.t) <= keep)


## The freshest point of your trail within reach of a place, or Vector2.INF if it crosses none.
func fresh_trail_near(at: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	var best_t := -INF
	for p: Dictionary in trail:
		if (p.at as Vector2).distance_to(at) <= reach and float(p.t) > best_t:
			best_t = float(p.t)
			best = p.at
	return best
