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
## Nothing floats over a man to say what he knows (it did: a pip, white, amber, red or green): you
## read him by what he does, and by his torch in the dark.
## In co-op every player is someone to hunt (players: you, and the other players' bodies on the
## host): a man watches and fights whoever of them is nearest, and a kill counts for whoever struck it.

signal body_dropped(container_id: String)
signal killed(band: Warband, index: int)
signal spawned(band: Warband)
signal kill_made(member: int, kill: Dictionary)   # a player's kill: which party member, {"unit", "faction", "boss"}

const FORMATION := [Vector2(0, 0), Vector2(-1.6, 1.8), Vector2(1.6, 1.8), Vector2(0, 3.4), Vector2(-1.8, 4.2), Vector2(1.8, 4.2), Vector2(0, 5.4),
	Vector2(-3.4, 3.0), Vector2(3.4, 3.0), Vector2(-1.8, 6.4), Vector2(1.8, 6.4), Vector2(0, 7.4)]   # room for a co-op party's (PartyScale.MOST_MEN)
const DISENGAGE_DISTANCE := 32.0
const DISENGAGE_AFTER := 6.0
const LEAVE_UNSEEN := 25.0
const STRAGGLE := 5.0
const WAYPOINT_REACHED := 1.4
const BRAWL_EVERY := 0.5
const ROLES_EVERY := 1.0
const FALLEN_EVERY := 0.5
const KIN_HEAR := 24.0        # a shout brings men of the same side this near to look
const CASKET_SEEN := 40.0     # metres off the church's holders see you take the casket
const SWORN_HELP := 30.0      # a party sworn to you this near a fight of yours comes to your side
const CHATTER_EVERY := Vector2(6.0, 18.0)
## Each man's habit when he thinks nobody is listening, by his voice.
const HABITS := ["whistle", "mutter", "cough", "mutter", "sniff", "mutter", "cough", "whistle"]

var scene: RaidScene
var director: RaidDirector
var raid: RaidState
var player: Player
var players: Array[Fighter] = []   # everyone the enemy hunts: you first, then the other players' bodies (co-op)
var member_of := Callable()   # (Fighter) -> a player's party member (RaidSync sets it; you alone are 0)
var brawls: Brawls
var bodies := {}     # band id -> Array (Raider or null), by member index
var _dice: Dice
var _lost := {}      # band id -> seconds the player has been out of reach
var _routes := {}    # band id -> {"dest": Vector2, "points": Array[Vector2]}
var _provoked := {}           # band id -> true once a wary or timid party has been given cause
var _casket_taken := false
var _horns: Array[Dictionary] = []   # {"who": Raider, "band", "at", "t"}: a horn about to be blown
var _horn_after := {}              # band id -> raid seconds before it may blow again
var _fallen_first := {}           # band id -> true once a man of that party of the Host has fallen
var _fallen: Array[Dictionary] = []   # {"at": Vector3, "faction", "t": raid seconds, "seen": {Raider: true}}: the dead their side may find
var _chatter_t := {}          # Raider -> seconds to his next small sound
var _brawl_t := 0.0
var _roles_t := 0.0
var _fallen_t := 0.0


func setup(raid_scene: RaidScene, dir: RaidDirector, raid_state: RaidState, you: Player) -> void:
	scene = raid_scene
	director = dir
	raid = raid_state
	player = you
	players = [you]
	_dice = Dice.new(raid.seed_value).fork("bodies")
	brawls = Brawls.new(self)
	Raider.tokens.clear()
	Raider.max_attackers = 1
	Raider.layout = MapDb.layout(raid.map_id)
	for b in director.bands:
		spawn(b)


func _exit_tree() -> void:
	Raider.layout = null
	Raider.nav = null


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
		at = Raider._open_near(at)   # nobody starts inside a wall
		var r := Muster.man(b, i, _dice, director.host.kit_stage())
		r.target = nearest_player(_ground(at))
		r.engaged = false
		r.role = roles[i]
		r.friendly = b.faction in director.lets_be
		scene.add_child(r)
		r.global_position = _ground(at) + Vector3(0, 0.1, 0)
		r.rotation.y = _dice.range_f(0.0, TAU)
		Muster.dress(r, b, i, director.bandits.gang_of(b))
		r.died.connect(_on_died.bind(b.id, i))
		r.noticed.connect(_on_noticed.bind(b.id))
		r.provoked.connect(_on_provoked.bind(b.id))
		list.append(r)
	var spare: Array = list.map(func(man: Variant) -> bool: return man != null and (man as Raider).free_hand())
	var bearer := TorchBearers.pick(spare)
	if bearer >= 0:
		(list[bearer] as Raider).carry_torch()
	bodies[b.id] = list
	spawned.emit(b)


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
		if players.size() > 1:
			_mind_the_nearest()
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
			_share_sight(list)
			_watch_for_disengage(b, list, dt)
		else:
			_walk(b, list)
			if deal:
				_tend_party(b, list)
		_report(b, list)


## Out of the fight, a party sees to its own (FieldKit): a man with nothing for his wound is handed
## it by one who has; and if its knight or its boss is hurt and none of them has anything left that
## would help him, it makes for the way out, once not one of them is still in a fight.
func _tend_party(b: Warband, list: Array) -> void:
	var men := members(b)
	for r in men:
		if r.body == null or not FieldKit.injured(r.body) or FieldKit.pick(r.meds, r.body) != null:
			continue
		for mate in men:
			var given := FieldKit.lend(r.body, mate.meds) if mate != r else null
			if given:
				r.meds.append(given)
				break
	if b.objective_kind() == "leave":
		return
	var engaged := b.engaged
	var all_meds: Array[Item] = []
	for r in men:
		all_meds.append_array(r.meds)
		engaged = engaged or r.engaged
	for i in list.size():
		var r: Raider = list[i]
		if r == null or not is_instance_valid(r) or r.dead or r.body == null:
			continue
		var head := r.kind == "knight" or (i == 0 and b.leader_rank in ["boss", "captain"])
		if head and FieldKit.must_leave(r.body, all_meds, engaged):
			b.set_objective("leave")
			director.say("%s are pulling out: %s is hurt, and they have nothing left to bind him with." % [b.called(), r.display_name], "info", b.faction)
			return


## A party in a fight shares what it sees (Senses.party_knows): while any of them sees the man
## they fight, every one of them knows where he is, and none goes off to search for him.
func _share_sight(list: Array) -> void:
	var sightings := []
	for r in list:
		if _fights(r):
			sightings.append([r.sees_target, r.target.get_instance_id()])
	for r in list:
		if not _fights(r):
			continue
		r.party_sees = Senses.party_knows(sightings, r.target.get_instance_id())
		if r.party_sees:
			r.last_seen = r.target.global_position
			r.lost_t = 0.0


static func _fights(r: Variant) -> bool:
	return r != null and is_instance_valid(r) and not r.dead and r.engaged and r.target != null and is_instance_valid(r.target)


## The parts in a fight are dealt out afresh each second: the one best placed presses, the next
## flank or hold. A man who is staggered or short of breath drops back; a captain stays in front.
func _deal_roles(b: Warband, list: Array) -> void:
	var order := []
	var score := {}
	for i in list.size():
		var r: Raider = list[i]
		if r == null or r.dead or not r.engaged:
			continue
		var s := r.global_position.distance_to(r.target.global_position if r.target and is_instance_valid(r.target) else nearest_player(r.global_position).global_position)
		if r.role == "press":
			s -= 2.5
		if r.boss_voice:
			s -= 30.0
		if r.stagger_t > 0.0 or r.stamina < r.max_stamina * 0.22:
			s += 4.5
		order.append(i)
		score[i] = s
	order.sort_custom(func(x: int, y: int) -> bool: return score[x] < score[y])
	var roles := StrategyBook.roles_in_order(b.tactic, b.units, order, b.captain(), PartyScale.most_in_a_fight(live_players().size()))
	for i in order:
		(list[i] as Raider).role = roles[i]
	Formation.deal(order.map(func(i: int) -> Raider: return list[i]), FactionDb.line_spacing(b.faction, Raider.LINE_SPACING))


## A man who breaks and runs frees himself once he is out of sight; nothing may touch him after.
func _forget_freed() -> void:
	for list: Array in bodies.values():
		for i in list.size():
			var who: Variant = list[i]
			if typeof(who) == TYPE_OBJECT and not is_instance_valid(who):
				list[i] = null


## Walk to the director's order: the leader goes to the destination, the rest keep formation,
## each by his own way round what stands between (a slot inside a wall is the open ground by it).
func _walk(b: Warband, list: Array) -> void:
	if _work_bodies(b, list):
		return
	var leader: Raider = _leader(list)
	if leader == null:
		return
	var heading := leader.global_transform.basis
	var waypoint := b.dest if Raider.nav else _next_waypoint(b, leader)   # on a walk grid each man finds his own way (Raider._way_to)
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
		if is_player(r.last_attacker) and r.global_position.distance_to(r.last_attacker.global_position) < Brawls.PROVOKED_RANGE:
			return   # you are in it: they deal with you first
		centre += r.global_position
	centre /= list.size()
	for r in list:
		r.retarget(nearest_player(r.global_position))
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


## On a map with no walk grid the leader walks a route round walls and trees (the tile map),
## replanned when the order changes.
func _next_waypoint(b: Warband, leader: Raider) -> Vector2:
	var here := leader.map_pos()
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
			if near_a_player(r.global_position, DISENGAGE_DISTANCE):
				near = true
	if not fighting:
		_lost[b.id] = DISENGAGE_AFTER
	elif near:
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
	var stance := b.stance(_provoked.get(b.id, false), director.hostile)
	if b.faction == "host":
		director.host.saw_you(b)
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
			director.say("%s have seen you: they %s." % [b.called(), StrategyBook.says(b.tactic)], "threat", b.faction)
			director.speak(Wording.sentence(b.called()), _dice.pick(Wording.SIGHTED), b.faction)
		1:
			director.say("%s square up to you and do not move." % b.called(), "info", b.faction)
			director.speak(Wording.sentence(b.called()), _dice.pick(Wording.WARNINGS), b.faction)
		2:
			director.say("%s back off with their hands wide." % b.called(), "info", b.faction)
			director.speak(Wording.sentence(b.called()), _dice.pick(Wording.PLEAS), b.faction)
	_alert_kin(b, who)


## A party of the Host will blow its horn in a while (wait, seconds; Throat adds to it): who, or
## whoever of his party still stands then (none: silenced before they could); a staggered man blows
## it when he finds his feet. One horn a party at a time (RaidHost.HORN_AGAIN). at: where they would
## tell the rest you were.
func _raise_horn(who: Raider, band_id: int, at: Vector2, wait: float) -> void:
	if raid.elapsed < float(_horn_after.get(band_id, -1.0)):
		return
	_horn_after[band_id] = raid.elapsed + wait + RaidHost.HORN_AGAIN
	_horns.append({"who": who, "band": band_id, "at": at, "t": wait + float(player.mods.get("horn_delay", 0.0))})


func _blow_horns(dt: float) -> void:
	for h: Dictionary in _horns.duplicate():
		h.t = float(h.t) - dt
		if float(h.t) > 0.0:
			continue
		var r := _horn_blower(h)
		if r == null:
			_horns.erase(h)   # silenced before they could blow it
			continue
		if r.stagger_t > 0.0:
			h.t = 0.4
			continue
		_horns.erase(h)
		var at: Vector2 = r.target.map_pos() if r.sees_target and is_instance_valid(r.target) else h.at
		Sounds.at(scene, "horn", r.global_position + Vector3.UP * 1.7, 6.0, RaidScene.HERALD_REACH)   # heard across the village (Fx knows only the sounds of a fight)
		director.host.horn(int(h.band), at)


## Who blows a raised horn: the man who raised it, or whoever of his party still stands.
func _horn_blower(h: Dictionary) -> Raider:
	var who: Variant = h.who
	if who != null and is_instance_valid(who) and not (who as Raider).dead:
		return who as Raider
	var b := director.band(int(h.band))
	if b == null:
		return null
	for r in members(b):
		if r and is_instance_valid(r) and not r.dead:
			return r
	return null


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
		_set_on(b)
	if seen:
		director.chronicle.append({"kind": "casket", "from": holder})
		director.say("%s saw you take the casket. They are coming for it." % Wording.sentence(FactionDb.called(holder)), "threat", holder)


## A wary or timid party has had enough of you: every man of it sets on you.
func _on_provoked(who: Raider, band_id: int) -> void:
	var b := director.band(band_id)
	if b == null or _provoked.get(band_id, false):
		return
	who.voice("alert", 4.0)
	_set_on(b)
	director.say("%s have had enough of you." % b.called(), "threat", b.faction)


## Every man of a party sets on you, whatever his side thinks of you, and it is not forgotten.
func _set_on(b: Warband) -> void:
	_provoked[b.id] = true
	for r in members(b):
		r.friendly = false
		r.standoff = 0
		r.engage()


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
				if b.faction == "host":   # no sooner than the dead man's own party would have
					var wait := maxf(_dice.range_f(RaidHost.HORN_DELAY.x, RaidHost.HORN_DELAY.y), float(fallen.t) + RaidHost.HORN_AFTER_FALL - raid.elapsed)
					_raise_horn(r, b.id, Vector2(at.x, at.z), wait)


## The shout carries: men of the same side near by who are not fighting come to look.
func _alert_kin(b: Warband, who: Raider) -> void:
	for other: Warband in director.bands:
		if other == b or other.engaged or other.faction != b.faction or other.band_no != b.band_no:
			continue
		for r in members(other):
			if r.global_position.distance_to(who.global_position) < KIN_HEAR:
				r.come_to_look(who.target.global_position if who.target and is_instance_valid(who.target) else nearest_player(who.global_position).global_position, 0.8, "huh")


func _on_died(who: Fighter, band_id: int, index: int) -> void:
	var b := director.band(band_id)
	if b == null:
		return
	var at := who.map_pos()
	var by_player := is_player(who.last_attacker)
	var unit := b.units[index]
	director.report_death(band_id, index, by_player, at, band_of(who.last_attacker))
	if b.faction == "host" and not _fallen_first.has(band_id):
		# the first of a party of the Host down: whoever of it still stands blows the horn in a while
		_fallen_first[band_id] = true
		_raise_horn(null, band_id, at, RaidHost.HORN_AFTER_FALL)
	if by_player:
		var member: int = member_of.call(who.last_attacker) if member_of.is_valid() else 0
		var boss := b.boss_id if index == 0 else ""
		raid.record_kill(member, unit, b.faction, boss, b.who() if index == 0 and b.leader_rank == "boss" else "")
		kill_made.emit(member, {"unit": unit, "faction": b.faction, "boss": boss})
	_drop_body(b, index, who.global_position, (who as Raider).kit if who is Raider else {}, (who as Raider).meds if who is Raider else [])
	_fallen.append({"at": who.global_position, "faction": b.faction, "t": raid.elapsed, "seen": {}})
	# the rest of the party re-forms around who is left
	if b.engaged:
		var roles := b.roles()
		var list: Array = bodies.get(band_id, [])
		for i in list.size():
			if list[i] and not list[i].dead:
				list[i].role = roles[i]
	killed.emit(b, index)


## A fallen man's body: his pockets and the dressings he did not use (meds), a boss's purse and
## keepsakes, a last man's band's haul, and the kit he wore (kit: what he was dressed in; rolled
## afresh if he never had a body).
func _drop_body(b: Warband, index: int, at3: Vector3, kit := {}, meds: Array = []) -> void:
	var unit := b.units[index]
	var items := LootRoller.roll(FactionDb.UNITS[unit].loot, raid.tier, _dice)
	for m in meds:
		items.append(m)   # the dressings he did not use (FieldKit)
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
	var gear: Dictionary = kit if not kit.is_empty() else UnitKits.roll(unit, _dice, UnitKits.overrides(b, unit, -1, director.host.kit_stage()))
	var id := raid.add_body(Vector2(at3.x, at3.z), items, label, gear)
	body_dropped.emit(id)


## Members the director killed off-stage (a fight far from you) fall where they stand.
func _drop_offstage_dead(b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and not b.alive[i]:
			_drop_body(b, i, r.global_position, r.kit, r.meds)
			_remove(r)
			list[i] = null


## A party that walked off the map: its bodies go once you can't see them.
func _leave(b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and not near_a_player(r.global_position, LEAVE_UNSEEN):
			_remove(r)
			list[i] = null


func _report(b: Warband, list: Array) -> void:
	var leader: Raider = _leader(list)
	if leader:
		director.report_position(b.id, leader.map_pos())





# ------------------------------------------------------------------ the players (co-op)

## Whether a fighter is one of the players the enemy hunts (you, or another player's body).
func is_player(f: Variant) -> bool:
	return is_instance_valid(f) and f in players


## The players still up in the ruins.
func live_players() -> Array[Fighter]:
	var out: Array[Fighter] = []
	for p in players:
		if is_instance_valid(p) and not p.dead and p.is_inside_tree() and p.visible:
			out.append(p)
	return out


## The player nearest a place (you, if none is up).
func nearest_player(at: Vector3) -> Fighter:
	var best: Fighter = null
	for p in live_players():
		if best == null or p.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = p
	return best if best else player


func near_a_player(at: Vector3, within: float) -> bool:
	return live_players().any(func(p: Fighter) -> bool: return p.global_position.distance_to(at) < within)


## Another player's body joins the hunt (or leaves it): men fighting it turn to whoever is nearest.
func add_player(f: Fighter) -> void:
	if not f in players:
		players.append(f)


func remove_player(f: Fighter) -> void:
	players.erase(f)
	for list in bodies.values():
		for r in list:
			if r and is_instance_valid(r) and r.target == f:
				r.retarget(nearest_player(r.global_position))


## With several players, each man minds whoever of them is nearest: one at his ease watches that
## one; one fighting turns to another only if the first is gone or the other is much nearer and he
## is not in the middle of a blow.
func _mind_the_nearest() -> void:
	for list in bodies.values():
		for r in list:
			if r == null or not is_instance_valid(r) or r.dead:
				continue
			var near := nearest_player(r.global_position)
			if r.target == near or (r.target and is_instance_valid(r.target) and not is_player(r.target)):
				continue
			var gone: bool = r.target == null or not is_instance_valid(r.target) or r.target.dead or not r.target.visible
			if not r.engaged or gone:
				r.retarget(near)
			elif r.state != "attack" and near.global_position.distance_to(r.global_position) < 0.6 * r.target.global_position.distance_to(r.global_position):
				r.retarget(near)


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
	return scene.ground(p.x, p.y)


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
	if is_player(f):
		return "player"
	var b := director.band(band_of(f))
	return b.who() if b else ""


## The faction of the fighter under the crosshair, for the HUD (or "").
func faction_of(f: Fighter) -> String:
	var b := director.band(band_of(f))
	return b.faction if b else ""


## Takes a body out of the world. Anyone fighting him turns back to you first, so no fighter is
## left aiming at something that no longer exists.
func _remove(r: Raider) -> void:
	for list in bodies.values():
		for other in list:
			if other and is_instance_valid(other) and other != r and other.target == r:
				other.retarget(nearest_player(other.global_position))
	r.queue_free()


# ------------------------------------------------------------------ what you hear before you see them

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
			if not near_a_player(r.global_position, 45.0):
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

