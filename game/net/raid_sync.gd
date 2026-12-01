class_name RaidSync
extends Node
## A co-op raid kept in step between machines (docs/coop.md), added to the raid when Net is on.
## On the host: tells each guest the raid and every man standing in it, then 15 times a second where
## every man is and what he plays; deaths, cries, blows, the director's news, the clock and every
## container that changes. Each guest has a body here (an avatar, a puppet Raider) that the enemy
## sees, hunts, reads and strikes: a blow on it goes to that guest, whose own guard answers. A guest's
## blows, searches and freeings come here and are settled by the host's raid.
## On a guest: the host's men are puppets, posed from the stream; this player's state goes out 20
## times a second, its blows on a puppet go to the host, and containers and captives are asked of
## the host. Every machine shows the other players as avatars.

const POSE_EVERY := 1.0 / 15.0
const PLAYER_EVERY := 1.0 / 20.0
const LOST_AFTER := 2.0        # seconds: a man the host no longer poses has gone (fled, walked off)
const CORPSE_FOR := 5.0        # seconds a fallen body's bones are sent as it falls, before it is taken as lying still
const PIP_HEIGHT := 2.45
const SILENT_FOR := 30.0     # seconds: a guest the host has not heard from this long is not waited for

var scene: RaidScene
var host := false
var men := {}            # net id -> Raider: the host's men (on the host the real ones, on a guest puppets)
var avatars := {}        # party member -> Raider: the other players' bodies
var looks := {}          # party member -> PartyWire.LOOK, the last each sent
var _heard := {}         # guest: net id -> game time it was last posed
var _pips := {}          # guest: Raider -> its pip
var _pose_t := 0.0
var _player_t := 0.0
var _clock_t := 0.0
var _swing_n := 0
var _last_phase := 0
var _my_look := ""
var asked := ""          # guest: the container asked of the host, waiting for its answer
var _last_heard := {}    # host: member -> game time their state last came
var _corpses := {}       # host: wire id -> {"r", "t", "man"}: bodies still falling
var _fallen := {}        # host: wire id -> {"man", "pose"}: bodies lying still, for a guest who drops in


## The sync for a raid scene, when Net is on.
static func attach(raid_scene: RaidScene) -> RaidSync:
	var s := RaidSync.new()
	s.scene = raid_scene
	s.host = Net.hosting()
	raid_scene.add_child(s)
	return s


## A man's id on the wire: his band's id times 16 and his place in it.
static func man_id(band_id: int, index: int) -> int:
	return band_id * 16 + index


func _ready() -> void:
	Net.received.connect(_on_message)
	Raider.puppet_struck = _on_puppet_struck
	Raider.puppet_shoved = _on_puppet_shoved
	if host:
		Fighter.blow_heard = _on_blow_heard
		Fighter.voiced = _on_voiced
		scene.bridge.member_of = member_of
		scene.bridge.spawned.connect(_on_spawned)
		scene.bridge.killed.connect(_on_killed)
		scene.bridge.kill_made.connect(_on_kill_made)
		scene.bridge.body_dropped.connect(_on_body_dropped)
		Net.joined.connect(_on_dropped_in)
		for b: Warband in scene.director.bands:
			_index(b)
		for m in Net.guests():
			_send_raid(m)
	else:
		Net.lost_host.connect(_on_lost_host)
		for f in Game.guest_fallen:
			_make_fallen(f)
		for d in Game.guest_men:
			_make_puppet(d)
		Net.catch_up()
	_send_look()


func _exit_tree() -> void:
	Raider.puppet_struck = Callable()
	Raider.puppet_shoved = Callable()
	Fighter.blow_heard = Callable()
	Fighter.voiced = Callable()


func _physics_process(dt: float) -> void:
	_player_t += dt
	if _player_t >= PLAYER_EVERY:
		_player_t = 0.0
		_send_player()
	if host:
		_pose_t += dt
		if _pose_t >= POSE_EVERY:
			_pose_t = 0.0
			_send_poses()
		_clock_t += dt
		if _clock_t >= 1.0:
			_clock_t = 0.0
			Net.to_guests("clock", {"t": scene.raid.elapsed, "held": RaidSnapshot.held(scene.raid)})
			_send_look()
	else:
		_clock_t += dt
		if _clock_t >= 1.0:
			_clock_t = 0.0
			_forget_lost()
			_send_look()
		_update_pips()


# ------------------------------------------------------------------ the players

## A player's party member, for a fighter on the players' side (you, or an avatar).
func member_of(f: Fighter) -> int:
	if f is Raider and (f as Raider).avatar_of >= 0:
		return (f as Raider).avatar_of
	return Net.me


## Where the players still up are, for the director (you first, if you are up).
func player_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if scene.player.visible and not scene.player.dead:
		out.append(scene.player.map_pos())
	for r: Raider in avatars.values():
		if is_instance_valid(r) and not r.dead:
			out.append(r.map_pos())
	return out


## Whether any guest is still up in the ruins (the host waits for them).
func guests_up() -> bool:
	var now := scene.player.now()
	for m in Game.party.members_up():
		if not m.is_host and now - float(_last_heard.get(m.id, now)) < SILENT_FOR:
			return true
	return false


func _send_player() -> void:
	var p := scene.player
	if p == null or not p.visible:
		return
	var phase := int(p.phase)
	if (phase == Player.Phase.WINDUP and _last_phase != Player.Phase.WINDUP) or (phase == Player.Phase.STRIKE and _last_phase == Player.Phase.READY):
		_swing_n += 1
	_last_phase = phase
	var state := {"member": Net.me, "x": p.global_position.x, "y": p.global_position.y, "z": p.global_position.z,
		"yaw": p.yaw, "pitch": p.pitch, "vx": p.velocity.x, "vz": p.velocity.z, "crouch": p.crouching, "guard": p.guard_up,
		"held": p.now() - p.guard_since if p.guard_up else 0.0, "swing": _swing_n, "phase": phase,
		"windup": float(p.swing.get("windup", 0.0)), "pt": p.phase_t, "cut": "", "heavy": bool(p.swing.get("heavy", false)),
		"reach": float(p.wdef.get("view_reach", 2.2)), "dead": p.dead}
	if host:
		Net.to_guests("pl", state, false)
	else:
		Net.to_host("pl", state, false)


## What you wear and hold (PartyWire.LOOK).
func _look() -> Dictionary:
	var loadout := scene.camp.loadout
	var kit := {}
	for slot in ["weapon", "head", "body", "legs"]:
		if loadout.item_in(slot):
			kit[slot] = loadout.item_in(slot)
	if loadout.shield_in_use():
		kit["shield"] = loadout.shield_in_use()
	var g := PartyWire.gear_out(kit)
	return {"member": Net.me, "name": Net.my_name, "rig": loadout.weapon_rig(), "slots": g.slots, "kit": g.kit}


## What you wear and hold, sent again when it changes.
func _send_look() -> void:
	var look := _look()
	var sign := str(look.slots) + str(look.kit)
	if sign == _my_look:
		return
	_my_look = sign
	if host:
		Net.to_guests("look", look)
	else:
		Net.to_host("look", look)


## Another player's body, made (or made again in new kit) from their look.
func _avatar(member: int) -> Raider:
	var r: Raider = _living(avatars.get(member))
	if r and is_instance_valid(r):
		return r
	var look: Dictionary = looks.get(member, {})
	r = Muster.avatar(member, PartyWire.gear_in(look.get("slots", []), look.get("kit", [])))
	r.corpse_from_wire = not host and member != 0   # the host's ragdoll of a guest is the one that counts (the host has no body of its own)
	scene.add_child(r)
	Muster.dress_avatar(r, Net.name_of(member))
	avatars[member] = r
	if host:
		scene.bridge.add_player(r)
	return r


func _drop_avatar(member: int) -> void:
	var r: Raider = _living(avatars.get(member))
	avatars.erase(member)
	if r and is_instance_valid(r):
		if host:
			scene.bridge.remove_player(r)
		r.queue_free()


func _on_player(member: int, p: Dictionary) -> void:
	if member == Net.me:
		return
	var fresh := not avatars.has(member)
	var r := _avatar(member)
	if fresh:
		r.global_position = Vector3(float(p.x), float(p.y), float(p.z))
	if bool(p.dead):
		r.puppet_dies()
		return
	r.take_player(p)


func _on_look(member: int, p: Dictionary) -> void:
	if member == Net.me:
		return
	looks[member] = p
	var r: Raider = _living(avatars.get(member))
	if r and is_instance_valid(r) and not r.dead:
		var at := r.global_position
		_drop_avatar(member)
		_avatar(member).global_position = at


# ------------------------------------------------------------------ the host's men

## The men of a band, by their wire ids (host).
func _index(b: Warband) -> void:
	var list: Array = scene.bridge.bodies.get(b.id, [])
	for i in list.size():
		var r: Raider = list[i]
		if r and is_instance_valid(r):
			r.net_id = man_id(b.id, i)
			men[r.net_id] = r


func _describe(b: Warband) -> Array:
	var out := []
	var list: Array = scene.bridge.bodies.get(b.id, [])
	for i in list.size():
		var r: Raider = list[i]
		if r and is_instance_valid(r) and not r.dead:
			out.append(Muster.describe(r, b, i, man_id(b.id, i)))
	return out


## A guest drops into the raid under way: the director sizes what comes for the bigger party and
## sends reinforcements (PartyScale), and the guest gets the raid.
func _on_dropped_in(member: int) -> void:
	scene.director.party_joined()
	_send_raid(member)


## The raid for a guest who goes up (or drops in): the map and clock, every container, every man.
func _send_raid(member: int) -> void:
	var p := RaidSnapshot.of(scene.raid, member)
	for b: Warband in scene.director.bands:
		p.men.append_array(_describe(b))
	p.fallen = _fallen.values()
	Net.send(member, "raid", p)
	Net.send(member, "look", _look())
	for m in looks:
		if m != member:
			Net.send(member, "look", looks[m])


func _on_spawned(b: Warband) -> void:
	_index(b)
	Net.to_guests("band", {"faction": b.faction, "x": b.pos.x, "z": b.pos.y, "men": _describe(b)})


func _on_killed(b: Warband, index: int) -> void:
	var id := man_id(b.id, index)
	var r: Raider = _living(men.get(id))
	var at: Vector3 = r.global_position if r and is_instance_valid(r) else Vector3.ZERO
	Net.to_guests("died", {"id": id, "x": at.x, "z": at.z})
	if r and is_instance_valid(r):
		_corpses[id] = {"r": r, "t": r.now(), "man": Muster.describe(r, b, index, id)}


## Fallen bodies as the host's ragdolls lie (host): where each one's bones are while it falls, and
## once more, surely, when it has lain still a while; kept for guests who drop in later.
func _send_corpses() -> void:
	for id in _corpses.keys():
		var c: Dictionary = _corpses[id]
		var r: Raider = _living(c.r)
		if not is_instance_valid(r):
			_corpses.erase(id)
			continue
		if not r.fell:
			continue   # still in his last stagger
		var pose := r.corpse_pose()
		if r.now() - float(c.t) < CORPSE_FOR:
			Net.to_guests("corpse", {"id": id, "pose": pose, "still": false}, false)
			continue
		Net.to_guests("corpse", {"id": id, "pose": pose, "still": true})
		if Net.trace:
			print("CORPSE %d lies with its pelvis at %s" % [id, str(_pelvis_at(pose))])
		if c.has("man"):
			_fallen[id] = {"man": c.man, "pose": pose}
		_corpses.erase(id)


func _on_kill_made(member: int, kill: Dictionary) -> void:
	if member != Net.me:
		Net.send(member, "kill", {"unit": str(kill.unit), "faction": str(kill.faction), "boss": str(kill.boss)})


func _on_body_dropped(container_id: String) -> void:
	var c := scene.raid.container(container_id)
	if c:
		Net.to_guests("box", RaidSnapshot.box(c))


## Where every man stands and what he plays (host, many times a second).
func _send_poses() -> void:
	var poses := []
	for id in men.keys():
		var r: Raider = _living(men[id])
		if r == null or not is_instance_valid(r):
			men.erase(id)
			continue
		if r.dead:
			continue
		var clip := ("w/" + r.state) if r.ap == null else String(r.ap.current_animation)
		poses.append({"id": id, "x": r.global_position.x, "y": r.global_position.y, "z": r.global_position.z, "yaw": r.rotation.y,
			"clip": clip, "t": r.ap.current_animation_position if r.ap and clip != "" else 0.0,
			"sp": r.ap.get_playing_speed() if r.ap and clip != "" else 1.0, "g": r.guard_up, "pip": _pip_of(r),
			"hp": r.health / maxf(r.max_health, 1.0)})
	if not poses.is_empty():
		Net.to_guests("men", {"poses": poses}, false)
	_send_corpses()


## What a man's pip shows to anyone: running, fighting one of the players, fighting another, wary.
func _pip_of(r: Raider) -> String:
	if r.state == "flee":
		return "breaking"
	if r.engaged:
		return "hostile" if scene.bridge.is_player(r.target) else "wary"
	return "wary" if r.awareness > Senses.SUSPECT else "unaware"


# ------------------------------------------------------------------ puppets (guest)

func _make_puppet(d: Dictionary) -> void:
	var id := int(d.id)
	if men.has(id) and is_instance_valid(men[id]):
		return
	var r := Muster.puppet(d)
	r.corpse_from_wire = true
	scene.add_child(r)
	r.global_position = scene.ground(float(d.x), float(d.z)) + Vector3(0, 0.05, 0)
	r.rotation.y = float(d.yaw)
	Muster.dress_puppet(r, d)
	men[id] = r
	_heard[id] = r.now()
	_pips[r] = Mats.pip(r, PIP_HEIGHT if r.kind != "knight" else 2.7, Palette.AWARENESS.unaware)


## A body that lay there before you came: the man as he was, lying as the host's lies.
func _make_fallen(f: Dictionary) -> void:
	var d: Dictionary = f.man
	var r := Muster.puppet(d)
	r.corpse_from_wire = true
	scene.add_child(r)
	r.global_position = scene.ground(float(d.x), float(d.z))
	r.rotation.y = float(d.yaw)
	Muster.dress_puppet(r, d)
	r.lie_as(f.pose)
	men[int(d.id)] = r


func _on_poses(poses: Array) -> void:
	for pose in poses:
		var r: Raider = _living(men.get(int(pose.id)))
		if r == null or not is_instance_valid(r):
			continue
		r.take_pose(pose)
		_heard[int(pose.id)] = r.now()
		var pip: Variant = _pips.get(r)
		if pip and is_instance_valid(pip) and Palette.AWARENESS.has(str(pose.pip)):
			(pip as MeshInstance3D).material_override = Mats.glow(Palette.AWARENESS[str(pose.pip)])


## A man the host no longer poses has fled or walked off: he goes here too.
func _forget_lost() -> void:
	for id in men.keys():
		var r: Raider = _living(men[id])
		if r == null or not is_instance_valid(r):
			men.erase(id)
			continue
		if not r.dead and r.now() - float(_heard.get(id, r.now())) > LOST_AFTER:
			men.erase(id)
			_pips.erase(r)
			r.queue_free()


func _update_pips() -> void:
	for r in _pips.keys():
		var pip: Variant = _pips[r]
		if not is_instance_valid(r) or not is_instance_valid(pip) or r.dead:
			if is_instance_valid(pip):
				(pip as Node).queue_free()
			_pips.erase(r)
			continue
		(pip as Node3D).visible = r.global_position.distance_to(scene.player.global_position) < WarbandBridge.PIP_RANGE
		(pip as Node3D).rotation.y += 0.05


# ------------------------------------------------------------------ blows

## A blow on a puppet goes where its mind is: a guest's on the host's man ("hit"); the enemy's on a
## guest's body (on the host) to that guest ("struck").
func _on_puppet_struck(target: Raider, blow: Blow) -> void:
	var p := {"man": 0, "zone": blow.zone, "dmg": blow.damage, "heavy": blow.heavy, "crushing": blow.crushing,
		"unblockable": blow.unblockable, "kind": blow.kind, "stagger": blow.stagger_power, "pen": blow.pen}
	if target.avatar_of >= 0:
		if host and blow.from is Raider:
			p.man = (blow.from as Raider).net_id
			Net.send(target.avatar_of, "struck", p)
		return
	p.man = target.net_id
	Net.to_host("hit", p)


func _on_puppet_shoved(target: Raider, by: Fighter, dir: Vector3) -> void:
	if target.avatar_of >= 0:
		if host and by is Raider:
			Net.send(target.avatar_of, "shoved", {"man": (by as Raider).net_id, "x": dir.x, "z": dir.z})
		return
	Net.to_host("shoved", {"man": target.net_id, "x": dir.x, "z": dir.z})


## The Blow a message describes, struck by `from`.
static func _blow(from: Fighter, p: Dictionary) -> Blow:
	var blow := Blow.new(from, clampf(float(p.dmg), 0.0, 500.0), str(p.zone) if str(p.zone) in Fighter.ZONE_MULT else "chest")
	blow.heavy = bool(p.heavy)
	blow.crushing = bool(p.crushing)
	blow.unblockable = bool(p.unblockable)
	blow.kind = str(p.kind) if str(p.kind) in ["cut", "pierce", "blunt"] else "cut"
	blow.stagger_power = clampf(float(p.stagger), -1.0, 5.0)
	blow.pen = clampf(float(p.pen), 0.0, 1.0)
	return blow


## Host: a guest's blade crossed one of the men; he takes it as he would yours.
func _on_hit(member: int, p: Dictionary) -> void:
	var r: Raider = _living(men.get(int(p.man)))
	var by: Raider = _living(avatars.get(member))
	if r == null or not is_instance_valid(r) or r.dead or by == null or not is_instance_valid(by):
		return
	if r.global_position.distance_to(by.global_position) > 6.0:
		return   # nobody reaches that far: a stale or made-up blow
	r.receive_blow(_blow(by, p))


## Guest: a man's blow reached you on the host's machine; your own guard answers it.
func _on_struck(p: Dictionary) -> void:
	var from: Raider = _living(men.get(int(p.man)))
	if from == null or not is_instance_valid(from) or scene.player.dead:
		return
	var result := scene.player.receive_blow(_blow(from, p))
	Net.to_host("struck_back", {"man": int(p.man), "result": result})


## Host: how a guest's guard took a man's blow: parried, he reels.
func _on_struck_back(p: Dictionary) -> void:
	var r: Raider = _living(men.get(int(p.man)))
	if r == null or not is_instance_valid(r) or r.dead:
		return
	if str(p.result) == "parry":
		r.say("Parried")
		r.stagger(0.8, 2.0)


func _on_shoved(member: int, p: Dictionary) -> void:
	var dir := Vector3(float(p.x), 0.0, float(p.z)).normalized()
	if host:
		var r: Raider = _living(men.get(int(p.man)))
		var by: Raider = _living(avatars.get(member))
		if r and is_instance_valid(r) and by and is_instance_valid(by) and r.global_position.distance_to(by.global_position) < 4.0:
			r.take_shove(by, dir)
	else:
		var from: Raider = _living(men.get(int(p.man)))
		if from and is_instance_valid(from):
			scene.player.take_shove(from, dir)


## Host: a blow landed on someone here; the guests see the blood or hear the steel.
func _on_blow_heard(f: Fighter, _blow: Blow, result: String) -> void:
	var id := 0
	if f == scene.player:
		id = -(Net.me + 1)
	elif f is Raider and men.has((f as Raider).net_id) and men[(f as Raider).net_id] == f:
		id = (f as Raider).net_id
	else:
		return
	var at := f.global_position + Vector3.UP * 1.3
	Net.to_guests("blow", {"id": id, "result": result, "x": at.x, "y": at.y, "z": at.z}, false)


func _on_voiced(f: Fighter, kind: String) -> void:
	if f is Raider and not (f as Raider).puppet and men.get((f as Raider).net_id) == f:
		Net.to_guests("voice", {"id": (f as Raider).net_id, "line": kind}, false)
	elif f == scene.player:
		Net.to_guests("voice", {"id": -(Net.me + 1), "line": kind}, false)


## Guest: blood or steel where the host says a blow landed.
func _show_blow(p: Dictionary) -> void:
	var at := Vector3(float(p.x), float(p.y), float(p.z))
	var who := _fighter(int(p.id))
	match str(p.result):
		"hit", "guardbreak":
			Fx.blood(scene, at, Vector3.UP * 0.4, 14)
			Fx.sound(scene, Fx.blow_on(who.armor if who else "none"), at, 0.0)
		"block", "parry", "glance", "guarddown":
			Fx.sound(scene, "clang", at, 0.0)
			Fx.sparks(scene, at, Vector3.UP, 14)


## The fighter a wire id names: a man (0 and up) or a player's body (-(member + 1)).
func _fighter(id: int) -> Fighter:
	if id < 0:
		var member := -id - 1
		return scene.player if member == Net.me else avatars.get(member)
	return men.get(id)


# ------------------------------------------------------------------ containers and captives

## Guest: asks the host to search a container (the keys you carry may open its lock).
func ask_open(container_id: String) -> void:
	if asked != "":
		return
	asked = container_id
	Net.to_host("open", {"container": container_id, "keys": scene.camp.loadout.carrier_view(scene.camp.coin).get("keys", [])})


## Guest: done searching; what is left goes back to the host.
func closed(c: RaidContainer) -> void:
	var g := PartyWire.gear_out(c.gear)
	Net.to_host("close", {"container": c.id, "grid": c.grid.to_dict(), "slots": g.slots, "gear": g.kit})


func ask_free(key: String) -> void:
	Net.to_host("free", {"captive": key})


func _on_open(member: int, p: Dictionary) -> void:
	var raid := scene.raid
	var res := raid.open_container(str(p.container), member, {"keys": p.keys, "coin": 0, "heavy": false})
	if res.ok:
		Net.send(member, "box", RaidSnapshot.box(raid.container(str(p.container))))
		scene.refresh_prop(str(p.container))
	Net.send(member, "opened", {"container": str(p.container), "ok": res.ok, "why": str(res.reason), "key": str(res.get("used_key", ""))})


func _on_close(member: int, p: Dictionary) -> void:
	var c := scene.raid.container(str(p.container))
	if c == null or c.claimed_by != member:
		return
	RaidSnapshot.take_contents(c, p.grid, p.slots, p.gear)
	scene.raid.release_container(c.id, member)
	scene.refresh_prop(c.id)
	Net.to_guests("box", RaidSnapshot.box(c))


func _on_box(p: Dictionary) -> void:
	var known := scene.raid.containers.has(str(p.id))
	var open := scene.loot.visible and scene.loot.container and scene.loot.container.id == str(p.id)
	if open:
		return   # yours while you search it: what you leave goes back when you close it
	var c := RaidSnapshot.take_box(scene.raid, p)
	if known:
		scene.refresh_prop(c.id)
	else:
		scene.add_body_prop(c)


func _on_opened(p: Dictionary) -> void:
	if str(p.container) != asked:
		return
	asked = ""
	if bool(p.ok):
		scene.opened_by_host(str(p.container), str(p.key))
	else:
		scene.hud.notice(str(p.why), "threat")


# ------------------------------------------------------------------ the rest

func _on_message(member: int, kind: String, p: Dictionary) -> void:
	match kind:
		"pl":
			if host:
				_last_heard[member] = scene.player.now()
			_on_player(member if host else int(p.member), p)
			if host:
				Net.to_guests("pl", p.merged({"member": member}, true), false, member)
		"look":
			var look: Dictionary = p.merged({"member": member}, true) if host else p
			_on_look(int(look.member), look)
			if host:
				Net.to_guests("look", look, true, member)
		"gone":
			_drop_avatar(int(p.member))
			if host:
				Net.to_guests("gone", p, true, member)
		"out":
			_on_out(member, p)
		"hit":
			if host:
				_on_hit(member, p)
		"struck":
			if not host:
				_on_struck(p)
		"struck_back":
			if host:
				_on_struck_back(p)
		"shoved":
			_on_shoved(member, p)
		"open":
			if host:
				_on_open(member, p)
		"close":
			if host:
				_on_close(member, p)
		"free":
			if host:
				scene.free_captive_for(str(p.captive), member)
				Net.to_guests("freed", {"captive": str(p.captive), "by": member})
		_:
			if not host:
				_guest_heard(kind, p)


func _guest_heard(kind: String, p: Dictionary) -> void:
	match kind:
		"men":
			_on_poses(p.poses)
		"band":
			scene.herald_at(str(p.faction), Vector2(float(p.x), float(p.z)), p.men.size())
			for d in p.men:
				_make_puppet(d)
		"died":
			var f := _fighter(int(p.id))
			if f is Raider:
				(f as Raider).puppet_dies()
		"corpse":
			var body := _fighter(int(p.id))
			if body is Raider:
				(body as Raider).take_corpse(p.pose)
				if Net.trace and bool(p.still):
					var r := body as Raider
					get_tree().create_timer(1.0).timeout.connect(func() -> void:
						if is_instance_valid(r):
							print("CORPSE %d lies here with its pelvis at %s" % [int(p.id), str(r.skel.global_transform * r.skel.get_bone_global_pose(r.skel.find_bone("pelvis")).origin)]))
		"voice":
			var f := _fighter(int(p.id))
			if f and f != scene.player:
				f.voice(str(p.line))
		"blow":
			if int(p.id) != -(Net.me + 1):
				_show_blow(p)
		"say":
			scene.hud.speak(str(p.who), str(p.line), str(p.faction))
		"clock":
			scene.raid.elapsed = clampf(float(p.t), 0.0, scene.raid.duration)
			RaidSnapshot.take_held(scene.raid, p.held)
		"box":
			_on_box(p)
		"opened":
			_on_opened(p)
		"freed":
			scene.captive_freed(str(p.captive), int(p.by))
		"kill":
			scene.raid.record_kill(Net.me, str(p.unit), str(p.faction), str(p.boss))


## Someone got out or fell: their body goes (falls) here, and the rest hear it.
func _on_out(member: int, p: Dictionary) -> void:
	if not host:
		return
	Game.party.mark_out(member, str(p.outcome))
	var r: Raider = _living(avatars.get(member))
	if str(p.outcome) == "died" and r and is_instance_valid(r):
		r.puppet_dies()
		scene.bridge.remove_player(r)
		Net.to_guests("died", {"id": -(member + 1), "x": r.global_position.x, "z": r.global_position.z}, true, member)
		_corpses[-(member + 1)] = {"r": r, "t": r.now()}
	else:
		_drop_avatar(member)
		Net.to_guests("gone", {"member": member}, true, member)


## You are out (host or guest): the others see you go or fall.
func tell_out(outcome: String, exit_id: String) -> void:
	if host:
		Game.party.mark_out(Net.me, outcome)
		if outcome == "died":
			Net.to_guests("died", {"id": -(Net.me + 1), "x": scene.player.global_position.x, "z": scene.player.global_position.z})
		else:
			Net.to_guests("gone", {"member": Net.me})
	else:
		Net.to_host("out", {"outcome": outcome, "exit": exit_id})


func _on_lost_host() -> void:
	scene.host_gone()


## A man (or a player's body) looked up by id, or null if he is gone from the scene: one who fled or
## walked off is freed, and a freed body must not be touched.
static func _living(v: Variant) -> Raider:
	return v as Raider if is_instance_valid(v) else null


## Where a corpse pose (Raider.corpse_pose) puts the pelvis, in the world (--net-trace).
static func _pelvis_at(pose: Array) -> Vector3:
	var skel := Transform3D(Basis(Vector3(pose[0], pose[1], pose[2]), Vector3(pose[3], pose[4], pose[5]), Vector3(pose[6], pose[7], pose[8])),
		Vector3(pose[9], pose[10], pose[11]))
	return skel * Vector3(pose[12], pose[13], pose[14])
