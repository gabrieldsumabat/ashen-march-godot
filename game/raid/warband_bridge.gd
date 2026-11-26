class_name WarbandBridge
extends Node
## Gives the director's parties bodies and keeps the two in step:
##   - each member is a Raider in its faction's coloured sash, walking to the director's orders
##     in formation until one of them notices you; then the whole party fights with the roles
##     its tactic gives (press, flank, hold)
##   - positions, fights and deaths go back to the director
##   - the dead become searchable bodies with what they carried
## Above each enemy a pip shows what they know: white unaware, amber watching, red fighting,
## green running.

signal body_dropped(container_id: String, at: Vector3)
signal killed(band: Warband, index: int)

const FORMATION := [Vector2(0, 0), Vector2(-1.6, 1.8), Vector2(1.6, 1.8), Vector2(0, 3.4), Vector2(-1.8, 4.2), Vector2(1.8, 4.2), Vector2(0, 5.4)]
const DISENGAGE_DISTANCE := 32.0
const DISENGAGE_AFTER := 6.0
const PIP_RANGE := 40.0
const LEAVE_UNSEEN := 25.0
const STRAGGLE := 5.0
const WAYPOINT_REACHED := 1.4
## What the HUD says a party does when it commits, by tactic.
const TACTIC_SAY := {"line": "close up and come on in a line", "rush": "rush you", "flank": "spread out to flank you", "skirmish": "circle, looking for an opening"}

var scene: Node3D
var director: RaidDirector
var raid: RaidState
var player: Player
var bodies := {}     # band id -> Array (Raider or null), by member index
var _pips := {}      # Raider -> MeshInstance3D
var _lost := {}      # band id -> seconds the player has been out of reach
var _routes := {}    # band id -> {"dest": Vector2, "points": Array[Vector2]}
var _dice: Dice
var brawls: Brawls
var _brawl_t := 0.0
const BRAWL_EVERY := 0.5


func setup(raid_scene: Node3D, dir: RaidDirector, raid_state: RaidState, you: Player) -> void:
	scene = raid_scene
	director = dir
	raid = raid_state
	player = you
	_dice = Dice.new(raid.seed_value).fork("bodies")
	brawls = Brawls.new(self)
	Raider.tokens.clear()
	Raider.max_attackers = 1
	for b in director.bands:
		spawn(b)


func spawn(b: Warband) -> void:
	if b.is_gone():
		return
	b.bodily = true
	var list := []
	var roles := b.roles()
	for i in b.units.size():
		if not b.alive[i]:
			list.append(null)
			continue
		var at: Vector2 = b.pos + FORMATION[i % FORMATION.size()]
		var r := Raider.new()
		r.kind = b.units[i]
		r.target = player
		r.engaged = false
		r.role = roles[i]
		scene.add_child(r)
		r.global_position = _ground(at) + Vector3(0, 0.1, 0)
		r.rotation.y = _dice.range_f(0.0, TAU)
		r.team = b.faction + (str(b.band_no) if b.band_no >= 0 else "")
		_dress(r, b, i)
		r.died.connect(_on_died.bind(b.id, i))
		r.noticed.connect(_on_noticed.bind(b.id))
		list.append(r)
	bodies[b.id] = list


func _dress(r: Raider, b: Warband, i: int) -> void:
	var hp_mult := 1.0
	r.speaker = hash([b.id, i])
	if i == 0 and b.boss_id != "":
		hp_mult = float(FactionDb.BOSSES[b.boss_id].hp_mult)
		r.display_name = b.title
		r.boss_voice = true
	elif i == 0 and b.title != "":
		hp_mult = 1.5
		r.display_name = b.title
	if b.fever:
		hp_mult *= 0.75
	r.max_health *= hp_mult
	r.health = r.max_health
	var sash := Mats.flat(Palette.faction(b.faction))
	Blocky._block(r.skel, "spine_03", Vector3(0.46, 0.1, 0.3), sash, Vector3(0, -0.02, 0), Blocky._front(r.skel))
	Blocky._block(r.skel, "spine_03", Vector3(0.3, 0.32, 0.04), sash, Vector3(0, -0.12, 0.15), Blocky._front(r.skel))
	_pips[r] = Mats.pip(r, 2.45 if r.kind != "knight" else 2.7, Palette.AWARENESS.unaware)


func _physics_process(dt: float) -> void:
	_brawl_t += dt
	if _brawl_t >= BRAWL_EVERY:
		_brawl_t = 0.0
		brawls.step()
	_forget_freed()
	_chatter(dt)
	var rushing := false
	for b: Warband in director.bands:
		var list: Array = bodies.get(b.id, [])
		if list.is_empty():
			continue
		_drop_offstage_dead(b, list)
		if b.left:
			_leave(b, list)
			continue
		if b.breaking:
			for r in list:
				if r and not r.dead:
					r.flee()
		elif b.engaged:
			rushing = rushing or b.tactic == "rush"
			_watch_for_disengage(b, list, dt)
		else:
			_walk(b, list)
		_report(b, list)
		_update_pips(b, list)
	Raider.max_attackers = 2 if rushing else 1


## A man who breaks and runs frees himself once he is out of sight; nothing may touch him after.
func _forget_freed() -> void:
	for list: Array in bodies.values():
		for i in list.size():
			var who: Variant = list[i]
			if typeof(who) == TYPE_OBJECT and not is_instance_valid(who):
				list[i] = null
	for who: Variant in _pips.keys():
		if not is_instance_valid(who):
			var pip: Variant = _pips[who]
			if is_instance_valid(pip):
				(pip as Node).queue_free()
			_pips.erase(who)


## Walk to the director's order: the leader goes to the destination, the rest keep formation.
func _walk(b: Warband, list: Array) -> void:
	var leader: Raider = _leader(list)
	if leader == null:
		return
	var notice := b.engage_range()
	var heading := leader.global_transform.basis
	var waypoint := _next_waypoint(b, leader)
	for i in list.size():
		var r: Raider = list[i]
		if r == null or r.dead:
			continue
		r.notice_range = notice
		if r == leader:
			r.has_order = b.has_dest
			r.order_pos = _ground(waypoint)
			r.order_speed = b.speed
		else:
			var off: Vector2 = FORMATION[i % FORMATION.size()]
			var slot := leader.global_position + heading * Vector3(off.x, 0, off.y)
			var behind := r.global_position.distance_to(slot)
			r.has_order = true
			# far behind (a wall between them): follow the leader himself until caught up
			r.order_pos = leader.global_position if behind > STRAGGLE else slot
			r.order_speed = b.speed * (1.35 if behind > 3.0 else 1.0)


## The leader walks a route round walls and trees (the tile map), replanned when the order changes.
func _next_waypoint(b: Warband, leader: Raider) -> Vector2:
	var here := Vector2(leader.global_position.x, leader.global_position.z)
	var plan: Dictionary = _routes.get(b.id, {})
	if plan.is_empty() or plan.dest != b.dest:
		plan = {"dest": b.dest, "points": MapDb.layout(raid.map_id).path(here, b.dest)}
		_routes[b.id] = plan
	var points: Array[Vector2] = plan.points
	while points.size() > 1 and here.distance_to(points[0]) < WAYPOINT_REACHED:
		points.pop_front()
	return points[0] if not points.is_empty() else b.dest


func _watch_for_disengage(b: Warband, list: Array, dt: float) -> void:
	if brawls.is_brawling(b.id):
		_lost[b.id] = 0.0
		return
	var near := false
	for r in list:
		if r and not r.dead and r.global_position.distance_to(player.global_position) < DISENGAGE_DISTANCE:
			near = true
	if near and not player.dead:
		_lost[b.id] = 0.0
		return
	_lost[b.id] = float(_lost.get(b.id, 0.0)) + dt
	if _lost[b.id] < DISENGAGE_AFTER:
		return
	_lost[b.id] = 0.0
	for r in list:
		if r and not r.dead:
			r.disengage()
	director.report_engaged(b.id, false)


func _on_noticed(who: Raider, band_id: int) -> void:
	var b := director.band(band_id)
	if b == null or b.engaged:
		return
	who.voice("roar" if who.boss_voice else "alert", 4.0)
	director.report_engaged(band_id, true)
	var roles := b.roles()
	var list: Array = bodies.get(band_id, [])
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead:
			r.role = roles[i]
			r.engage()
	director.say("%s have seen you: they %s." % [b.display_name(), TACTIC_SAY.get(b.tactic, "come on")], "threat", b.faction)


func _on_died(who: Fighter, band_id: int, index: int) -> void:
	var b := director.band(band_id)
	if b == null:
		return
	var at := Vector2(who.global_position.x, who.global_position.z)
	var by_player := who.last_attacker == player
	var unit := b.units[index]
	director.report_death(band_id, index, by_player, at)
	if by_player:
		raid.record_kill(0, unit, b.faction, b.boss_id if index == 0 else "")
	_drop_body(b, index, who.global_position)
	if is_instance_valid(_pips.get(who)):
		(_pips[who] as Node).queue_free()
	_pips.erase(who)
	# the rest of the party re-forms around who is left
	if b.engaged:
		var roles := b.roles()
		var list: Array = bodies.get(band_id, [])
		for i in list.size():
			if list[i] and not list[i].dead:
				list[i].role = roles[i]
	killed.emit(b, index)


func _drop_body(b: Warband, index: int, at3: Vector3) -> void:
	var unit := b.units[index]
	var items := LootRoller.roll(FactionDb.UNITS[unit].loot, raid.tier, _dice)
	if index == 0 and b.boss_id != "":
		var boss: Dictionary = FactionDb.BOSSES[b.boss_id]
		items.append_array(LootRoller.roll(boss.loot, raid.tier, _dice))
		for extra in boss.extra:
			items.append(Item.found(extra))
	if b.alive_count() == 0:
		items.append_array(b.loot)
		b.loot.clear()
	var label := "%s (%s)" % [b.title if index == 0 and b.title != "" else FactionDb.unit_name(unit), FactionDb.faction_name(b.faction)]
	var id := raid.add_body(Vector2(at3.x, at3.z), items, label, UnitKits.roll(unit, _dice))
	body_dropped.emit(id, at3)


## Members the director killed off-stage (a fight far from you) fall where they stand.
func _drop_offstage_dead(b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and not b.alive[i]:
			_drop_body(b, i, r.global_position)
			if _pips.has(r):
				_pips.erase(r)
			_remove(r)
			list[i] = null


## A party that walked off the map: its bodies go once you can't see them.
func _leave(b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and r.global_position.distance_to(player.global_position) > LEAVE_UNSEEN:
			_pips.erase(r)
			_remove(r)
			list[i] = null


func _report(b: Warband, list: Array) -> void:
	var leader: Raider = _leader(list)
	if leader:
		director.report_position(b.id, Vector2(leader.global_position.x, leader.global_position.z))


func _update_pips(b: Warband, list: Array) -> void:
	for member in list:
		var r := member as Raider
		if r == null or r.dead or not _pips.has(r):
			continue
		var pip: MeshInstance3D = _pips[r]
		var to := player.global_position - r.global_position
		var d := to.length()
		pip.visible = d < PIP_RANGE
		var state := "unaware"
		if b.breaking or r.state == "flee":
			state = "breaking"
		elif r.engaged:
			# fighting you: red; fighting someone else: amber, an opening
			state = "hostile" if r.target == player else "wary"
		elif d < maxf(r.notice_range, 4.0) * 1.8:
			state = "wary"
		pip.material_override = Mats.glow(Palette.AWARENESS[state])
		pip.rotation.y += 0.05


## A party's living bodies.
func members(b: Warband) -> Array[Raider]:
	var out: Array[Raider] = []
	for r in bodies.get(b.id, []):
		if r and is_instance_valid(r) and not r.dead:
			out.append(r)
	return out


func _leader(list: Array) -> Raider:
	for r in list:
		if r and not r.dead:
			return r
	return null


func _ground(p: Vector2) -> Vector3:
	return scene.call("ground", p.x, p.y)


## The faction of the fighter under the crosshair, for the HUD (or "").
func faction_of(f: Fighter) -> String:
	for band_id in bodies:
		if f in bodies[band_id]:
			var b := director.band(band_id)
			return b.faction if b else ""
	return ""


## Takes a body out of the world. Anyone fighting him turns back to you first, so no fighter is
## left aiming at something that no longer exists.
func _remove(r: Raider) -> void:
	for list in bodies.values():
		for other in list:
			if other and is_instance_valid(other) and other != r and other.target == r:
				other.retarget(player)
	_pips.erase(r)
	r.queue_free()


# ------------------------------------------------------------------ what you hear before you see them

const CHATTER_EVERY := Vector2(6.0, 18.0)
## Each man's habit when he thinks nobody is listening, by his voice.
const HABITS := ["whistle", "hum", "cough", "mutter", "sniff", "mutter", "hum", "whistle"]

var _chatter_t := {}


## The small sounds men make when nobody is listening: talk (and an answer, if a fellow stands
## near), a tune through the teeth, a cough. They tell you where a man is before you see him.
func _chatter(dt: float) -> void:
	for b: Warband in director.bands:
		if b.engaged:
			continue
		var list: Array = bodies.get(b.id, [])
		for r in list:
			if r == null or not is_instance_valid(r) or r.dead or r.engaged:
				continue
			var left: float = _chatter_t.get(r, _dice.range_f(CHATTER_EVERY.x, CHATTER_EVERY.y)) - dt
			if left > 0.0:
				_chatter_t[r] = left
				continue
			_chatter_t[r] = _dice.range_f(CHATTER_EVERY.x, CHATTER_EVERY.y)
			if r.global_position.distance_to(player.global_position) > 45.0:
				continue
			var mate := _nearest_mate(r, list)
			if mate and _dice.chance(0.5):
				r.voice("mutter")
				get_tree().create_timer(_dice.range_f(0.9, 1.6)).timeout.connect(func() -> void:
					if is_instance_valid(mate) and not mate.dead:
						mate.voice(str(_dice.pick(["mutter", "mutter", "laugh", "hmph"]))))
			else:
				var habit: String = HABITS[posmod(r.speaker, HABITS.size())]
				r.voice(habit if _dice.chance(0.6) else str(_dice.pick(["cough", "sniff", "yawn", "sigh", "huh"])))


func _nearest_mate(r: Raider, list: Array) -> Raider:
	for other in list:
		if other != r and other != null and is_instance_valid(other) and not other.dead and other.global_position.distance_to(r.global_position) < 5.0:
			return other
	return null
