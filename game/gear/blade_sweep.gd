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
var _prev_view: PackedVector3Array = []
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
	_prev_view = _view_points()
	# our own body and our allies' bodies are not in the way
	_exclude.clear()
	for f in owner_fighter.get_tree().get_nodes_in_group("fighters"):
		if owner_fighter.spares(f as Fighter):
			_exclude.append_array((f as Fighter).hitbox_rids)


func end() -> void:
	active = false


func _points() -> PackedVector3Array:
	var b := _seen(sword.base_point())
	var t := _seen(sword.tip_point(reach_extend))
	var out := PackedVector3Array()
	for i in POINTS:
		out.append(b.lerp(t, float(i) / float(POINTS - 1)))
	return out


## The weapon from the fist to the tip, for the rays from the eye.
func _view_points() -> PackedVector3Array:
	var b := _seen(sword.global_position)
	var t := _seen(sword.tip_point(reach_extend))
	var out := PackedVector3Array()
	for i in POINTS:
		out.append(b.lerp(t, float(i) / float(POINTS - 1)))
	return out


## First-person mode: rays are cast from the eye through the visible weapon, out to view_reach, so a
## blow lands where the player sees it cross an enemy (as in Vermintide), not only where the
## camera-held model physically touches. The rays run along the whole weapon from the fist to the
## tip: an axe head or the end of a pole can pass just over a man's head while the haft sweeps
## right across him, and it is the weapon he sees cross him.
var eye: Node3D
var view_reach := 0.0
var lens := false   # the weapon is drawn through a lens of its own (ViewModel): it is where it is seen to be


## Where a point of the weapon is taken to be: where it is, or for a weapon drawn through its own
## lens, where the eye's camera shows it (ViewHold.seen_at).
func _seen(point: Vector3) -> Vector3:
	var camera := eye as Camera3D
	if not lens or camera == null:
		return point
	return camera.global_transform * ViewHold.seen_at(camera.global_transform.affine_inverse() * point, camera.fov)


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
			_record(space.intersect_ray(q), found)


## Returns [{fighter, zone, part, point, again}] for new contacts this frame: each part of each
## man the weapon crosses, once, in the order it crosses them.
func step(space: PhysicsDirectSpaceState3D) -> Array:
	var found: Array = []
	if not active:
		return found
	var cur := _points()
	if eye and view_reach > 0.0:
		var cur_view := _view_points()
		_view_hits(space, _prev_view, cur_view, found)
		_prev_view = cur_view
	for i in POINTS:
		var q := PhysicsRayQueryParameters3D.create(_prev[i], cur[i], Fighter.LAYER_HITBOXES)
		q.collide_with_areas = true
		q.collide_with_bodies = false
		q.hit_from_inside = true
		q.exclude = _exclude
		_record(space.intersect_ray(q), found)
	_prev = cur
	return found


## A ray's hit, if it struck a fighter, or a part of one, this blow has not yet struck: added to
## found. "again": he was struck already, and this is another part of him the weapon goes on into.
func _record(r: Dictionary, found: Array) -> void:
	if r.is_empty():
		return
	var area: Object = r.collider
	if not area.has_meta("fighter"):
		return
	var f: Fighter = area.get_meta("fighter")
	if f == owner_fighter or f.dead:
		return
	var part := str(area.get_meta("part", ""))
	var again := _hit.has(f)
	if again and (part == "" or (_hit[f] as Dictionary).has(part)):
		return
	if not again:
		_hit[f] = {}
	_hit[f][part] = true
	found.append({"fighter": f, "zone": area.get_meta("zone"), "part": part, "point": r.position, "again": again})
