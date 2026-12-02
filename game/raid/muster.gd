class_name Muster
extends RefCounted
## A party's men given bodies, the same way wherever they fight (the raid's bridge, the arena):
## each man's kind and kit (UnitKits.overrides), his side's colours and shield and team, and once he
## stands in the scene his health and rank, his gang's way of fighting, his side's guard, its looks
## and its sash. The raid adds what only it needs: where he stands, his pip, his signals.


## A man of the party, ready to add to the scene. host_stage: how well the Host knows you, which its
## men's kit follows (RaidHost.kit_stage, UnitKits.host_kit).
static func man(b: Warband, i: int, dice: Dice, host_stage := 0) -> Raider:
	var r: Raider = Raider.new()
	r.kind = b.units[i]
	r.dice = dice.fork("man %d %d" % [b.id, i])
	r.kit = UnitKits.roll(r.kind, dice, UnitKits.overrides(b, r.kind, i, host_stage))
	if b.style != "":
		r.shirt = GangStyles.colour(b.style)
	elif FactionDb.FACTIONS.get(b.faction, {}).has("livery"):
		r.shirt = Color(str(FactionDb.FACTIONS[b.faction].livery))
	r.shield_paint = FactionDb.shield_paint(b.faction, r.shirt)
	r.shield_mark = FactionDb.shield_mark(b.faction)
	r.side = b.faction
	r.team = b.faction + (str(b.band_no) if b.band_no >= 0 else "")
	return r


## A man in the scene: a boss's or lieutenant's health and his name over his head, a fever's toll,
## a leader hardened to his rank, his gang's way of fighting, his side's guard (FactionDb
## "guard_bonus"), its looks, and the sash of his side (his gang's colour for bandits). gang: the
## campaign's gang he belongs to, or null.
static func dress(r: Raider, b: Warband, i: int, gang: Gang) -> void:
	var rank := "man"
	var size := 0.75 if b.fever else 1.0
	r.set_meta("side_name", gang.called() if gang else FactionDb.faction_name(b.faction))
	r.speaker = hash([b.id, i])
	if i == 0 and b.leader_rank in ["boss", "captain"]:
		rank = "boss"
		if gang and b.leader_rank == "boss":
			size *= gang.boss_size()
		r.display_name = b.title
		r.boss_voice = b.leader_rank == "boss"
	elif i == 0 and b.title != "":
		rank = "lieutenant"
		r.display_name = b.title
	r.grow_body(rank, size)
	r.set_rank(CombatRank.of(r.kind, "" if rank == "man" else rank))
	if i == 0 and b.leader_rank != "":
		r.harden(b.leader_rank)
	if b.style != "":
		_take(r, StyleStats.styled(_numbers(r), GangStyles.style(b.style), r.is_cunning()))
	_take(r, StyleStats.drilled(_numbers(r), float(FactionDb.FACTIONS.get(b.faction, {}).get("guard_bonus", 0.0)), r.is_cunning()))
	look(r, b.faction, b.style)


static func _numbers(r: Raider) -> Dictionary:
	return {"heavy_chance": r.heavy_chance, "feint": float(r.T.feint), "parry_skill": r.parry_skill, "pace": r.pace, "skill": r.skill}


static func _take(r: Raider, numbers: Dictionary) -> void:
	r.heavy_chance = numbers.heavy_chance
	r.T["feint"] = numbers.feint
	r.parry_skill = numbers.parry_skill
	r.pace = numbers.pace
	r.skill = numbers.skill


## What marks a man as his side's: his gang's mark on a bare head and the sash of his side (his
## gang's colour for bandits), unless his coat is his side's livery. His side's own clothes and
## coats are his already (WornDb: the Order's surcoat, a Mamluk's turban).
static func look(r: Raider, faction: String, style: String) -> void:
	if style != "":
		r.dress_as(str(GangStyles.style(style).get("mark", "")), GangStyles.colour(style).lightened(0.08))
	else:
		r.dress_as("", Palette.faction(faction))


# ------------------------------------------------------------------ co-op (RaidSync)

## A man as the wire carries him (PartyWire.MAN): enough to give him the same body on a guest's
## machine. net_id: the band's id times 16 and his place in it (RaidSync.man_id).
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
	r.speaker = hash([int(d.id) / 16, int(d.id) % 16])
	r.boss_voice = str(d.rank) == "boss"
	r.set_meta("faction", str(d.faction))
	r.set_meta("side_name", str(d.get("side", "")))
	look(r, str(d.faction), str(d.style))


## Another player's body: a man in their kit (Loadout slot -> Item), with a sash in their colour.
## Add it to the scene, then dress_avatar.
static func avatar(member: int, kit: Dictionary) -> Raider:
	var r := Raider.new()
	r.kind = "raider"
	r.kit = kit
	r.team = "player"
	r.puppet = true
	r.avatar_of = member
	r.net_id = -(member + 1)
	r.engaged = false
	return r


static func dress_avatar(r: Raider, player_name: String) -> void:
	r.display_name = player_name
	r.speaker = 3 + r.avatar_of
	r.dress_as("", Palette.player(r.avatar_of))


static func _rgba(c: Color) -> Array:
	return [c.r, c.g, c.b, c.a]


static func _colour(v: Array) -> Color:
	return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3])) if v.size() >= 4 else Color(0, 0, 0, 0)
