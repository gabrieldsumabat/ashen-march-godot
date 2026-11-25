class_name BladeSweep
extends RefCounted
## Swept-edge hit detection: each physics frame, rays from where points along the blade were
## to where they are now. A blow lands only where the steel actually passes, so wind-ups and
## follow-throughs need no hand-tuned hit windows.

const POINTS := 6

var owner_fighter: Fighter
var sword: Sword
var reach_extend := 0.0
var _prev: PackedVector3Array = []
var _hit: Dictionary = {}
var active := false


func _init(fighter: Fighter, s: Sword, extend := 0.0) -> void:
	owner_fighter = fighter
	sword = s
	reach_extend = extend


var _exclude: Array[RID] = []


func begin() -> void:
	active = true
	_hit.clear()
	_prev = _points()
	# our own body and our allies' bodies are not in the way
	_exclude.clear()
	for f in owner_fighter.get_tree().get_nodes_in_group("fighters"):
		if f == owner_fighter or (f as Fighter).team == owner_fighter.team:
			_exclude.append_array((f as Fighter).hitbox_rids)


func end() -> void:
	active = false


func _points() -> PackedVector3Array:
	var b := sword.base_point()
	var t := sword.tip_point(reach_extend)
	var out := PackedVector3Array()
	for i in POINTS:
		out.append(b.lerp(t, float(i) / float(POINTS - 1)))
	return out


## First-person mode: rays are cast from the eye through the visible blade, out to view_reach, so a
## blow lands where the player sees the steel cross an enemy (as in Vermintide), not only where the
## camera-held model physically touches.
var eye: Node3D
var view_reach := 0.0


func _view_hits(space: PhysicsDirectSpaceState3D, prev: PackedVector3Array, cur: PackedVector3Array, found: Array) -> void:
	var origin := eye.global_position
	for s in 4:   # sub-steps between last frame and this one, so a fast cut leaves no gaps
		var k := (s + 1) / 4.0
		for i in POINTS:
			var through := prev[i].lerp(cur[i], k)
			var dir := (through - origin).normalized()
			var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * view_reach, Fighter.LAYER_HITBOXES)
			q.collide_with_areas = true
			q.collide_with_bodies = false
			q.exclude = _exclude
			var r := space.intersect_ray(q)
			if r.is_empty():
				continue
			var area: Object = r.collider
			if not area.has_meta("fighter"):
				continue
			var f: Fighter = area.get_meta("fighter")
			if f == owner_fighter or f.dead or _hit.has(f):
				continue
			_hit[f] = true
			found.append({"fighter": f, "zone": area.get_meta("zone"), "point": r.position})


## Returns [{fighter, zone, point}] for new contacts this frame.
func step(space: PhysicsDirectSpaceState3D) -> Array:
	var found: Array = []
	if not active:
		return found
	var cur := _points()
	if eye and view_reach > 0.0:
		_view_hits(space, _prev, cur, found)
	for i in POINTS:
		var q := PhysicsRayQueryParameters3D.create(_prev[i], cur[i], Fighter.LAYER_HITBOXES)
		q.collide_with_areas = true
		q.collide_with_bodies = false
		q.hit_from_inside = true
		q.exclude = _exclude
		var r := space.intersect_ray(q)
		if r.is_empty():
			continue
		var area: Object = r.collider
		if not area.has_meta("fighter"):
			continue
		var f: Fighter = area.get_meta("fighter")
		if f == owner_fighter or f.dead or _hit.has(f):
			continue
		_hit[f] = true
		found.append({"fighter": f, "zone": area.get_meta("zone"), "point": r.position})
	_prev = cur
	return found
