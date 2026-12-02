class_name SyncPlayers
extends RefCounted
## The players in a co-op raid: where you are and what you play, sent to the others many times a
## second; what you wear and hold, sent again when it changes; and the other players' bodies
## (avatars) that every machine shows and the enemy hunts, made and dressed from what they sent.

const SILENT_FOR := 30.0     # seconds: a guest the host has not heard from this long is not waited for
const DEFAULT_REACH := 2.2
const LOOK_SLOTS := ["weapon", "head", "body", "legs"]

var sync: RaidSync
var last_heard := {}    # host: member -> game time their state last came
var _left := {}         # members out of the raid (got out, fell or dropped): what still comes from them is late
var _swing_n := 0
var _last_phase := 0
var _my_look := ""


func _init(owner_sync: RaidSync) -> void:
	sync = owner_sync


## A player's party member, for a fighter on the players' side (you, or an avatar).
func member_of(f: Fighter) -> int:
	if f is Raider and (f as Raider).avatar_of >= 0:
		return (f as Raider).avatar_of
	return Net.me


## Where the players still up are, for the director (you first, if you are up).
func player_spots() -> Array[Vector2]:
	var player := sync.scene.player
	var out: Array[Vector2] = []
	if player.visible and not player.dead:
		out.append(player.map_pos())
	for r: Raider in sync.avatars.values():
		if is_instance_valid(r) and not r.dead:
			out.append(r.map_pos())
	return out


## Whether any guest is still up in the ruins (the host waits for them).
func guests_up() -> bool:
	var now := sync.scene.player.now()
	for m in Game.party.members_up():
		if not m.is_host and now - float(last_heard.get(m.id, now)) < SILENT_FOR:
			return true
	return false


func send_player() -> void:
	var p := sync.scene.player
	if p == null or not p.visible or sync.scene.ending != "":
		return
	var phase := int(p.phase)
	if (phase == Player.Phase.WINDUP and _last_phase != Player.Phase.WINDUP) or (phase == Player.Phase.STRIKE and _last_phase == Player.Phase.READY):
		_swing_n += 1
	_last_phase = phase
	var state := {"member": Net.me, "x": p.global_position.x, "y": p.global_position.y, "z": p.global_position.z,
		"yaw": p.yaw, "pitch": p.pitch, "vx": p.velocity.x, "vz": p.velocity.z, "crouch": p.crouching, "guard": p.guard_up,
		"held": p.now() - p.guard_since if p.guard_up else 0.0, "swing": _swing_n, "phase": phase,
		"windup": float(p.swing.get("windup", 0.0)), "pt": p.phase_t, "cut": "", "heavy": bool(p.swing.get("heavy", false)),
		"reach": float(p.wdef.get("view_reach", DEFAULT_REACH)), "dead": p.dead}
	if sync.host:
		Net.to_guests("pl", state, false)
	else:
		Net.to_host("pl", state, false)


## What you wear and hold (PartyWire.LOOK).
func look() -> Dictionary:
	var loadout := sync.scene.camp.loadout
	var kit := {}
	for slot in LOOK_SLOTS:
		if loadout.item_in(slot):
			kit[slot] = loadout.item_in(slot)
	if loadout.shield_in_use():
		kit["shield"] = loadout.shield_in_use()
	var g := PartyWire.gear_out(kit)
	return {"member": Net.me, "name": Net.my_name, "rig": loadout.weapon_rig(), "slots": g.slots, "kit": g.kit}


## What you wear and hold, sent again when it changes.
func send_look() -> void:
	var mine := look()
	var sign := str(mine.slots) + str(mine.kit)
	if sign == _my_look:
		return
	_my_look = sign
	if sync.host:
		Net.to_guests("look", mine)
	else:
		Net.to_host("look", mine)


## Another player's body, made (or made again in new kit) from their look.
func avatar(member: int) -> Raider:
	var r: Raider = RaidSync.living(sync.avatars.get(member))
	if r:
		return r
	var seen: Dictionary = sync.looks.get(member, {})
	r = WireMen.avatar(member, PartyWire.gear_in(seen.get("slots", []), seen.get("kit", [])))
	r.corpse_from_wire = not sync.host and member != 0   # the host's ragdoll of a guest is the one that counts (the host has no body of its own)
	sync.scene.add_child(r)
	WireMen.dress_avatar(r, Net.name_of(member))
	sync.avatars[member] = r
	if sync.host:
		sync.scene.bridge.add_player(r)
	return r


## A member is out of the raid: whatever they were searching is free again (host), their avatar
## goes (unless their body stays where they fell), and their late updates, which travel unreliably
## behind the word that they left, no longer bring it back.
func leave(member: int, body_stays := false) -> void:
	_left[member] = true
	if sync.host:
		for id in sync.scene.raid.release_all(member):
			sync.scene.refresh_prop(id)
	if not body_stays:
		drop_avatar(member)


func drop_avatar(member: int) -> void:
	var r: Raider = RaidSync.living(sync.avatars.get(member))
	sync.avatars.erase(member)
	if r:
		if sync.host:
			sync.scene.bridge.remove_player(r)
		r.queue_free()


func on_player(member: int, p: Dictionary) -> void:
	if member == Net.me or _left.has(member):
		return
	var fresh := not sync.avatars.has(member)
	var r := avatar(member)
	if fresh:
		r.global_position = Vector3(float(p.x), float(p.y), float(p.z))
	if bool(p.dead):
		r.puppet_dies()
		return
	r.take_player(p)


func on_look(member: int, p: Dictionary) -> void:
	if member == Net.me or _left.has(member):
		return
	sync.looks[member] = p
	var r: Raider = RaidSync.living(sync.avatars.get(member))
	if r and not r.dead:
		var at := r.global_position
		drop_avatar(member)
		avatar(member).global_position = at
