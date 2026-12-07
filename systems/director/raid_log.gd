class_name RaidLog
extends RefCounted
## What happened in a raid, for reading after it (the user, 2026-12-03): what the director told,
## each party as it came, changed its errand, fought, broke, lost men and left, and every few seconds
## where each party's men and the players stood. The raid scene writes it out with a map to play it
## back on (RaidLogFile).

const FRAME_EVERY := 2.0        # seconds between the frames of where everyone stands
const LULL := 10.0              # seconds out of blows before a party's fight counts as over
const ERRANDS := {"guard": "hold a post", "road_patrol": "walk a road", "avenge": "hunt whoever beat one of the Duke's parties",
	"patrol": "patrol", "loot": "loot", "prowl": "prowl", "strip": "strip the dead", "leave": "leave", "assault": "take the church",
	"gate": "hold a way out", "hunt": "hunt you", "feud": "go after a rival gang"}

var events: Array[Dictionary] = []   # {t, kind, text, band (id or -1), at ([x, y] or null)}
var bands := {}                       # id -> {faction, template, called, units}
var frames: Array[Dictionary] = []   # {t, players: [[x, y]], bands: {id: {men: [[x, y]], obj, engaged, breaking}}}
var _was := {}                        # id -> {obj, engaged, breaking, alive, gone}: as last looked at
var _next_frame := 0.0


## Something worth putting in the timeline. band: the party it is about, or -1; at: where, or INF.
func note(t: float, kind: String, text: String, band := -1, at := Vector2.INF) -> void:
	events.append({"t": snappedf(t, 0.1), "kind": kind, "text": text, "band": band, "at": null if at == Vector2.INF else _xy(at)})


## Each second: notes each party that has come, taken up a new errand, come to blows or out of
## them, broken or left since it was last looked at.
func watch(t: float, list: Array[Warband]) -> void:
	for b in list:
		var now := {"obj": b.objective_kind(), "breaking": b.breaking, "gone": b.is_gone(), "fighting": false, "calm_since": -LULL}
		if not _was.has(b.id):
			bands[b.id] = {"faction": b.faction, "template": b.template, "called": name_of(b), "units": b.units.duplicate()}
			note(t, "arrived", "%s (%s) %s, to %s" % [name_of(b), _men(b.alive_count()), "are here" if t < 1.0 else "come in", _errand(b)], b.id, b.pos)
			_was[b.id] = now
			continue
		var was: Dictionary = _was[b.id]
		if was.gone:
			continue
		if now.gone:
			note(t, "left", "%s leave the map with %s%s" % [name_of(b), _men(b.alive_count()), ", broken" if b.breaking else ""] if b.alive_count() > 0 else "%s are all dead" % name_of(b), b.id, b.pos)
		elif now.breaking and not was.breaking:
			note(t, "broke", "%s break and run, %d of %d up" % [name_of(b), b.alive_count(), b.units.size()], b.id, b.pos)
		elif now.obj != was.obj:
			note(t, "errand", "%s now %s" % [name_of(b), _errand(b)], b.id, b.pos)
		now.fighting = was.fighting
		now.calm_since = was.calm_since
		if b.engaged:
			now.calm_since = INF
			if not was.fighting and not now.gone:
				now.fighting = true
				note(t, "fight", "%s come to blows" % name_of(b), b.id, b.pos)
		else:
			now.calm_since = minf(was.calm_since, t)
			if was.fighting and (t - now.calm_since >= LULL or now.gone):
				now.fighting = false
				note(t, "calm", "%s are out of the fight, %s up" % [name_of(b), _men(b.alive_count())], b.id, b.pos)
		_was[b.id] = now


## Whether a frame is due at this time.
func frame_due(t: float) -> bool:
	return t >= _next_frame


## Where everyone stands. men: band id -> the places of its men still up (the scene's bodies), or
## its party's place where it has none.
func frame(t: float, list: Array[Warband], men: Dictionary, players: Array[Vector2]) -> void:
	_next_frame = t + FRAME_EVERY
	var out := {}
	for b in list:
		if b.is_gone() or b.alive_count() == 0:
			continue
		var at: Array = men.get(b.id, [b.pos])
		out[str(b.id)] = {"men": at.map(func(p: Vector2) -> Array: return _xy(p)), "obj": b.objective_kind(), "engaged": b.engaged, "breaking": b.breaking, "at": _xy(b.pos), "dest": _xy(b.dest) if b.has_dest else null, "target": b.target_container}
	frames.append({"t": snappedf(t, 0.1), "players": players.map(func(p: Vector2) -> Array: return _xy(p)), "bands": out})


## All of it, and the map it happened on, as plain data for JSON: a copy of its own, which the
## log's later writing does not change (it may be written out on another thread, RaidLogFile).
func to_data(map: Dictionary, plan: VillagePlan, outcome: String) -> Dictionary:
	var named := {}
	for id in bands:
		named[str(id)] = (bands[id] as Dictionary).duplicate(true)
	return {"map": map_of(map, plan), "outcome": outcome, "events": events.duplicate(), "bands": named, "frames": frames.duplicate()}


## The map, drawn plainly: its edge, buildings, roads, streams, fields, places and ways in and out.
static func map_of(map: Dictionary, plan: VillagePlan) -> Dictionary:
	var out := {"name": str(map.get("name", "")), "half": plan.half if plan else float(map.get("half_size", 90.0)),
		"buildings": [], "roads": [], "streams": [], "fields": [], "zones": [], "ways": []}
	if plan:
		for b in plan.buildings:
			out.buildings.append({"id": str(b.get("id", "")), "kind": str(b.get("kind", "")), "corners": Array(VillagePlan.footprint(b)).map(func(p: Vector2) -> Array: return _xy(p))})
		for r in plan.roads:
			out.roads.append({"width": float(r.width), "points": Array(r.points).map(func(p: Vector2) -> Array: return _xy(p))})
		for s in plan.streams:
			out.streams.append({"width": float(s.width), "points": Array(s.points).map(func(p: Vector2) -> Array: return _xy(p))})
		for f in plan.fields:
			var rect: Rect2 = f.rect
			out.fields.append([rect.position.x, rect.position.y, rect.size.x, rect.size.y])
	for z: Dictionary in map.get("zones", []):
		out.zones.append({"id": str(z.id), "name": str(z.get("name", z.id)), "at": _xy(z.pos), "radius": float(z.get("radius", 8.0))})
	for kind in ["starts", "exits"]:
		for w: Dictionary in map.get(kind, []):
			if w.has("pos"):
				out.ways.append({"id": str(w.id), "name": str(w.get("name", w.id)), "kind": kind, "at": _xy(w.pos)})
	return out


## A party by a name no other party in the raid has: who they are, their kind of party, and number.
static func name_of(b: Warband) -> String:
	var kind := b.template.replace("_", " ")
	if b.faction == FactionDb.HOST:
		return "the Duke's %s #%d" % [kind, b.id]
	return "%s%s #%d" % [b.called(), " (%s)" % kind if kind != "" else "", b.id]


## What a party is about, in a few words.
static func _errand(b: Warband) -> String:
	var obj := b.objective_kind()
	if obj == GuardObjective.KIND and b.holds != "":
		return "hold the %s" % b.holds.replace("_", " ")
	return str(ERRANDS.get(obj, obj.replace("_", " ") if obj != "" else "nothing")) + (" from %s" % str(Vector2i(b.hunt_point)) if obj == AvengeObjective.KIND else "")


static func _xy(p: Vector2) -> Array:
	return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]


static func _men(n: int) -> String:
	return "1 man" if n == 1 else "%d men" % n
