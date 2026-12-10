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
var _host_hears := {}    # message kind -> Callable(member, p): what the host does with it
var _guest_hears := {}   # and what a guest does
var players: SyncPlayers
var host_men: SyncMen
var blows: SyncBlows
var containers: SyncContainers
var _send_poses := Every.new(POSE_EVERY)
var _send_player := Every.new(PLAYER_EVERY)
var _clock := Every.new(CLOCK_EVERY)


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


## The host's man of a wire id, or null if he is gone.
func man(id: int) -> Raider:
	return living(men.get(id))


## Another player's body, or null if there is none.
func body_of(member: int) -> Raider:
	return living(avatars.get(member))


## Forgets the men gone from the scene (one who fled or walked off is freed).
func prune_men() -> void:
	for id in men.keys():
		if living(men[id]) == null:
			men.erase(id)


func _ready() -> void:
	players = SyncPlayers.new(self)
	host_men = SyncMen.new(self)
	blows = SyncBlows.new(self)
	containers = SyncContainers.new(self)
	_hear()
	Net.received.connect(_on_message)
	FightGround.puppet_struck = blows.on_puppet_struck
	FightGround.puppet_shoved = blows.on_puppet_shoved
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
	FightGround.puppet_struck = Callable()
	FightGround.puppet_shoved = Callable()
	Fighter.blow_heard = Callable()
	Fighter.voiced = Callable()


func _physics_process(dt: float) -> void:
	if not scene.started:
		return   # nothing moves until the raid begins, so nothing is told: a machine still building it answers nothing, and what was sent it meanwhile only held up the word to begin
	if _send_player.passed(dt):
		players.send_player()
	if host and _send_poses.passed(dt):
		host_men.send_poses()
	if _clock.passed(dt):
		if host:
			Net.to_guests("clock", {"t": scene.raid.elapsed})
		else:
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
	var heard: Callable = (_host_hears if host else _guest_hears).get(kind, Callable())
	if heard.is_valid():
		heard.call(member, p)


## What each message is to the host, and to a guest: a kind not in a side's table is nothing to it.
func _hear() -> void:
	_host_hears = {
		"loaded": _guest_loaded,
		"pl": _guest_player,
		"look": _guest_look,
		"gone": _guest_gone,
		"out": _on_out,
		"hit": blows.on_hit,
		"struck_back": func(_m: int, p: Dictionary) -> void: blows.on_struck_back(p),
		"shoved": blows.on_shoved,
		"open": containers.on_open,
		"close": containers.on_close,
		"free": containers.on_free,
	}
	_guest_hears = {
		"go": func(_m: int, _p: Dictionary) -> void: go = true,
		"pl": func(_m: int, p: Dictionary) -> void: players.on_player(int(p.member), p),
		"look": func(_m: int, p: Dictionary) -> void: players.on_look(int(p.member), p),
		"gone": func(_m: int, p: Dictionary) -> void: players.leave(int(p.member)),
		"struck": func(_m: int, p: Dictionary) -> void: blows.on_struck(p),
		"shoved": blows.on_shoved,
		"men": func(_m: int, p: Dictionary) -> void: host_men.on_poses(p.poses),
		"band": _band_stood_up,
		"herald": func(_m: int, p: Dictionary) -> void: scene.soundscape.herald_at(str(p.faction), Vector2(float(p.x), float(p.z)), int(p.voice)),
		"died": _died,
		"corpse": func(_m: int, p: Dictionary) -> void: host_men.on_corpse(p),
		"voice": _voiced,
		"blow": _blow_landed,
		"say": func(_m: int, p: Dictionary) -> void: scene.hud.speak(str(p.who), str(p.line), str(p.faction)),
		"clock": func(_m: int, p: Dictionary) -> void: scene.raid.elapsed = clampf(float(p.t), 0.0, scene.raid.duration),
		"box": func(_m: int, p: Dictionary) -> void: containers.on_box(p),
		"opened": func(_m: int, p: Dictionary) -> void: containers.on_opened(p),
		"freed": func(_m: int, p: Dictionary) -> void: scene.captives.freed(str(p.captive), int(p.by)),
		"turned": func(_m: int, p: Dictionary) -> void: containers.on_turned(p),
		"kill": func(_m: int, p: Dictionary) -> void: scene.raid.record_kill(Net.me, str(p.unit), str(p.faction), str(p.boss)),
	}


## Host: a guest has built the raid; one who dropped in after it began begins as soon as he has.
func _guest_loaded(member: int, _p: Dictionary) -> void:
	loaded[member] = true
	if scene.started:
		Net.send(member, "go", {})


## Host: where a guest is and what he plays, shown here and passed on to the others.
func _guest_player(member: int, p: Dictionary) -> void:
	players.last_heard[member] = scene.player.now()
	players.on_player(member, p)
	Net.to_guests("pl", p.merged({"member": member}, true), false, member)


## Host: what a guest wears and holds, shown here and passed on to the others.
func _guest_look(member: int, p: Dictionary) -> void:
	var look: Dictionary = p.merged({"member": member}, true)
	players.on_look(member, look)
	Net.to_guests("look", look, true, member)


## Host: only the lobby, as one leaves, says who has gone; a guest may not say it of another.
func _guest_gone(member: int, p: Dictionary) -> void:
	if int(p.member) == member:
		players.leave(member)


## Guest: a party near enough to be seen has its men stood up (the host's WarbandBridge.spawned).
func _band_stood_up(_m: int, p: Dictionary) -> void:
	for d in p.men:
		host_men.make_puppet(d)


func _died(_m: int, p: Dictionary) -> void:
	var f := fighter(int(p.id))
	if f is Raider:
		(f as Raider).puppet_dies()


func _voiced(_m: int, p: Dictionary) -> void:
	var f := fighter(int(p.id))
	if f and f != scene.player:
		f.voice(str(p.line))


func _blow_landed(_m: int, p: Dictionary) -> void:
	if int(p.id) != RaidSync.body_id(Net.me):
		blows.show_blow(p)


## Someone got out or fell: their body goes (falls) here, and the rest hear it.
func _on_out(member: int, p: Dictionary) -> void:
	Game.party.mark_out(member, str(p.outcome))
	players.leave(member, str(p.outcome) == "died")
	var r := body_of(member)
	if str(p.outcome) == "died" and r:
		r.puppet_dies()
		scene.bridge.remove_player(r)
		Net.to_guests("died", {"id": RaidSync.body_id(member), "x": r.global_position.x, "z": r.global_position.z}, true, member)
		host_men.player_fell(RaidSync.body_id(member), r)
	else:
		Net.to_guests("gone", {"member": member}, true, member)


func _on_lost_host() -> void:
	scene.finale.host_gone()
