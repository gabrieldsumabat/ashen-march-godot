class_name RaidSync
extends Node
## A co-op raid kept in step between machines (docs/raids-and-survival.md, "Co-op"), added to the raid when Net is on.
## On the host: tells each guest the raid and every man standing in it, then 15 times a second where
## every man is and what he plays; deaths, cries, blows, the director's news, the clock and every
## container that changes. Each guest has a body here (an avatar, a puppet Raider) that the enemy
## sees, hunts, reads and strikes: a blow on it goes to that guest, whose own guard answers. A guest's
## blows, searches and freeings come here and are settled by the host's raid.
## On a guest: the host's men are puppets, posed from the stream; this player's state goes out 20
## times a second, its blows on a puppet go to the host, and containers and captives are asked of
## the host. Every machine shows the other players as avatars.
## This node holds who is who, times the sending and sorts the messages; the work is in
## game/net/sync/: SyncPlayers, SyncMen, SyncBlows and SyncContainers.

const POSE_EVERY := 1.0 / 15.0
const PLAYER_EVERY := 1.0 / 20.0
const CLOCK_EVERY := 1.0
const MAN_ID_STRIDE := 16      # a man's wire id is his band's id times this and his place in it

var scene: RaidScene
var host := false
var men := {}            # net id -> Raider: the host's men (on the host the real ones, on a guest puppets)
var avatars := {}        # party member -> Raider: the other players' bodies
var looks := {}          # party member -> PartyWire.LOOK, the last each sent
var loaded := {}         # host: party member -> true once it has said it has built the raid (PartyReady)
var go := false          # guest: the host has said the raid begins
var players: SyncPlayers
var host_men: SyncMen
var blows: SyncBlows
var containers: SyncContainers
var _pose_t := 0.0
var _player_t := 0.0
var _clock_t := 0.0


## The sync for a raid scene, when Net is on.
static func attach(raid_scene: RaidScene) -> RaidSync:
	var s := RaidSync.new()
	s.scene = raid_scene
	s.host = Net.hosting()
	raid_scene.add_child(s)
	return s


## A man's id on the wire: his band's id times 16 and his place in it.
static func man_id(band_id: int, index: int) -> int:
	return band_id * MAN_ID_STRIDE + index


## The band a man's wire id names (the inverse of man_id).
static func band_of(id: int) -> int:
	return id / MAN_ID_STRIDE


## His place in his band.
static func place_of(id: int) -> int:
	return id % MAN_ID_STRIDE


## A player's body on the wire: below zero, so no man's id (0 and up) is it.
static func body_id(member: int) -> int:
	return -(member + 1)


## The party member whose body a wire id (below zero) names.
static func member_of_body(id: int) -> int:
	return -id - 1


## A man (or a player's body) looked up by id, or null if he is gone from the scene: one who fled or
## walked off is freed, and a freed body must not be touched.
static func living(v: Variant) -> Raider:
	return v as Raider if is_instance_valid(v) else null


func _ready() -> void:
	players = SyncPlayers.new(self)
	host_men = SyncMen.new(self)
	blows = SyncBlows.new(self)
	containers = SyncContainers.new(self)
	Net.received.connect(_on_message)
	Raider.puppet_struck = blows.on_puppet_struck
	Raider.puppet_shoved = blows.on_puppet_shoved
	if host:
		Fighter.blow_heard = blows.on_blow_heard
		Fighter.voiced = blows.on_voiced
		scene.bridge.member_of = member_of
		scene.bridge.spawned.connect(host_men.on_spawned)
		scene.bridge.killed.connect(host_men.on_killed)
		scene.bridge.kill_made.connect(_on_kill_made)
		scene.bridge.body_dropped.connect(containers.on_body_dropped)
		Net.joined.connect(host_men.on_dropped_in)
		for b: Warband in scene.director.bands:
			host_men.index(b)
		for m in Net.guests():
			host_men.send_raid(m)
	else:
		Net.lost_host.connect(_on_lost_host)
		for f in Game.guest_fallen:
			host_men.make_fallen(f)
		for d in Game.guest_men:
			host_men.make_puppet(d)
		Net.catch_up()
	players.send_look()


func _exit_tree() -> void:
	Raider.puppet_struck = Callable()
	Raider.puppet_shoved = Callable()
	Fighter.blow_heard = Callable()
	Fighter.voiced = Callable()


func _physics_process(dt: float) -> void:
	if not scene.started:
		return   # nothing moves until the raid begins, so nothing is told: a machine still building it answers nothing, and what was sent it meanwhile only held up the word to begin
	_player_t += dt
	if _player_t >= PLAYER_EVERY:
		_player_t = 0.0
		players.send_player()
	if host:
		_pose_t += dt
		if _pose_t >= POSE_EVERY:
			_pose_t = 0.0
			host_men.send_poses()
		_clock_t += dt
		if _clock_t >= CLOCK_EVERY:
			_clock_t = 0.0
			Net.to_guests("clock", {"t": scene.raid.elapsed})
			players.send_look()
	else:
		_clock_t += dt
		if _clock_t >= CLOCK_EVERY:
			_clock_t = 0.0
			host_men.forget_lost()
			players.send_look()


# ------------------------------------------------------------------ what the raid asks of the sync

## A player's party member, for a fighter on the players' side (you, or an avatar).
func member_of(f: Fighter) -> int:
	return players.member_of(f)


## Where the players still up are, for the director (you first, if you are up).
func player_spots() -> Array[Vector2]:
	return players.player_spots()


## Whether any guest is still up in the ruins (the host waits for them).
func guests_up() -> bool:
	return players.guests_up()


## Guest: asks the host to search a container (the keys you carry may open its lock).
func ask_open(container_id: String) -> void:
	containers.ask_open(container_id)


## Guest: done searching; what is left goes back to the host.
func closed(c: RaidContainer) -> void:
	containers.closed(c)


func ask_free(key: String) -> void:
	containers.ask_free(key)


## Host: a key turned in a lock here; every guest's locks of it open.
func tell_turned(key: String) -> void:
	containers.tell_turned(key)


## You are out (host or guest): the others see you go or fall.
func tell_out(outcome: String, exit_id: String) -> void:
	if host:
		Game.party.mark_out(Net.me, outcome)
		if outcome == "died":
			Net.to_guests("died", {"id": RaidSync.body_id(Net.me), "x": scene.player.global_position.x, "z": scene.player.global_position.z})
		else:
			Net.to_guests("gone", {"member": Net.me})
	else:
		Net.to_host("out", {"outcome": outcome, "exit": exit_id})


## The fighter a wire id names: a man (0 and up) or a player's body (below zero: body_id).
func fighter(id: int) -> Fighter:
	if id < 0:
		var member := member_of_body(id)
		return scene.player if member == Net.me else avatars.get(member)
	return men.get(id)


# ------------------------------------------------------------------ the messages

func _on_kill_made(member: int, kill: Dictionary) -> void:
	if member != Net.me:
		Net.send(member, "kill", {"unit": str(kill.unit), "faction": str(kill.faction), "boss": str(kill.boss)})


func _on_message(member: int, kind: String, p: Dictionary) -> void:
	match kind:
		"loaded":
			if host:
				loaded[member] = true
				if scene.started:   # one who dropped in after the raid began: it begins for him as soon as he has built it
					Net.send(member, "go", {})
		"go":
			if not host:
				go = true
		"pl":
			if host:
				players.last_heard[member] = scene.player.now()
			players.on_player(member if host else int(p.member), p)
			if host:
				Net.to_guests("pl", p.merged({"member": member}, true), false, member)
		"look":
			var look: Dictionary = p.merged({"member": member}, true) if host else p
			players.on_look(int(look.member), look)
			if host:
				Net.to_guests("look", look, true, member)
		"gone":
			if host and int(p.member) != member:
				return   # only the lobby, as one leaves, says who has gone; a guest may not say it of another
			players.leave(int(p.member))
		"out":
			_on_out(member, p)
		"hit":
			if host:
				blows.on_hit(member, p)
		"struck":
			if not host:
				blows.on_struck(p)
		"struck_back":
			if host:
				blows.on_struck_back(p)
		"shoved":
			blows.on_shoved(member, p)
		"open":
			if host:
				containers.on_open(member, p)
		"close":
			if host:
				containers.on_close(member, p)
		"free":
			if host:
				containers.on_free(member, p)
		_:
			if not host:
				_guest_heard(kind, p)


func _guest_heard(kind: String, p: Dictionary) -> void:
	match kind:
		"men":
			host_men.on_poses(p.poses)
		"band":
			scene.soundscape.herald_at(str(p.faction), Vector2(float(p.x), float(p.z)), p.men.size())
			for d in p.men:
				host_men.make_puppet(d)
		"died":
			var f := fighter(int(p.id))
			if f is Raider:
				(f as Raider).puppet_dies()
		"corpse":
			host_men.on_corpse(p)
		"voice":
			var f := fighter(int(p.id))
			if f and f != scene.player:
				f.voice(str(p.line))
		"blow":
			if int(p.id) != RaidSync.body_id(Net.me):
				blows.show_blow(p)
		"say":
			scene.hud.speak(str(p.who), str(p.line), str(p.faction))
		"clock":
			scene.raid.elapsed = clampf(float(p.t), 0.0, scene.raid.duration)
		"box":
			containers.on_box(p)
		"opened":
			containers.on_opened(p)
		"freed":
			scene.captives.freed(str(p.captive), int(p.by))
		"turned":
			containers.on_turned(p)
		"kill":
			scene.raid.record_kill(Net.me, str(p.unit), str(p.faction), str(p.boss))


## Someone got out or fell: their body goes (falls) here, and the rest hear it.
func _on_out(member: int, p: Dictionary) -> void:
	if not host:
		return
	Game.party.mark_out(member, str(p.outcome))
	players.leave(member, str(p.outcome) == "died")
	var r: Raider = living(avatars.get(member))
	if str(p.outcome) == "died" and r:
		r.puppet_dies()
		scene.bridge.remove_player(r)
		Net.to_guests("died", {"id": RaidSync.body_id(member), "x": r.global_position.x, "z": r.global_position.z}, true, member)
		host_men.player_fell(RaidSync.body_id(member), r)
	else:
		Net.to_guests("gone", {"member": member}, true, member)


func _on_lost_host() -> void:
	scene.finale.host_gone()
