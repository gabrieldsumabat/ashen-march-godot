class_name SyncContainers
extends RefCounted
## Searching and freeing between machines: a guest asks the host to open a container (the keys it
## carries may open its lock), goes through it, and what is left goes back; the host's raid says
## whether it is theirs, and every machine is told of each container that changes and each body that
## drops.

var sync: RaidSync
var asked := ""   # guest: the container asked of the host, waiting for its answer


func _init(owner_sync: RaidSync) -> void:
	sync = owner_sync


## Guest: asks the host to search a container (the keys you carry may open its lock).
func ask_open(container_id: String) -> void:
	if asked != "":
		return
	asked = container_id
	var camp := sync.scene.camp
	Net.to_host("open", {"container": container_id, "keys": camp.loadout.carrier_view(camp.coin).get("keys", [])})


## Guest: done searching; what is left goes back to the host.
func closed(c: RaidContainer) -> void:
	var g := PartyWire.gear_out(c.gear)
	Net.to_host("close", {"container": c.id, "grid": c.grid.to_dict(), "slots": g.slots, "gear": g.kit})


func ask_free(key: String) -> void:
	Net.to_host("free", {"captive": key})


## Host: a guest cut a captive loose.
func on_free(member: int, p: Dictionary) -> void:
	if sync.scene.free_captive_for(str(p.captive), member):
		Net.to_guests("freed", {"captive": str(p.captive), "by": member})


func on_open(member: int, p: Dictionary) -> void:
	var raid := sync.scene.raid
	var res := raid.open_container(str(p.container), member, {"keys": p.keys, "coin": 0, "heavy": false})
	if res.ok:
		Net.send(member, "box", RaidSnapshot.box(raid.container(str(p.container))))
		sync.scene.refresh_prop(str(p.container))
		if str(res.used_key) != "":
			tell_turned(str(res.used_key))
	Net.send(member, "opened", {"container": str(p.container), "ok": res.ok, "why": str(res.reason), "key": str(res.get("used_key", ""))})


func on_close(member: int, p: Dictionary) -> void:
	var scene := sync.scene
	var c := scene.raid.container(str(p.container))
	if c == null or c.claimed_by != member:
		return
	RaidSnapshot.take_contents(c, p.grid, p.slots, p.gear)
	scene.raid.release_container(c.id, member)
	scene.refresh_prop(c.id)
	Net.to_guests("box", RaidSnapshot.box(c))


func on_box(p: Dictionary) -> void:
	var scene := sync.scene
	var known := scene.raid.containers.has(str(p.id))
	var open := scene.loot.visible and scene.loot.container and scene.loot.container.id == str(p.id)
	if open:
		return   # yours while you search it: what you leave goes back when you close it
	var c := RaidSnapshot.take_box(scene.raid, p)
	if known:
		scene.refresh_prop(c.id)
	else:
		scene.add_body_prop(c)


func on_opened(p: Dictionary) -> void:
	if str(p.container) != asked:
		return
	asked = ""
	if bool(p.ok):
		sync.scene.opened_by_host(str(p.container), str(p.key))
	else:
		sync.scene.hud.notice(str(p.why), "threat")


func on_body_dropped(container_id: String) -> void:
	var c := sync.scene.raid.container(container_id)
	if c:
		Net.to_guests("box", RaidSnapshot.box(c))


## Host: a key turned in a lock here; every guest's locks of it open, and its gates.
func tell_turned(key: String) -> void:
	Net.to_guests("turned", {"key": key})


## Guest: a key turned on the host's machine.
func on_turned(p: Dictionary) -> void:
	for id in sync.scene.raid.turn_key(str(p.key)):
		sync.scene.refresh_prop(id)
	sync.scene.way_out.refresh()
