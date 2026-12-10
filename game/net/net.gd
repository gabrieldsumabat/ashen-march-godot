extends Node
## Autoload "Net": co-op over Godot's high-level multiplayer on ENet (docs/raids-and-survival.md, "Co-op"). Hosting listens
## on a port; joining reaches an address and port. Every message is PartyWire JSON, compressed, and
## checked as it arrives: one RPC carries what must arrive, another the many-a-second streams
## (poses, players), where a late one is worth nothing. The host keeps the session (CoopLobby, whose
## Party becomes Game.party); a guest keeps its own campaign and goes up when the host does. A raid's
## own messages are RaidSync's; this hands them on (received).
## Options after --: --host[=port], --join=address[:port], --name=<your name> (two copies on one
## machine: give the second --save=<name> so they keep apart saves), --net-trace (prints the
## session's steps and every raid message kind as it arrives).

signal changed                                               # hosting, joined, the roster, gone: redraw
signal received(member: int, kind: String, p: Dictionary)   # a checked message from that member (to a guest: the host, 0)
signal joined(member: int)                                   # host: a guest came in
signal lost_host                                             # guest: the host is gone

const PORT := 24565
const BACKLOG := 2000

var role := ""              # "", "host" or "guest"
var lobby: CoopLobby        # the host's
var me := 0                 # my party member id
var roster: Array = []      # [{"id", "name", "host", "up"}]
var note := ""              # what happened last, for the menu and the camp
var my_name := "You"
var _peer: ENetMultiplayerPeer
var _backlog: Array = []    # guest: [kind, payload] that came before the raid stood
var _names := {}            # member -> name, kept after leaving (a guest's summary names their host)
var trace := false
var _traced := {}           # kind -> how many heard (--net-trace prints the first of each, then every 100th)


func _ready() -> void:
	trace = Args.has("--net-trace")
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void:
		note = "Could not reach the host."
		leave.call_deferred())
	multiplayer.server_disconnected.connect(func() -> void:
		note = "The host is gone."
		lost_host.emit()
		leave.call_deferred())
	multiplayer.peer_disconnected.connect(_on_peer_left)


func is_on() -> bool:
	return role != ""


func hosting() -> bool:
	return role == "host"


func guesting() -> bool:
	return role == "guest"


## Listens for guests. Returns why not, or "".
func host(port := PORT, player_name := "") -> String:
	leave()
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_server(port, Party.MAX_MEMBERS - 1) != OK:
		_peer = null
		return "Could not listen on port %d: is another copy already hosting there?" % port
	multiplayer.multiplayer_peer = _peer
	LongWork.between = _answer_the_wire
	role = "host"
	my_name = PartyWire.clean_name(player_name if player_name != "" else "Host")
	lobby = CoopLobby.new(my_name)
	me = lobby.party.host().id
	Game.party = lobby.party
	roster = lobby.roster().members
	note = "Hosting on port %d." % port
	changed.emit()
	return ""


## Reaches a host. Returns why not, or "" (and then the answer comes: welcomed, or a note why not).
func join(address: String, port := PORT, player_name := "") -> String:
	leave()
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(address, port) != OK:
		_peer = null
		return "Could not reach %s:%d." % [address, port]
	multiplayer.multiplayer_peer = _peer
	LongWork.between = _answer_the_wire
	role = "guest"
	my_name = PartyWire.clean_name(player_name if player_name != "" else "Guest")
	me = -1
	note = "Reaching %s:%d..." % [address, port]
	changed.emit()
	return ""


## Out of the party: the connection closes and you play alone again.
func leave() -> void:
	if _peer:
		_peer.close()
	_peer = null
	LongWork.between = Callable()
	multiplayer.multiplayer_peer = null
	role = ""
	lobby = null
	roster = []
	me = 0
	Game.party = Party.solo("You")
	changed.emit()


## The wire is seen to in the middle of long work (LongWork: a raid being built), so the other
## machines' messages are answered and theirs to this one do not back off.
func _answer_the_wire() -> void:
	if _peer and multiplayer.has_multiplayer_peer():
		multiplayer.poll()


## To a guest (from the host) or to the host (from a guest: member is ignored).
func send(member: int, kind: String, p: Dictionary, reliable := true) -> void:
	var peer := 1 if guesting() else (lobby.peer_of(member) if lobby else 0)
	if peer != 0 and _peer:
		_send_to(peer, kind, p, reliable)


func to_host(kind: String, p: Dictionary, reliable := true) -> void:
	send(0, kind, p, reliable)


## From the host to every guest, or from a guest to the host.
func to_party(kind: String, p: Dictionary, reliable := true) -> void:
	if hosting():
		to_guests(kind, p, reliable)
	else:
		to_host(kind, p, reliable)


## From the host to every guest (but one).
func to_guests(kind: String, p: Dictionary, reliable := true, but := -999) -> void:
	if not hosting() or _peer == null:
		return
	for peer in lobby.peers:
		if lobby.peers[peer] != but:
			_send_to(peer, kind, p, reliable)


## The guests' party member ids (host).
func guests() -> Array:
	return lobby.peers.values() if lobby else []


func name_of(member: int) -> String:
	for m in roster:
		if int(m.id) == member:
			return str(m.name)
	return str(_names.get(member, "your host" if member == 0 else "Stranger"))


func _send_to(peer: int, kind: String, p: Dictionary, reliable: bool) -> void:
	var raw := PartyWire.encode(kind, p).to_utf8_buffer()
	var packed := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	if reliable:
		_wire.rpc_id(peer, packed, raw.size())
	else:
		_stream.rpc_id(peer, packed, raw.size())


@rpc("any_peer", "call_remote", "reliable", 0)
func _wire(packed: PackedByteArray, size: int) -> void:
	_arrived(packed, size)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _stream(packed: PackedByteArray, size: int) -> void:
	_arrived(packed, size)


func _arrived(packed: PackedByteArray, size: int) -> void:
	if size <= 0 or size > PartyWire.MAX_TEXT:
		return
	var sender := multiplayer.get_remote_sender_id()
	var d := PartyWire.decode(packed.decompress(size, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
	if not d.ok:
		if trace:
			print("NET refused a message from %d: %s" % [sender, d.error])
		return
	if trace:
		var n: int = _traced.get(d.kind, 0)
		_traced[d.kind] = n + 1
		if n % 100 == 0:
			print("NET %s heard %s from %d (%d so far, %d bytes)" % [role, d.kind, sender, n + 1, size])
	if hosting():
		_host_heard(sender, d.kind, d.payload)
	elif guesting() and sender == 1:
		_guest_heard(d.kind, d.payload)


func _host_heard(peer: int, kind: String, p: Dictionary) -> void:
	if kind == "hello":
		var out := lobby.on_hello(peer, str(p.name))
		_deliver(out)
		roster = lobby.roster().members
		if lobby.member_of(peer) >= 0:
			joined.emit(lobby.member_of(peer))
		changed.emit()
		return
	var member := lobby.member_of(peer)
	if member >= 0:
		received.emit(member, kind, p)


func _guest_heard(kind: String, p: Dictionary) -> void:
	match kind:
		"welcome":
			me = int(p.member)
			note = "In the party."
			changed.emit()
		"refused":
			note = "The host turned you away: %s." % str(p.why)
			leave.call_deferred()
		"roster":
			roster = p.members
			for m in roster:
				_names[int(m.id)] = str(m.name)
			changed.emit()
		"loading":
			Game.expect_raid(str(p.map))
		"raid":
			_backlog.clear()
			if not Game.join_raid(p):
				note = "Your march has ended: you cannot go up with the party."
				leave.call_deferred()
		_:
			if received.get_connections().is_empty():
				_hold(kind, p)   # the raid is still being built here: it hears these once it stands
			else:
				received.emit(0, kind, p)


## A message for a raid not standing yet (a guest's map takes a moment to build). The streams are
## not kept: a pose is stale by then, and the next one comes.
func _hold(kind: String, p: Dictionary) -> void:
	if kind in ["men", "pl", "voice", "blow", "clock"] or _backlog.size() >= BACKLOG:
		return
	_backlog.append([kind, p])


## The raid stands and listens (RaidSync): what came for it meanwhile, in order.
func catch_up() -> void:
	var held := _backlog.duplicate()
	_backlog.clear()
	for m in held:
		received.emit(0, str(m[0]), m[1])


func _on_connected() -> void:
	to_host("hello", {"protocol": PartyWire.PROTOCOL, "name": my_name})


func _on_peer_left(peer: int) -> void:
	if not hosting():
		return
	var member := lobby.member_of(peer)
	_deliver(lobby.on_left(peer))
	roster = lobby.roster().members
	if member >= 0:
		received.emit(member, "gone", {"member": member})
	changed.emit()


func _deliver(out: Array[Dictionary]) -> void:
	for m in out:
		if int(m.to) == 0:
			to_guests(str(m.kind), m.p)
		elif _peer:
			_send_to(int(m.to), str(m.kind), m.p, true)
