class_name SyncMen
extends SyncPart
## The host's men on the wire. On the host: each man is numbered, described to a guest who comes in,
## told of when a band spawns or a man dies, posed to the guests many times a second, and his body
## sent as it falls and again when it lies still (kept for a guest who drops in). On a guest: the
## men are puppets made from those descriptions and posed from the stream, and one the host no
## longer poses has gone (fled, walked off).

const LOST_AFTER := 2.0        # seconds: a man the host no longer poses has gone (fled, walked off)
const CORPSE_FOR := 5.0        # seconds a fallen body's bones are sent as it falls, before it is taken as lying still
const PUPPET_LIFT := Vector3(0, 0.05, 0)
const TRACE_AFTER := 1.0       # seconds after a corpse lies still that --net-trace reads where its pelvis is
const DEFAULT_SPEED := 1.0


## A body still falling on the host, its bones sent as it falls.
class Falling:
	var r: Variant      # the Raider, who may since have been freed
	var t: float        # game time he fell at
	var man := {}       # his description on the wire (WireMen.describe), or {} for a player's body

var _heard := {}         # guest: net id -> game time it was last posed
var _corpses := {}       # host: wire id -> Falling
var _fallen := {}        # host: wire id -> {"man", "pose"}: bodies lying still, for a guest who drops in


## The men of a band, by their wire ids (host).
func index(b: Warband) -> void:
	var list: Array = sync.scene.bridge.bodies.get(b.id, [])
	for i in list.size():
		var r := RaidSync.living(list[i])
		if r:
			r.net_id = RaidSync.man_id(b.id, i)
			sync.men[r.net_id] = r


func _describe(b: Warband) -> Array:
	var out := []
	var list: Array = sync.scene.bridge.bodies.get(b.id, [])
	for i in list.size():
		var r := RaidSync.living(list[i])
		if r and not r.dead:
			out.append(WireMen.describe(r, b, i, RaidSync.man_id(b.id, i)))
	return out


## A guest drops into the raid under way: the director sizes what comes for the bigger party and
## sends reinforcements (PartyScale), and the guest gets the raid.
func on_dropped_in(member: int) -> void:
	sync.scene.director.party_joined()
	send_raid(member)


## The raid for a guest who goes up (or drops in): the map and clock, every container, every man.
func send_raid(member: int) -> void:
	var p := RaidSnapshot.of(sync.scene.raid, member)
	for b: Warband in sync.scene.director.bands:
		p.men.append_array(_describe(b))
	p.fallen = _fallen.values()
	Net.send(member, "raid", p)
	Net.send(member, "look", sync.players.look())
	for m in sync.looks:
		if m != member:
			Net.send(member, "look", sync.looks[m])


func on_spawned(b: Warband) -> void:
	index(b)
	Net.to_guests("band", {"faction": b.faction, "x": b.pos.x, "z": b.pos.y, "men": _describe(b)})


func on_killed(b: Warband, i: int) -> void:
	var id := RaidSync.man_id(b.id, i)
	var r: Raider = sync.man(id)
	var at: Vector3 = r.global_position if r else Vector3.ZERO
	Net.to_guests("died", {"id": id, "x": at.x, "z": at.z})
	if r:
		_corpses[id] = _falling(r, WireMen.describe(r, b, i, id))


## A guest's body falls on the host: its bones are sent as it falls (no description: nobody drops in on it).
func player_fell(id: int, r: Raider) -> void:
	_corpses[id] = _falling(r, {})


## A body falling from now, with his description (or none).
static func _falling(r: Raider, man: Dictionary) -> Falling:
	var c := Falling.new()
	c.r = r
	c.t = r.now()
	c.man = man
	return c


## Fallen bodies as the host's ragdolls lie (host): where each one's bones are while it falls, and
## once more, surely, when it has lain still a while; kept for guests who drop in later.
func _send_corpses() -> void:
	for id in _corpses.keys():
		var c: Falling = _corpses[id]
		var r: Raider = RaidSync.living(c.r)
		if r == null:
			_corpses.erase(id)
			continue
		if not r.fell:
			continue   # still in his last stagger
		var pose := r.corpse_pose()
		if r.now() - c.t < CORPSE_FOR:
			Net.to_guests("corpse", {"id": id, "pose": pose, "still": false}, false)
			continue
		Net.to_guests("corpse", {"id": id, "pose": pose, "still": true})
		if Net.trace:
			print("CORPSE %d lies with its pelvis at %s" % [id, str(_pelvis_at(pose))])
		if not c.man.is_empty():
			_fallen[id] = {"man": c.man, "pose": pose}
		_corpses.erase(id)


## Where every man stands and what he plays (host, many times a second).
func send_poses() -> void:
	var poses := []
	sync.prune_men()
	for id in sync.men:
		var r: Raider = sync.men[id]
		if r.dead:
			continue
		var clip := ("w/" + r.state) if r.ap == null else String(r.ap.current_animation)
		poses.append({"id": id, "x": r.global_position.x, "y": r.global_position.y, "z": r.global_position.z, "yaw": r.rotation.y,
			"clip": clip, "t": r.ap.current_animation_position if r.ap and clip != "" else 0.0,
			"sp": r.ap.get_playing_speed() if r.ap and clip != "" else DEFAULT_SPEED, "g": r.guard_up,
			"hp": r.health / maxf(r.max_health, 1.0), "parts": r.body.shares() if r.body else []})
	if not poses.is_empty():
		Net.to_guests("men", {"poses": poses}, false)
	_send_corpses()


# ------------------------------------------------------------------ puppets (guest)

func make_puppet(d: Dictionary) -> void:
	var id := int(d.id)
	if sync.men.has(id) and is_instance_valid(sync.men[id]):
		return
	var r := _stand_puppet(d, PUPPET_LIFT)
	sync.men[id] = r
	_heard[id] = r.now()


## The host's man made on this machine and stood where the host has him, lifted a little off the ground.
func _stand_puppet(d: Dictionary, lift: Vector3) -> Raider:
	var r := WireMen.puppet(d)
	r.corpse_from_wire = true
	sync.scene.add_child(r)
	r.global_position = sync.scene.ground(float(d.x), float(d.z)) + lift
	r.rotation.y = float(d.yaw)
	WireMen.dress_puppet(r, d)
	return r


## A body that lay there before you came: the man as he was, lying as the host's lies.
func make_fallen(f: Dictionary) -> void:
	var d: Dictionary = f.man
	var r := _stand_puppet(d, Vector3.ZERO)
	r.lie_as(f.pose)
	sync.men[int(d.id)] = r


func on_poses(poses: Array) -> void:
	for pose in poses:
		var r: Raider = sync.man(int(pose.id))
		if r == null:
			continue
		r.take_pose(pose)
		_heard[int(pose.id)] = r.now()


## A man the host no longer poses has fled or walked off: he goes here too.
func forget_lost() -> void:
	sync.prune_men()
	for id in sync.men.keys():
		var r: Raider = sync.men[id]
		if not r.dead and r.now() - float(_heard.get(id, r.now())) > LOST_AFTER:
			sync.men.erase(id)
			r.queue_free()


## The host sends a body's bones as it falls: a guest sets it lying that way.
func on_corpse(p: Dictionary) -> void:
	var body := sync.fighter(int(p.id))
	if body is Raider:
		(body as Raider).take_corpse(p.pose)
		if Net.trace and bool(p.still):
			var r := body as Raider
			sync.get_tree().create_timer(TRACE_AFTER).timeout.connect(func() -> void:
				if is_instance_valid(r):
					print("CORPSE %d lies here with its pelvis at %s" % [int(p.id), str(r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("pelvis")).origin)]))


## Where a corpse pose (Raider.corpse_pose) puts the pelvis, in the world (--net-trace).
static func _pelvis_at(pose: Array) -> Vector3:
	var skel := Transform3D(Basis(Vector3(pose[0], pose[1], pose[2]), Vector3(pose[3], pose[4], pose[5]), Vector3(pose[6], pose[7], pose[8])),
		Vector3(pose[9], pose[10], pose[11]))
	return skel * Vector3(pose[12], pose[13], pose[14])
