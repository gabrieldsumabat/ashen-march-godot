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
## This node makes the bodies and keeps who is who; what the parties do is in game/raid/bridge/:
## BridgeOrders (walking and tending), BridgeFights, BridgeAlarms, BridgeDeaths, BridgeChatter.

signal body_dropped(container_id: String)
signal killed(band: Warband, index: int)
signal spawned(band: Warband)
signal kill_made(member: int, kill: Dictionary)   # a player's kill: which party member, {"unit", "faction", "boss"}

const BRAWL_EVERY := 0.5
const ROLES_EVERY := 1.0
const FALLEN_EVERY := 0.5
const SPAWN_LIFT := Vector3(0, 0.1, 0)


## A man of a party whose body was put away, as he went.
class PutAway:
	var kit: Dictionary      # what he was dressed in
	var body: Body           # his wounds
	var meds: Array[Item]    # what he carries to dress them


var scene: RaidScene
var director: RaidDirector
var raid: RaidState
var player: Player
var players: Array[Fighter] = []   # everyone the enemy hunts: you first, then the other players' bodies (co-op)
var member_of := Callable()   # (Fighter) -> a player's party member (RaidSync sets it; you alone are 0)
var brawls: Brawls
var bodies := {}     # band id -> Array (Raider or null), by member index
var dice: Dice
var orders: BridgeOrders
var fights: BridgeFights
var alarms: BridgeAlarms
var deaths: BridgeDeaths
var chatter: BridgeChatter
var _brawl := Every.new(BRAWL_EVERY)
var _roles := Every.new(ROLES_EVERY)
var _fallen := Every.new(FALLEN_EVERY)
var everywhere := false   # --all-bodies: every party has its bodies wherever it is (the old way, to measure against)
var kept := {}            # band id -> {member index: PutAway}: the men of a party whose bodies were put away
var reach := BodyRange.GAIN   # --body-range=metres: a shorter reach, standing in for a bigger map
var why_of := {}           # band id -> why it has its bodies (BodyRange.why), for --perf


func setup(raid_scene: RaidScene, dir: RaidDirector, raid_state: RaidState, you: Player) -> void:
	scene = raid_scene
	director = dir
	raid = raid_state
	player = you
	players = [you]
	dice = Dice.new(raid.seed_value).fork("bodies")
	brawls = Brawls.new(self)
	orders = BridgeOrders.new(self)
	fights = BridgeFights.new(self)
	alarms = BridgeAlarms.new(self)
	deaths = BridgeDeaths.new(self)
	chatter = BridgeChatter.new(self)
	director.war.stances_changed.connect(take_stances)
	Raider.tokens.clear()
	Raider.max_attackers = 1
	RaiderBlows.forget_learned()
	Raider.layout = MapDb.layout(raid.map_id)
	Raider.land = scene.world.land if scene.world else Relief.new()
	everywhere = Args.has("--all-bodies")
	reach = Args.number("--body-range", BodyRange.GAIN)
	for b in director.bands:
		arrive(b)


## A party has come (or the raid begins with it there): bodies if it is near a player or a foe
## (BodyRange), else the director walks it until it is.
func arrive(b: Warband) -> void:
	if everywhere or BodyRange.wants_bodies(b, false, _player_spots(), director.bands, reach, could_fight):
		spawn(b)
	else:
		b.bodily = false


## Once a second: parties come near a player or a foe get their bodies; those gone out of
## everyone's reach lose them, and are walked by the director (BodyRange).
func mind_the_range() -> void:
	director.nav = Raider.nav
	var spots := _player_spots()
	for b: Warband in director.bands:
		if b.is_gone():
			continue
		var has := bodies.has(b.id)
		var why := BodyRange.why(b, has, spots, director.bands, reach, could_fight)
		why_of[b.id] = why
		if everywhere:
			continue   # --all-bodies: why is only counted (--perf), every party keeps its bodies
		var wants := why != ""
		if wants and not has:
			spawn(b)
		elif has and not wants and not brawls.is_brawling(b.id):
			put_away(b)


## A party's living men leave the world, remembered as they are (gear, wounds, what they carry to
## dress them) for when the party is near enough to be seen again; its dead stay where they fell.
func put_away(b: Warband) -> void:
	var men: Dictionary = kept.get(b.id, {})
	var list: Array = bodies.get(b.id, [])
	for i in list.size():
		if not is_up(list[i]):
			continue
		var r: Raider = list[i]
		var went := PutAway.new()
		went.kit = r.kit
		went.body = r.body
		went.meds = r.meds
		men[i] = went
		deaths.remove(r)
	kept[b.id] = men
	bodies.erase(b.id)
	b.route.forget()
	b.bodily = false


## Whether two parties could fall on each other at all, as Brawls weighs it: hostile, and neither
## the lord's hall nor the church keeps them apart.
func could_fight(a: Warband, b: Warband) -> bool:
	return FactionDb.are_hostile(a.faction, b.faction, a.band_no, b.band_no) and director.bandits.hall_allows(a, b) and director.war.may_fall_out(a, b)


func _player_spots() -> Array[Vector2]:
	if not director.players.is_empty():
		return director.players
	var out: Array[Vector2] = []
	for p in live_players():
		out.append(Vector2(p.global_position.x, p.global_position.z))
	return out


func _exit_tree() -> void:
	Raider.layout = null
	Raider.land = Relief.new()
	Raider.eyes = PackedVector3Array()
	Raider.nav = null


func spawn(b: Warband) -> void:
	if b.is_gone():
		return
	var began := Time.get_ticks_usec()
	_stand_up(b)
	Raider.hold_a_frame()
	scene.perf.spawns += 1
	scene.perf.spawn_worst_us = maxi(scene.perf.spawn_worst_us, Time.get_ticks_usec() - began)


## Every living man of a party is built, dressed and set down where the party is.
func _stand_up(b: Warband) -> void:
	b.bodily = true
	var list := []
	var roles := b.roles()
	var was: Dictionary = kept.get(b.id, {})
	kept.erase(b.id)
	var taken := _where_men_stand()
	for i in b.units.size():
		if not b.alive[i]:
			list.append(null)
			continue
		var at := StandingRoom.near(b.pos + FormationSlots.party_offset(i), taken, RaiderWays.open_near)   # nobody starts inside a wall, or on another man
		taken.append(at)
		var r := Muster.man(b, i, dice)
		if was.has(i):
			r.kit = (was[i] as PutAway).kit   # before he stands up: his clothes are made from it
		r.target = nearest_player(ground(at))
		r.engaged = false
		r.role = roles[i]
		r.friendly = b.faction in director.lets_be
		r.home_ground = b.ground   # men who keep to their ground (the lord's hall, a hold, the castle) set on you only inside it
		scene.add_child(r)
		r.global_position = ground(at) + SPAWN_LIFT
		r.rotation.y = dice.range_f(0.0, TAU)
		Muster.dress(r, b, i, director.bandits.gang_of(b))
		if was.has(i):
			_as_he_was(r, was[i])
		r.died.connect(deaths.on_died.bind(b.id, i))
		r.noticed.connect(alarms.on_noticed.bind(b.id))
		r.provoked.connect(alarms.on_provoked.bind(b.id))
		list.append(r)
	var spare: Array = list.map(func(man: Variant) -> bool: return man != null and (man as Raider).free_hand())
	var bearer := TorchBearers.pick(spare)
	if bearer >= 0:
		(list[bearer] as Raider).carry_torch()
	bodies[b.id] = list
	spawned.emit(b)


func _physics_process(dt: float) -> void:
	var began := Time.get_ticks_usec()
	_frame(dt)
	scene.perf.bridge_us += Time.get_ticks_usec() - began


func _frame(dt: float) -> void:
	var eyes := PackedVector3Array()
	for p in live_players():
		eyes.append(p.global_position)
	Raider.eyes = eyes
	scene.perf.lap("between frames (the men, the physics, the drawing)")
	alarms.blow_horns(dt)
	scene.perf.lap("horns")
	if _fallen.passed(dt):
		alarms.find_the_fallen()
		scene.perf.lap("finding the fallen")
	if _brawl.passed(dt):
		brawls.step()
		scene.perf.lap("brawls")
	deaths.forget_freed()
	chatter.step(dt)
	scene.perf.lap("the dead forgotten, chatter")
	Raider.dusk = raid.darkness()
	Raider.raid_time = raid.elapsed
	var deal := _roles.passed(dt)
	if deal:
		_deal_round()
	for b: Warband in director.bands:
		var list: Array = bodies.get(b.id, [])
		if not list.is_empty():
			_mind_band(b, list, deal, dt)
	scene.perf.lap("the parties' orders, fights and dead")


## Once a second: a light another player carries is seen, parties near enough get their bodies,
## the sworn come to your side, and with several players each man minds the nearest.
func _deal_round() -> void:
	for p in live_players():
		if p.get("torch_out") == true:   # another player's body here has no torch of its own to tell of
			director.hear(Vector2(p.global_position.x, p.global_position.z), "light")   # the crows see a light carried in the dark
	mind_the_range()
	scene.perf.lap("who has bodies")
	fights.sworn_help()
	if players.size() > 1:
		fights.mind_the_nearest()
	scene.perf.lap("sworn help")


## A party with bodies, each physics frame: its dead fall, it keeps to its ground, it leaves, runs,
## fights or walks to its orders, and its place goes back to the director. deal: the once-a-second
## round is this frame.
func _mind_band(b: Warband, list: Array, deal: bool, dt: float) -> void:
	deaths.drop_offstage_dead(b, list)
	if deal:
		var holding := director.ground_kept(b)
		for r in list:
			if r:
				r.keeps_to = holding
				r.home_ground = b.ground
	if b.left:
		deaths.leave(b, list)
		return
	if b.breaking:
		for r in list:
			if r and not r.dead:
				r.flee()
	elif b.engaged:
		if deal:
			fights.deal_roles(b, list)
			var leader: Raider = list[0] if b.leader_rank != "" and not list.is_empty() else null
			if leader and is_up(leader):
				director.bandits.leader_hurt(b, leader.health / maxf(1.0, leader.max_health))
		fights.share_sight(list)
		fights.watch_for_disengage(b, list, dt)
	else:
		orders.walk(b, list)
		if deal:
			orders.tend_party(b, list)
	orders.report(b, list)


## A brawl it won is over: its men let go of the fight (unless you are at their throats) and it
## strips the dead before anything else (RaidDirector.after_fight). since: when the brawl began.
func fight_won(b: Warband, since: float, foe_faction := "") -> void:
	fights.fight_won(b, since, foe_faction)



## How each side of the holy war stands to you has changed in the raid (RaidWar.take_stances): the
## men of a side that lets you be watch you again, and those of one that does not are free to set on you.
func take_stances() -> void:
	for b: Warband in director.bands:
		if not b.faction in HolyWar.SIDES:
			continue
		for r: Variant in bodies.get(b.id, []):
			if r and is_instance_valid(r):
				(r as Raider).friendly = b.faction in director.lets_be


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
	var best: Fighter = Nearest.of(live_players(), at)
	return best if best else player


func near_a_player(at: Vector3, within: float) -> bool:
	return live_players().any(func(p: Fighter) -> bool: return p.global_position.distance_to(at) < within)


## Another player's body joins the hunt (or leaves it): men fighting it turn to whoever is nearest.
func add_player(f: Fighter) -> void:
	if not f in players:
		players.append(f)


func remove_player(f: Fighter) -> void:
	players.erase(f)
	turn_from(f)


## Every man aiming at someone who is gone turns to the player nearest him, so nobody is left aiming
## at something that no longer exists. but: a man left as he is (the one going himself).
func turn_from(f: Fighter, but: Raider = null) -> void:
	for list in bodies.values():
		for r in list:
			if r and is_instance_valid(r) and r != but and r.target == f:
				r.retarget(nearest_player(r.global_position))


## Whether something a party holds is a man still standing: not freed from the scene (a man who ran off
## is), not dead. Takes a Variant because a freed object cannot be put in a typed variable.
static func is_up(v: Variant) -> bool:
	return is_instance_valid(v) and v is Raider and not (v as Raider).dead


## Every man of every party still standing, party by party.
func standing() -> Array[Raider]:
	var out: Array[Raider] = []
	for list: Array in bodies.values():
		for r in list:
			if is_up(r):
				out.append(r)
	return out


## A party's living bodies.
func members(b: Warband) -> Array[Raider]:
	var out: Array[Raider] = []
	for r in bodies.get(b.id, []):
		if is_up(r):
			out.append(r)
	return out


func ground(p: Vector2) -> Vector3:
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


## Where everyone alive stands now, on the map.
func _where_men_stand() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is Fighter and not (f as Fighter).dead:
			out.append(Vector2((f as Fighter).global_position.x, (f as Fighter).global_position.z))
	return out


## A man put away comes back as he went: his wounds and what he carries to dress them.
func _as_he_was(r: Raider, was: PutAway) -> void:
	r.body = was.body
	r.meds = was.meds
	r.max_health = r.body.total_max()
	r.sync_health()
