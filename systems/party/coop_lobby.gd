class_name CoopLobby
extends RefCounted
## The host's side of the session, apart from the network: who is connected as which party member,
## and what to answer. Each handler returns what to send, as {"to": peer (0: every guest), "kind",
## "p"}, so the rules are tested without a network (the Net autoload carries the answers).

var party: Party
var peers := {}        # network peer id -> party member id


func _init(host_name: String) -> void:
	party = Party.solo(host_name)


## A guest says hello: welcomed into the party (dropping in where the host came in, mid-raid), or
## refused with why.
func on_hello(peer: int, guest_name: String) -> Array[Dictionary]:
	if peers.has(peer):
		return []
	var why := party.why_not_join()
	if why != "":
		return [_msg(peer, "refused", {"why": why})]
	var member := party.join(guest_name)
	peers[peer] = member
	return [_msg(peer, "welcome", {"member": member}), _msg(0, "roster", roster())]


## A guest's connection is gone: they leave the party (keeping what they carried, mid-raid).
func on_left(peer: int) -> Array[Dictionary]:
	if not peers.has(peer):
		return []
	var member: int = peers[peer]
	peers.erase(peer)
	party.leave(member)
	return [_msg(0, "gone", {"member": member}), _msg(0, "roster", roster())]


func member_of(peer: int) -> int:
	return int(peers.get(peer, -1))


func peer_of(member: int) -> int:
	for p in peers:
		if peers[p] == member:
			return p
	return 0


## Everyone in the party, and whether each is up in the ruins.
func roster() -> Dictionary:
	var list := []
	for m in party.members:
		list.append({"id": m.id, "name": m.name, "host": m.is_host, "up": m.in_raid and m.outcome == ""})
	return {"members": list}


## The names of the guests, for the camp's top bar.
func guest_names() -> PackedStringArray:
	var out := PackedStringArray()
	for m in party.members:
		if not m.is_host:
			out.append(m.name)
	return out


static func _msg(to: int, kind: String, payload: Dictionary) -> Dictionary:
	return {"to": to, "kind": kind, "p": payload}
