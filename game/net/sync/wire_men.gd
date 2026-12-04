class_name WireMen
extends RefCounted
## The enemy's men and the other players' bodies as the wire carries them (PartyWire.MAN, LOOK):
## a man described on the host, made again on a guest's machine as a puppet with no mind of his own,
## and a player's avatar made from their look. What a man looks like once he stands is Muster's.

const RGBA_PARTS := 4


## A man as the wire carries him: enough to give him the same body on a guest's machine.
## net_id: the band's id times 16 and his place in it (RaidSync.man_id).
static func describe(r: Raider, b: Warband, i: int, net_id: int) -> Dictionary:
	var g := PartyWire.gear_out(r.kit)
	return {"id": net_id, "kind": r.kind, "slots": g.slots, "kit": g.kit, "shirt": _rgba(r.shirt), "paint": _rgba(r.shield_paint),
		"mark": r.shield_mark, "team": r.team, "name": r.display_name, "style": b.style, "faction": b.faction, "side": str(r.get_meta("side_name", "")),
		"rank": b.leader_rank if i == 0 else "", "x": r.global_position.x, "z": r.global_position.z, "yaw": r.rotation.y}


## The host's man on a guest's machine: the same kind, kit and colours, with no mind of his own.
## Add him to the scene, then dress_puppet.
static func puppet(d: Dictionary) -> Raider:
	var r: Raider = Raider.new()
	r.kind = str(d.kind)
	r.side = str(d.get("faction", ""))
	r.kit = PartyWire.gear_in(d.slots, d.kit)
	r.shirt = _colour(d.shirt)
	r.shield_paint = _colour(d.paint)
	r.shield_mark = str(d.mark)
	r.team = str(d.team)
	r.puppet = true
	r.net_id = int(d.id)
	r.engaged = false
	return r


## A puppet in the scene: his name, the voice the host gave him, his side's looks.
static func dress_puppet(r: Raider, d: Dictionary) -> void:
	if str(d.name) != "":
		r.display_name = str(d.name)
	r.speaker = hash([RaidSync.band_of(int(d.id)), RaidSync.place_of(int(d.id))])
	r.boss_voice = str(d.rank) == "boss"
	r.set_meta("faction", str(d.faction))
	r.set_meta("side_name", str(d.get("side", "")))
	Muster.look(r, str(d.faction), str(d.style), str(d.rank) == "boss")


## Another player's body: a man in their kit (Loadout slot -> Item), with a sash in their colour.
## Add it to the scene, then dress_avatar.
static func avatar(member: int, kit: Dictionary) -> Raider:
	var r := Raider.new()
	r.kind = "raider"
	r.kit = kit
	r.team = "player"
	r.puppet = true
	r.avatar_of = member
	r.net_id = RaidSync.body_id(member)
	r.engaged = false
	return r


static func dress_avatar(r: Raider, player_name: String) -> void:
	r.display_name = player_name
	r.speaker = 3 + r.avatar_of
	r.dress_as("", Palette.player(r.avatar_of))


static func _rgba(c: Color) -> Array:
	return [c.r, c.g, c.b, c.a]


static func _colour(v: Array) -> Color:
	return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3])) if v.size() >= RGBA_PARTS else Color(0, 0, 0, 0)
