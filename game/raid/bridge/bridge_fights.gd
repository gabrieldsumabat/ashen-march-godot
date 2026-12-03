class_name BridgeFights
extends RefCounted
## A party in a fight: what it shares of what it sees, the parts dealt out afresh each second (press,
## flank, hold), when it gives the fight up, how a brawl it won ends, the sworn parties that come to
## your side, and, with several players, whom each man minds.

const DISENGAGE_DISTANCE := 32.0
const DISENGAGE_AFTER := 6.0
const SWORN_HELP := 30.0      # a party sworn to you this near a fight of yours comes to your side
const PRESS_BONUS := 2.5      # a man already pressing keeps the part: his distance counts this much less
const BOSS_BONUS := 30.0      # a captain stays in front
const WINDED_SHARE := 0.22    # a man with less than this share of his breath drops back
const DROP_BACK := 4.5
const NEARER_BY := 0.6        # one fighting turns to another player only if he is this much nearer than the first

var bridge: WarbandBridge
var _lost := {}      # band id -> seconds the player has been out of reach


func _init(owner_bridge: WarbandBridge) -> void:
	bridge = owner_bridge


static func _fights(r: Variant) -> bool:
	return WarbandBridge.is_up(r) and r.engaged and r.target != null and is_instance_valid(r.target)


## A party in a fight shares what it sees (Senses.party_knows): while any of them sees the man
## they fight, every one of them knows where he is, and none goes off to search for him.
func share_sight(list: Array) -> void:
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


## The parts in a fight are dealt out afresh each second: the one best placed presses, the next
## flank or hold. A man who is staggered or short of breath drops back; a captain stays in front.
func deal_roles(b: Warband, list: Array) -> void:
	var order := []
	var score := {}
	for i in list.size():
		var r: Raider = list[i]
		if r == null or r.dead or not r.engaged:
			continue
		var s := r.global_position.distance_to(r.target.global_position if r.target and is_instance_valid(r.target) else bridge.nearest_player(r.global_position).global_position)
		if r.role == CombatRole.PRESS:
			s -= PRESS_BONUS
		if r.boss_voice:
			s -= BOSS_BONUS
		if r.stagger_t > 0.0 or r.stamina < r.max_stamina * WINDED_SHARE:
			s += DROP_BACK
		order.append(i)
		score[i] = s
	order.sort_custom(func(x: int, y: int) -> bool: return score[x] < score[y])
	var most := b.units.size() if bridge.brawls.is_brawling(b.id) else PartyScale.most_in_a_fight(bridge.live_players().size())   # against another party every man fights; against you they take turns
	var roles := StrategyBook.roles_in_order(b.tactic, b.units, order, b.captain(), most)
	for i in order:
		(list[i] as Raider).role = roles[i]
	var men: Array[Raider] = []
	for i in order:
		men.append(list[i])
	PartyFight.shape(men)   # near the knight; a royal mamluk waits his moment, then duels
	var spacing := GangStyles.spacing(b.style, Raider.LINE_SPACING) if b.style != "" else FactionDb.line_spacing(b.faction, Raider.LINE_SPACING)
	Formation.deal(order.map(func(i: int) -> Raider: return list[i]), spacing)


## A party gives up the fight when it has lost you: every man of it has gone to look for you
## instead (RaiderSenses.hunt_lost), or you are far off for a while.
func watch_for_disengage(b: Warband, list: Array, dt: float) -> void:
	if bridge.brawls.is_brawling(b.id):
		_lost[b.id] = 0.0
		return
	var near := false
	var fighting := false
	for r in list:
		if r and not r.dead:
			fighting = fighting or r.engaged
			if bridge.near_a_player(r.global_position, DISENGAGE_DISTANCE):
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
	bridge.director.report_engaged(b.id, false)


## A brawl it won is over: its men let go of the fight (unless you are at their throats) and it
## strips the dead before anything else (RaidDirector.after_fight). since: when the brawl began.
func fight_won(b: Warband, since: float, foe_faction := "") -> void:
	var list := bridge.members(b)
	if list.is_empty():
		return
	var centre := Vector3.ZERO
	for r in list:
		if bridge.is_player(r.last_attacker) and r.global_position.distance_to(r.last_attacker.global_position) < Brawls.PROVOKED_RANGE:
			return   # you are in it: they deal with you first
		centre += r.global_position
	centre /= list.size()
	for r in list:
		r.retarget(bridge.nearest_player(r.global_position))
		r.dueling = false
		r.disengage()
	bridge.director.report_engaged(b.id, false)
	bridge.director.after_fight(b, Vector2(centre.x, centre.z), since, 0.0, foe_faction)


## A side sworn to you that sees you fighting comes to your side: a party of it near by falls on the
## party you are fighting (Brawls.join).
func sworn_help() -> void:
	var director := bridge.director
	var brawls := bridge.brawls
	if director.sworn.is_empty():
		return
	for ally: Warband in director.bands:
		if ally.is_gone() or ally.engaged or ally.breaking or not (ally.faction in director.sworn) or brawls.is_brawling(ally.id):
			continue
		for foe: Warband in director.bands:
			if foe == ally or foe.is_gone() or not foe.engaged or brawls.is_brawling(foe.id) or not FactionDb.are_hostile(ally.faction, foe.faction, ally.band_no, foe.band_no) or not director.church.may_fall_out(ally, foe):
				continue
			if foe.pos.distance_to(ally.pos) <= SWORN_HELP:
				brawls.join(ally, foe)
				break


## With several players, each man minds whoever of them is nearest: one at his ease watches that
## one; one fighting turns to another only if the first is gone or the other is much nearer and he
## is not in the middle of a blow.
func mind_the_nearest() -> void:
	for list in bridge.bodies.values():
		for r in list:
			if not WarbandBridge.is_up(r):
				continue
			var near := bridge.nearest_player(r.global_position)
			if r.target == near or (r.target and is_instance_valid(r.target) and not bridge.is_player(r.target)):
				continue
			var gone: bool = r.target == null or not is_instance_valid(r.target) or r.target.dead or not r.target.visible
			if not r.engaged or gone:
				r.retarget(near)
			elif r.state != RaiderState.ATTACK and near.global_position.distance_to(r.global_position) < NEARER_BY * r.target.global_position.distance_to(r.global_position):
				r.retarget(near)
