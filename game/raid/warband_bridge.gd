class_name WarbandBridge
extends Node
## Gives the director's parties bodies and keeps the two in step:
##   - each member is a Raider in its faction's coloured sash, walking to the director's orders
##     in formation, watching as he goes (Senses: he sees only where he looks, never through a
##     wall, and comes to look at what he half sees or hears)
##   - once one of them is sure of you the whole party turns on you, by its mood: a bold or
##     savage party fights, with the roles its tactic gives (press, flank, hold), dealt out
##     afresh each second to whoever is best placed; a wary one warns you off and fights if you
##     crowd it; a timid one gives ground. Men of the same side near by come to look.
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
const ORDER_GUARD := 0.2       # how much better the Order's men are at guarding and parrying
const LINE_SPACINGS := {"order": 1.15}   # the Order stands shoulder to shoulder, shields overlapping
const SHIELD_MARKS := {"order": "cross", "host": "fess"}   # a device on a side's shields (ShieldModel)
const BOSS_KIT := {"body": [["mail_hauberk", 0.6], ["brigandine", 0.4]], "head": [["kettle_helm", 0.4], ["bascinet", 0.4], ["nasal_helm", 0.2]],
	"legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]]}
const HOST_ARMED := {"body": [["mail_hauberk", 0.7], ["brigandine", 0.3]], "head": [["kettle_helm", 0.5], ["bascinet", 0.3], ["nasal_helm", 0.2]], "legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]]}
const HOST_ARMED_HANDS := {"weapon": [["flanged_mace", 0.4], ["war_hammer", 0.3], ["arming_sword", 0.3]], "shield": [["heater_shield", 0.6], ["kite_shield", 0.4]]}
const LIEUTENANT_KIT := {"head": [["nasal_helm", 0.6], ["kettle_helm", 0.4]], "body": [["gambeson", 0.5], ["mail_hauberk", 0.5]]}
var _roles_t := 0.0
const ROLES_EVERY := 1.0
const KIN_HEAR := 24.0        # a shout brings men of the same side this near to look
var _provoked := {}           # band id -> true once a wary or timid party has been given cause
var _casket_taken := false
var _horns: Array[Dictionary] = []   # {"who": Raider, "band", "at", "t"}: a horn about to be blown
var _horn_after := {}              # band id -> raid seconds before it may blow again
const HORN_DELAY := Vector2(1.5, 3.0)   # seconds from seeing you to the horn
const HORN_AGAIN := 30.0
const CASKET_SEEN := 40.0     # metres off the church's holders see you take the casket
const SWORN_HELP := 30.0      # a party sworn to you this near a fight of yours comes to your side
var _fallen: Array[Dictionary] = []   # {"at": Vector3, "faction", "t": raid seconds, "seen": {Raider: true}}: the dead their side may find
var _fallen_t := 0.0
const FALLEN_EVERY := 0.5


func setup(raid_scene: Node3D, dir: RaidDirector, raid_state: RaidState, you: Player) -> void:
	scene = raid_scene
	director = dir
	raid = raid_state
	player = you
	_dice = Dice.new(raid.seed_value).fork("bodies")
	brawls = Brawls.new(self)
	Raider.tokens.clear()
	Raider.max_attackers = 1
	Raider.layout = MapDb.layout(raid.map_id)
	for b in director.bands:
		spawn(b)


func _exit_tree() -> void:
	Raider.layout = null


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
		if Raider.layout:
			at = Raider.layout.nearest_walkable(at)   # nobody starts inside a wall
		var r: Raider = Wolf.new() if FactionDb.is_beast(b.units[i]) else Raider.new()
		r.kind = b.units[i]
		r.target = player
		r.engaged = false
		r.role = roles[i]
		r.kit = UnitKits.roll(r.kind, _dice, kit_overrides(b, r.kind, i))
		r.friendly = b.faction in director.lets_be
		if b.style != "":
			r.shirt = GangStyles.colour(b.style)
		elif FactionDb.FACTIONS.get(b.faction, {}).has("livery"):
			r.shirt = Color(str(FactionDb.FACTIONS[b.faction].livery))
		r.shield_paint = Color("e4e7ea") if b.faction == "order" else r.shirt
		r.shield_mark = str(SHIELD_MARKS.get(b.faction, ""))
		scene.add_child(r)
		r.global_position = _ground(at) + Vector3(0, 0.1, 0)
		r.rotation.y = _dice.range_f(0.0, TAU)
		r.team = b.faction + (str(b.band_no) if b.band_no >= 0 else "")
		_dress(r, b, i)
		r.died.connect(_on_died.bind(b.id, i))
		r.noticed.connect(_on_noticed.bind(b.id))
		r.provoked.connect(_on_provoked.bind(b.id))
		list.append(r)
	bodies[b.id] = list


## What a man of this party wears beyond his kind's usual kit: his gang's style, or his faction's
## (the Host's mail and helms); a boss in mail and a helm, a lieutenant in a helm (index: his place).
func kit_overrides(b: Warband, unit: String, index := -1) -> Dictionary:
	var kit: Dictionary = GangStyles.kit_for(b.style, unit) if b.style != "" else UnitKits.faction_kit(b.faction, unit)
	if b.faction == "host" and director.host.notice and director.host.notice.at_least("armed"):
		kit = kit.merged(HOST_ARMED, true)   # it knows what you are: its men come ready for you
		if not (str(Raider.TYPES.get(unit, {}).get("weapon", "")) in Raider.TWO_HANDED) and not FactionDb.is_beast(unit):
			kit = kit.merged(HOST_ARMED_HANDS, true)
	if index == 0 and b.leader_rank in ["boss", "captain"]:
		kit = kit.merged(BOSS_KIT, true)
	elif index == 0 and b.leader_rank == "lieutenant":
		kit = kit.merged(LIEUTENANT_KIT, true)
	return kit


## A boss's or lieutenant's health, his name over his head; a gang's way of fighting; the sash of
## his side (his gang's colour for bandits).
func _dress(r: Raider, b: Warband, i: int) -> void:
	var hp_mult := 1.0
	r.speaker = hash([b.id, i])
	var gang := director.bandits.gangs.gang(b.gang_id) if director.bandits.gangs and b.gang_id >= 0 else null
	if i == 0 and b.leader_rank == "boss":
		hp_mult = gang.boss_hp_mult() if gang else float(FactionDb.BOSSES.get(b.boss_id, {}).get("hp_mult", 1.5))
		r.display_name = b.title
		r.boss_voice = true
	elif i == 0 and b.title != "":
		hp_mult = 1.3 if b.leader_rank == "lieutenant" else (b.hp_mult if b.hp_mult > 1.0 else 1.5)
		r.display_name = b.title
	if b.fever:
		hp_mult *= 0.75
	r.max_health *= hp_mult
	r.health = r.max_health
	if i == 0 and b.leader_rank != "":
		r.harden(b.leader_rank)
	if b.style != "":
		var s := GangStyles.style(b.style)
		if not (r.T.heavy as Array).is_empty():
			r.heavy_chance = float(s.heavy)
		r.T["feint"] = float(s.feint)
		r.parry_skill = minf(0.9, r.parry_skill + float(s.parry))
		r.pace *= float(s.pace)
	GangLooks.mark(r, b.style)
	if b.faction == "order":
		GangLooks.surcoat(r)
	if b.faction == "mamluks":
		GangLooks.turban(r)
	if b.faction == "order":   # defensive: quick to raise a guard, good at turning a blow
		r.skill = minf(0.95, r.skill + ORDER_GUARD)
		r.parry_skill = minf(0.9, r.parry_skill + ORDER_GUARD)
	if r is Wolf:
		if b.faction != "beasts":
			(r as Wolf).collar(Palette.faction(b.faction))   # a war hound wears its side's collar
		_pips[r] = Mats.pip(r, 1.3, Palette.AWARENESS.unaware)
		return
	var sash := Mats.flat(GangStyles.colour(b.style) if b.style != "" else Palette.faction(b.faction))
	Blocky._block(r.skel, "spine_03", Vector3(0.46, 0.1, 0.3), sash, Vector3(0, -0.02, 0), Blocky._front(r.skel))
	Blocky._block(r.skel, "spine_03", Vector3(0.3, 0.32, 0.04), sash, Vector3(0, -0.12, 0.15), Blocky._front(r.skel))
	_pips[r] = Mats.pip(r, 2.45 if r.kind != "knight" else 2.7, Palette.AWARENESS.unaware)


func _physics_process(dt: float) -> void:
	_blow_horns(dt)
	_fallen_t += dt
	if _fallen_t >= FALLEN_EVERY:
		_fallen_t = 0.0
		_find_the_fallen()
	_brawl_t += dt
	if _brawl_t >= BRAWL_EVERY:
		_brawl_t = 0.0
		brawls.step()
	_forget_freed()
	_chatter(dt)
	Raider.dusk = raid.darkness()
	Raider.raid_time = raid.elapsed
	_roles_t += dt
	var deal := _roles_t >= ROLES_EVERY
	if deal:
		_roles_t = 0.0
		_sworn_help()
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
			if deal:
				_deal_roles(b, list)
			_watch_for_disengage(b, list, dt)
		else:
			_walk(b, list)
		_report(b, list)
		_update_pips(b, list)


## The parts in a fight are dealt out afresh each second: the one best placed presses, the next
## flank or hold. A man who is staggered or short of breath drops back; a captain stays in front.
func _deal_roles(b: Warband, list: Array) -> void:
	var order := []
	var score := {}
	for i in list.size():
		var r: Raider = list[i]
		if r == null or r.dead or not r.engaged:
			continue
		var s := r.global_position.distance_to(r.target.global_position if r.target and is_instance_valid(r.target) else player.global_position)
		if r.role == "press":
			s -= 2.5
		if r.boss_voice:
			s -= 30.0
		if r.stagger_t > 0.0 or r.stamina < r.max_stamina * 0.22:
			s += 4.5
		order.append(i)
		score[i] = s
	order.sort_custom(func(x: int, y: int) -> bool: return score[x] < score[y])
	var roles := StrategyBook.roles_in_order(b.tactic, b.units, order, b.captain())
	for i in order:
		(list[i] as Raider).role = roles[i]
	Formation.deal(order.map(func(i: int) -> Raider: return list[i]), float(LINE_SPACINGS.get(b.faction, Raider.LINE_SPACING)))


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
	if _work_bodies(b, list):
		return
	var leader: Raider = _leader(list)
	if leader == null:
		return
	var heading := leader.global_transform.basis
	var waypoint := _next_waypoint(b, leader)
	for i in list.size():
		var r: Raider = list[i]
		if r == null or r.dead:
			continue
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


## A brawl it won is over: its men let go of the fight (unless you are at their throats) and it
## strips the dead before anything else (RaidDirector.after_fight). since: when the brawl began.
func fight_won(b: Warband, since: float, foe_faction := "") -> void:
	var list := members(b)
	if list.is_empty():
		return
	var centre := Vector3.ZERO
	for r in list:
		if r.last_attacker == player and r.global_position.distance_to(player.global_position) < Brawls.PROVOKED_RANGE:
			return   # you are in it: they deal with you first
		centre += r.global_position
	centre /= list.size()
	for r in list:
		r.retarget(player)
		r.disengage()
	director.report_engaged(b.id, false)
	director.after_fight(b, Vector2(centre.x, centre.z), since, 0.0, foe_faction)


## Stripping the dead: each man goes to a body of the fight and works at it (StripObjective takes
## the pieces); the party's leader too.
func _work_bodies(b: Warband, list: Array) -> bool:
	if b.objective_kind() != "strip" or not b.arrived():
		return false
	var field := StripObjective.field(b, director)
	if field.is_empty():
		return false
	var n := 0
	for r: Raider in list:
		if r == null or r.dead:
			continue
		var c: RaidContainer = field[n % field.size()]
		r.has_order = true
		r.order_pos = _ground(c.pos + Vector2(0.6, 0.0).rotated(n * 2.1))
		r.order_speed = b.speed
		n += 1
	return true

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


## A party gives up the fight when it has lost you: every man of it has gone to look for you
## instead (Raider._hunt_lost), or you are far off for a while.
func _watch_for_disengage(b: Warband, list: Array, dt: float) -> void:
	if brawls.is_brawling(b.id):
		_lost[b.id] = 0.0
		return
	var near := false
	var fighting := false
	for r in list:
		if r and not r.dead:
			fighting = fighting or r.engaged
			if r.global_position.distance_to(player.global_position) < DISENGAGE_DISTANCE:
				near = true
	if not fighting:
		_lost[b.id] = DISENGAGE_AFTER
	elif near and not player.dead:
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
	director.report_engaged(band_id, true)
	var stance := _stance(b)
	if b.faction == "host":
		director.host.saw_you(b)
		_raise_horn(who, band_id, Vector2(player.global_position.x, player.global_position.z))
	who.voice(("roar" if who.boss_voice else "alert") if stance == 0 else "taunt", 4.0)
	var roles := b.roles()
	var list: Array = bodies.get(band_id, [])
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead:
			r.role = roles[i]
			r.standoff = stance
			r.crowd = b.engage_range()
			r.warn_t = 0.0
			r.attackers = StrategyBook.attackers(b.tactic, b.aggression)
			r.engage()
	match stance:
		0:
			if b.faction == "beasts":
				director.say("%s have your scent, and come on, spreading out." % b.called(), "threat", b.faction)
			else:
				director.say("%s have seen you: they %s." % [b.called(), TACTIC_SAY.get(b.tactic, "come on")], "threat", b.faction)
		1:
			if b.faction == "beasts":
				director.say("%s lift their heads from the dead and growl: they will not give up the kill." % b.called(), "info", b.faction)
			else:
				director.say("%s square up to you and do not move. \"%s\"" % [b.called(), _dice.pick(WARNINGS)], "info", b.faction)
		2:
			director.say("%s back off with their hands wide. \"%s\"" % [b.called(), _dice.pick(PLEAS)], "info", b.faction)
	_alert_kin(b, who)


## What a wary party says to warn you off, and what a timid one says as it backs away.
const WARNINGS := ["That is ours. Walk on.", "Not one step nearer.", "Find your own. Go on."]
const PLEAS := ["No quarrel. No quarrel.", "We are going. Leave it.", "Easy. Easy now."]


## 0 fights; 1 warns you off (wary); 2 gives ground (timid). Given cause, any party fights.
func _stance(b: Warband) -> int:
	if _provoked.get(b.id, false) or b.aggression >= 2 or b.faction in director.hostile:
		return 0
	return 1 if b.aggression == 1 else 2


## A man of the Host who saw you (or found one of its dead) raises his horn, and blows it a moment
## later unless he is dead by then; a staggered man blows it when he finds his feet. One horn a party at
## a time (HORN_AGAIN). at: where he would tell them you were.
func _raise_horn(who: Raider, band_id: int, at: Vector2) -> void:
	if raid.elapsed < float(_horn_after.get(band_id, -1.0)):
		return
	_horn_after[band_id] = raid.elapsed + HORN_AGAIN
	_horns.append({"who": who, "band": band_id, "at": at, "t": _dice.range_f(HORN_DELAY.x, HORN_DELAY.y) + float(player.mods.get("horn_delay", 0.0))})


func _blow_horns(dt: float) -> void:
	for h: Dictionary in _horns.duplicate():
		h.t = float(h.t) - dt
		if float(h.t) > 0.0:
			continue
		var who: Variant = h.who
		if not is_instance_valid(who) or (who as Raider).dead:
			_horns.erase(h)   # silenced before he could blow
			continue
		var r := who as Raider
		if r.stagger_t > 0.0:
			h.t = 0.4
			continue
		_horns.erase(h)
		var at: Vector2 = Vector2(player.global_position.x, player.global_position.z) if r.sees_target else h.at
		Fx.sound(r, "horn", r.global_position + Vector3.UP * 1.7, 6.0)
		director.host.horn(int(h.band), at)

## A side sworn to you that sees you fighting comes to your side: a party of it near by falls on the
## party you are fighting (Brawls.join).
func _sworn_help() -> void:
	if director.sworn.is_empty():
		return
	for ally: Warband in director.bands:
		if ally.is_gone() or ally.engaged or ally.breaking or not (ally.faction in director.sworn) or brawls.is_brawling(ally.id):
			continue
		for foe: Warband in director.bands:
			if foe == ally or foe.is_gone() or not foe.engaged or brawls.is_brawling(foe.id) or not FactionDb.are_hostile(ally.faction, foe.faction, ally.band_no, foe.band_no):
				continue
			if foe.pos.distance_to(ally.pos) <= SWORN_HELP:
				brawls.join(ally, foe)
				break

## You lifted the casket: whoever holds the church and is there to see it sets on you, friendly or
## not, and will never forget it (Standing.lifted_under_guard, from the chronicle). Once only.
func casket_lifted(at: Vector2) -> void:
	if _casket_taken:
		return
	_casket_taken = true
	var holder := director.church.holder
	if holder == "":
		return
	var seen := false
	for b: Warband in director.bands:
		if b.is_gone() or b.faction != holder or b.pos.distance_to(at) > CASKET_SEEN:
			continue
		seen = true
		_provoked[b.id] = true
		for r in members(b):
			r.friendly = false
			r.standoff = 0
			r.engage()
	if seen:
		director.chronicle.append({"kind": "casket", "from": holder})
		director.say("%s saw you take the casket. They are coming for it." % Wording.sentence(FactionDb.called(holder)), "threat", holder)

## A wary or timid party has had enough of you: every man of it sets on you.
func _on_provoked(who: Raider, band_id: int) -> void:
	var b := director.band(band_id)
	if b == null or _provoked.get(band_id, false):
		return
	_provoked[band_id] = true
	who.voice("alert", 4.0)
	for r in members(b):
		r.friendly = false
		r.standoff = 0
		r.engage()
	director.say("%s have had enough of you." % b.called(), "threat", b.faction)


## A man who sees one of his own lying dead near by (Senses.body_alarms) shouts, goes to the body
## and searches round it; each man finds each body once.
func _find_the_fallen() -> void:
	_fallen = _fallen.filter(func(f: Dictionary) -> bool: return raid.elapsed - float(f.t) <= Senses.BODY_FRESH)
	for fallen: Dictionary in _fallen:
		var at: Vector3 = fallen.at
		for b: Warband in director.bands:
			if b.faction != fallen.faction or b.engaged:
				continue
			for r: Raider in members(b):
				if r.engaged or r.looking or fallen.seen.has(r):
					continue
				if not Senses.body_alarms(r.global_position.distance_to(at), raid.elapsed - float(fallen.t)):
					continue
				var to := at - r.global_position
				var face := r.facing()
				if not Senses.in_view("idle", Vector2(face.x, face.z), Vector2(to.x, to.z), false) or not r.sees_point(at):
					continue
				fallen.seen[r] = true
				r.last_seen = at   # he searches round the body
				r.come_to_look(at, Senses.BODY_ALARM, "call", Senses.BODY_SEARCH)
				if b.faction == "host":
					_raise_horn(r, b.id, Vector2(at.x, at.z))

## The shout carries: men of the same side near by who are not fighting come to look.
func _alert_kin(b: Warband, who: Raider) -> void:
	for other: Warband in director.bands:
		if other == b or other.engaged or other.faction != b.faction or other.band_no != b.band_no:
			continue
		for r in members(other):
			if r.global_position.distance_to(who.global_position) < KIN_HEAR:
				r.come_to_look(player.global_position, 0.8, "huh")


func _on_died(who: Fighter, band_id: int, index: int) -> void:
	var b := director.band(band_id)
	if b == null:
		return
	var at := Vector2(who.global_position.x, who.global_position.z)
	var by_player := who.last_attacker == player
	var unit := b.units[index]
	director.report_death(band_id, index, by_player, at, band_of(who.last_attacker))
	if by_player:
		raid.record_kill(0, unit, b.faction, b.boss_id if index == 0 else "", b.who() if index == 0 and b.leader_rank == "boss" else "")
	_drop_body(b, index, who.global_position, (who as Raider).kit if who is Raider else {})
	if not FactionDb.is_beast(unit):
		_fallen.append({"at": who.global_position, "faction": b.faction, "t": raid.elapsed, "seen": {}})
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


## A fallen man's body: his pockets, a boss's purse and keepsakes, a last man's band's haul, and the
## kit he wore (kit: what he was dressed in; rolled afresh if he never had a body).
func _drop_body(b: Warband, index: int, at3: Vector3, kit := {}) -> void:
	var unit := b.units[index]
	var items := LootRoller.roll(FactionDb.UNITS[unit].loot, raid.tier, _dice)
	if index == 0 and FactionDb.BOSSES.has(b.boss_id):
		var boss: Dictionary = FactionDb.BOSSES[b.boss_id]
		items.append_array(LootRoller.roll(boss.loot, raid.tier, _dice))
		for extra in boss.extra:
			if not raid.spent.has(extra):
				items.append(Item.found(extra))
	if b.alive_count() == 0:
		items.append_array(b.loot)
		b.loot.clear()
	var label := "%s (%s)" % [b.title if index == 0 and b.title != "" else FactionDb.unit_name(unit), Wording.sentence(b.gang_name) if b.gang_name != "" else FactionDb.faction_name(b.faction)]
	var gear: Dictionary = kit if not kit.is_empty() else UnitKits.roll(unit, _dice, kit_overrides(b, unit))
	var id := raid.add_body(Vector2(at3.x, at3.z), items, label, gear)
	body_dropped.emit(id, at3)


## Members the director killed off-stage (a fight far from you) fall where they stand.
func _drop_offstage_dead(b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and not b.alive[i]:
			_drop_body(b, i, r.global_position, r.kit)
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


## The band a fighter belongs to, or -1 (the player, or nobody).
func band_of(f: Fighter) -> int:
	if f == null:
		return -1
	for band_id in bodies:
		if f in bodies[band_id]:
			return band_id
	return -1


## Who struck a man down, as the chronicle names it (Warband.who(), or "player", or "").
func killer_of(f: Fighter) -> String:
	if f == player:
		return "player"
	var b := director.band(band_of(f))
	return b.who() if b else ""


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
const HABITS := ["whistle", "mutter", "cough", "mutter", "sniff", "mutter", "cough", "whistle"]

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

