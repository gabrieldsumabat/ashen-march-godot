class_name BridgeOrders
extends BridgePart
## A party at peace doing what the director tells it: the leader goes to the destination and the
## rest keep formation, each by his own way round what stands between; on a map with no walk grid
## the leader follows a route round walls and trees; after a fight the men strip the dead; and out
## of a fight the party sees to its own wounded (FieldKit) and, if its head is hurt past helping,
## makes for the way out. The leader's place goes back to the director.

const STRAGGLE := 5.0           # metres behind his slot at which a man follows the leader himself
const CATCH_UP_FAR := 3.0       # metres behind at which a man hurries
const CATCH_UP_SPEED := 1.35
const WAYPOINT_REACHED := 1.4
const STRIP_RING := Vector2(0.6, 0.0)   # where a man stands at a body he strips: this far off, turned by his number
const STRIP_TURN := 2.1
const HEAD_RANKS := ["boss", "captain"]
const SLOT_NEARER := [1.0, 0.6, 0.3]   # shares of the way out to his slot a man is stood at, the first the leader could walk straight to


## The way a party's leader walks round walls and trees, on a map with no walk grid.
class Waypoints:
	var dest: Vector2            # where it goes
	var points: Array[Vector2]   # the corners still ahead

var _routes := {}    # band id -> Waypoints


## Walk to the director's order: the leader goes to the destination, the rest keep formation,
## each by his own way round what stands between. A man's slot is a place that could be walked
## straight to from the leader: one with a wall between (the leader sits in a house, a party holds
## a yard) is drawn in toward him until none is (_slot), so nobody presses against the wall of the
## room his leader is in, or walks out of its back door to stand behind it. A party standing at its
## post (a guard, a hold's keepers, the garrison) takes its places about the post itself, not about
## its leader as he turns to look round: its men find them once and stand.
func walk(b: Warband, list: Array) -> void:
	if _work_bodies(b, list):
		return
	var leader: Raider = leader_of(list)
	if leader == null:
		return
	var at_post := b.objective_kind() == GuardObjective.KIND and b.pos.distance_to(b.post) <= Warband.ARRIVE
	var middle := bridge.ground(b.post) if at_post else leader.global_position
	var heading := Basis() if at_post else leader.global_transform.basis
	var waypoint := b.dest if FightGround.nav else _next_waypoint(b, leader)   # on a walk grid each man finds his own way (RaiderWays.toward)
	for i in list.size():
		var r: Raider = list[i]
		if r == null or r.dead:
			continue
		if r == leader:
			r.has_order = b.has_dest
			r.order_pos = bridge.ground(waypoint)
			r.order_speed = b.speed
		else:
			var off := FormationSlots.party_offset(i)
			var slot := _slot(middle, heading * Vector3(off.x, 0, off.y))
			var behind := r.global_position.distance_to(slot)
			r.has_order = true
			# far behind (a wall between them): follow the leader himself until caught up
			r.order_pos = leader.global_position if behind > STRAGGLE else slot
			r.order_speed = b.speed * (CATCH_UP_SPEED if behind > CATCH_UP_FAR else 1.0)


## A man's place by the middle of his party (its leader, or its post): out from it by his slot's
## offset, or as much of it as can be walked straight (SLOT_NEARER), so no wall stands between.
func _slot(middle: Vector3, out: Vector3) -> Vector3:
	var nav := FightGround.nav
	if nav == null:
		return middle + out
	var from := Vector2(middle.x, middle.z)
	for share: float in SLOT_NEARER:
		var slot := middle + out * share
		if nav.clear(from, Vector2(slot.x, slot.z)):
			return slot
	return middle + out * float(SLOT_NEARER[-1])


## Stripping the dead: each man goes to a body of the fight and works at it (StripObjective takes
## the pieces); the party's leader too.
func _work_bodies(b: Warband, list: Array) -> bool:
	if b.objective_kind() != "strip" or not b.arrived():
		return false
	var field := StripObjective.field(b, bridge.director)
	if field.is_empty():
		return false
	var n := 0
	for r: Raider in list:
		if r == null or r.dead:
			continue
		var c: RaidContainer = field[n % field.size()]
		r.has_order = true
		r.order_pos = bridge.ground(c.pos + STRIP_RING.rotated(n * STRIP_TURN))
		r.order_speed = b.speed
		n += 1
	return true


## On a map with no walk grid the leader walks a route round walls and trees (the tile map),
## replanned when the order changes.
func _next_waypoint(b: Warband, leader: Raider) -> Vector2:
	var here := leader.map_pos()
	var plan: Waypoints = _routes.get(b.id)
	if plan == null or plan.dest != b.dest:
		plan = Waypoints.new()
		plan.dest = b.dest
		plan.points = MapDb.layout(bridge.raid.map_id).path(here, b.dest)
		_routes[b.id] = plan
	var points := plan.points
	while points.size() > 1 and here.distance_to(points[0]) < WAYPOINT_REACHED:
		points.pop_front()
	return points[0] if not points.is_empty() else b.dest


## Out of the fight, a party sees to its own (FieldKit): a man with nothing for his wound is handed
## it by one who has; and if its knight or its boss is hurt and none of them has anything left that
## would help him, it makes for the way out, once not one of them is still in a fight.
func tend_party(b: Warband, list: Array) -> void:
	var men := bridge.members(b)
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
		if not WarbandBridge.is_up(r) or r.body == null:
			continue
		var head := r.kind == "knight" or (i == 0 and b.leader_rank in HEAD_RANKS)
		if head and FieldKit.must_leave(r.body, all_meds, engaged):
			b.set_objective("leave")
			bridge.director.say("%s are pulling out: %s is hurt, and they have nothing left to bind him with." % [b.called(), r.display_name], "info", b.faction)
			return


func report(b: Warband, list: Array) -> void:
	var leader: Raider = leader_of(list)
	if leader:
		bridge.director.report_position(b.id, leader.map_pos())


func leader_of(list: Array) -> Raider:
	for r in list:
		if r and not r.dead:
			return r
	return null
