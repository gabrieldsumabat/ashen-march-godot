class_name RaidState
extends RefCounted
## One raid in progress: the clock, what every container holds, which exits are open, the
## captives, and what each party member has done. Built by RaidSetup; the host owns it.

const DUSK_SHARE := 0.6   # dusk falls 60% of the way through the raid
const NIGHT_FALLS: Array[float] = [0.1, 0.667]   # the shares of the raid between which the sky goes from the blue hour to night

var map_id: String
var map: Dictionary
var tier := 1
var day := 1
var seed_value := 0
var start_id := ""
var weather := "overcast"
var event := "none"
var duration := 0.0
var elapsed := 0.0
var containers := {}       # id -> RaidContainer
var captives := {}         # key -> {"key", "id", "name", "pos", "freed_by"}
var spent := {}            # quest items that no longer turn up (QuestLog.spent_items)
var ledgers := {}          # member id -> {"kills": [], "visited": [], "freed": []}
var turned := {}           # keys turned in a lock this raid: each stays there, and opens every
                           # lock of its own on the map (a room of chests, the tunnel beyond)
var _bodies := 0


## A raid on a map, its clock not yet started: the map and the way in, the day and its sky, the seed
## it is rolled from and how many seconds it lasts.
static func begun(on_map: String, on_day: int, seed_in: int, way_in: String, seconds: float) -> RaidState:
	var raid := RaidState.new()
	raid.map_id = on_map
	raid.map = MapDb.get_map(on_map)
	raid.tier = int(raid.map.get("tier", 1))
	raid.day = on_day
	raid.seed_value = seed_in
	raid.start_id = way_in
	raid.duration = seconds
	raid.weather = Weather.for_day(on_map, on_day)
	raid.event = Weather.event_for_day(on_map, on_day)
	return raid


func advance(dt: float) -> void:
	elapsed = minf(duration, elapsed + dt)


func time_left() -> float:
	return maxf(0.0, duration - elapsed)


func dusk_at() -> float:
	return duration * DUSK_SHARE


func is_dusk() -> bool:
	return elapsed >= dusk_at()


## How far the light has gone, 0 (day) to 1 (near dark): it starts going before dusk proper and
## is all but gone by the end.
func darkness() -> float:
	return clampf((elapsed / maxf(1.0, duration) - 0.45) / 0.4, 0.0, 1.0)


## The sky through the raid, as "dusk" and "night" and how far between them (0 the first, 1 the
## second). You go up at dusk, so a raid begins with the sun already down: the blue hour holds for
## the first tenth of it, then night comes on steadily and has fallen with a third of the raid
## still to run (the user: "fade to that level of darkness at the 1/3 time left in the raid").
## (The rules that turn at dusk, is_dusk and darkness, keep their own times.)
func sky() -> Dictionary:
	var k := elapsed / maxf(1.0, duration)
	return {"from": "dusk", "to": "night", "t": clampf((k - NIGHT_FALLS[0]) / (NIGHT_FALLS[1] - NIGHT_FALLS[0]), 0.0, 1.0)}


func is_over() -> bool:
	return elapsed >= duration


# ------------------------------------------------------------------ containers

func container(container_id: String) -> RaidContainer:
	return containers.get(container_id)


## Opening takes the container for this member until released, so two players can't both
## have their hands in it. A lock opens for a carried key and then stays open; the key stays in it
## ("used_key": the caller takes it from whoever opened it, as a key turns once) and every other
## lock of that key here opens with it.
func open_container(container_id: String, member_id: int, keys: Array) -> Dictionary:
	var c := container(container_id)
	if c == null:
		return {"ok": false, "reason": "Nothing there"}
	if c.claimed_by != -1 and c.claimed_by != member_id:
		return {"ok": false, "reason": "Someone is already searching it"}
	var used_key := ""
	if c.is_locked():
		if not c.lock_key in keys:
			return {"ok": false, "reason": "Locked: needs the %s" % ItemDb.display_name(c.lock_key)}
		used_key = c.lock_key
		turn_key(used_key)
	c.claimed_by = member_id
	c.searched = true
	var mine: Array = _ledger(member_id).searched
	if not container_id in mine:
		mine.append(container_id)
	return {"ok": true, "reason": "", "grid": c.grid, "used_key": used_key}


## A key turned in a lock: it stays there, and every lock of its own here is open. Returns the
## containers it opened.
func turn_key(key: String) -> Array[String]:
	turned[key] = true
	var opened: Array[String] = []
	for c: RaidContainer in containers.values():
		if c.lock_key == key:
			c.unlocked = true
			opened.append(c.id)
	return opened


func release_container(container_id: String, member_id: int) -> void:
	var c := container(container_id)
	if c and c.claimed_by == member_id:
		c.claimed_by = -1


## A member is out of the raid: every container they had their hands in is free for the rest.
## Returns those containers.
func release_all(member_id: int) -> Array[String]:
	var freed: Array[String] = []
	for c: RaidContainer in containers.values():
		if c.claimed_by == member_id:
			c.claimed_by = -1
			freed.append(c.id)
	return freed


## A body left where someone fell, searchable like any container.
## A man fallen: what was in his pockets (items), what he wore (gear, slot -> Item), and his side.
func add_body(at: Vector2, items: Array[Item], label: String, gear := {}, side := "") -> String:
	_bodies += 1
	var body_id := "body_%d" % _bodies
	var c := RaidContainer.make(body_id, "body", at)
	c.label = label
	c.born = elapsed
	c.gear = gear
	c.side = side
	c.hold(items)
	containers[body_id] = c
	return body_id


# ------------------------------------------------------------------ captives

func free_captive(key: String, member_id: int) -> bool:
	var c: Dictionary = captives.get(key, {})
	if c.is_empty() or int(c.freed_by) != -1:
		return false
	c.freed_by = member_id
	_ledger(member_id).freed.append({"id": c.id, "name": c.name})
	return true


# ------------------------------------------------------------------ what each member did

## boss_id: a boss's own id (FactionDb.BOSSES); gang: the gang he led, if he was a gang's boss.
func record_kill(member_id: int, unit: String, faction: String, boss_id := "", gang := "") -> void:
	_ledger(member_id).kills.append({"unit": unit, "faction": faction, "boss": boss_id, "gang": gang})


## Returns true the first time a member enters a zone.
func record_visit(member_id: int, zone_id: String) -> bool:
	var seen: Array = _ledger(member_id).visited
	if zone_id == "" or zone_id in seen:
		return false
	seen.append(zone_id)
	return true


func ledger(member_id: int) -> Dictionary:
	return _ledger(member_id)


func _ledger(member_id: int) -> Dictionary:
	if not ledgers.has(member_id):
		ledgers[member_id] = {"kills": [], "visited": [], "freed": [], "searched": []}
	return ledgers[member_id]


## outcome: "extracted", "died" or "left". Only an extraction brings freed captives home.
func result_for(member_id: int, outcome: String, exit_id := "") -> RaidResult:
	var r := RaidResult.new()
	var l := _ledger(member_id)
	r.member_id = member_id
	r.map_id = map_id
	r.outcome = outcome
	r.exit_id = exit_id
	r.kills = l.kills.duplicate(true)
	r.visited = l.visited.duplicate()
	r.freed = l.freed.duplicate(true) if outcome == RaidOutcome.EXTRACTED else []
	r.searched = l.searched.size()
	r.minutes = elapsed / 60.0
	return r
