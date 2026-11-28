class_name Muster
extends RefCounted
## A party's men given bodies, the same way wherever they fight (the raid's bridge, the arena):
## each man's kind and kit (UnitKits.overrides), his side's colours and shield and team, and once he
## stands in the scene his health and rank, his gang's way of fighting, his side's guard, its looks
## and its sash. The raid adds what only it needs: where he stands, his pip, his signals.


## A man of the party, ready to add to the scene. host_stage: how well the Host knows you, which its
## men's kit follows (RaidHost.kit_stage, UnitKits.host_kit).
static func man(b: Warband, i: int, dice: Dice, host_stage := 0) -> Raider:
	var r: Raider = Wolf.new() if FactionDb.is_beast(b.units[i]) else Raider.new()
	r.kind = b.units[i]
	r.kit = UnitKits.roll(r.kind, dice, UnitKits.overrides(b, r.kind, i, host_stage))
	if b.style != "":
		r.shirt = GangStyles.colour(b.style)
	elif FactionDb.FACTIONS.get(b.faction, {}).has("livery"):
		r.shirt = Color(str(FactionDb.FACTIONS[b.faction].livery))
	r.shield_paint = FactionDb.shield_paint(b.faction, r.shirt)
	r.shield_mark = FactionDb.shield_mark(b.faction)
	r.team = b.faction + (str(b.band_no) if b.band_no >= 0 else "")
	return r


## A man in the scene: a boss's or lieutenant's health and his name over his head, a fever's toll,
## a leader hardened to his rank, his gang's way of fighting, his side's guard (FactionDb
## "guard_bonus"), its looks, and the sash of his side (his gang's colour for bandits). gang: the
## campaign's gang he belongs to, or null.
static func dress(r: Raider, b: Warband, i: int, gang: Gang) -> void:
	var hp_mult := 1.0
	r.speaker = hash([b.id, i])
	if i == 0 and b.leader_rank == "boss":
		hp_mult = gang.boss_hp_mult() if gang else float(FactionDb.BOSSES.get(b.boss_id, {}).get("hp_mult", 1.5))
		r.display_name = b.title
		r.boss_voice = true
	elif i == 0 and b.title != "":
		hp_mult = 1.3 if b.leader_rank == "lieutenant" else (b.hp_mult if b.hp_mult > 1.0 else 1.5)
		r.display_name = b.title
	if b.fever:
		hp_mult *= 0.75
	r.max_health *= hp_mult
	r.health = r.max_health
	if i == 0 and b.leader_rank != "":
		r.harden(b.leader_rank)
	if b.style != "":
		var s := GangStyles.style(b.style)
		if not (r.T.heavy as Array).is_empty():
			r.heavy_chance = float(s.heavy)
		r.T["feint"] = float(s.feint)
		r.parry_skill = minf(0.9, r.parry_skill + float(s.parry))
		r.pace *= float(s.pace)
	var guard_bonus := float(FactionDb.FACTIONS.get(b.faction, {}).get("guard_bonus", 0.0))
	if guard_bonus > 0.0:
		r.skill = minf(0.95, r.skill + guard_bonus)
		r.parry_skill = minf(0.9, r.parry_skill + guard_bonus)
	look(r, b.faction, b.style)


## What marks a man as his side's: his gang's mark, the Order's surcoat, a Mamluk's turban, a war
## hound's collar, and the sash of his side (his gang's colour for bandits).
static func look(r: Raider, faction: String, style: String) -> void:
	GangLooks.mark(r, style)
	if faction == "order":
		GangLooks.surcoat(r)
	if faction == "mamluks":
		GangLooks.turban(r)
	if r is Wolf:
		if faction != "beasts":
			(r as Wolf).collar(Palette.faction(faction))   # a war hound wears its side's collar
		return
	sash(r, GangStyles.colour(style) if style != "" else Palette.faction(faction))


static func sash(r: Raider, colour: Color) -> void:
	var cloth := Mats.flat(colour)
	Blocky._block(r.skel, "spine_03", Vector3(0.46, 0.1, 0.3), cloth, Vector3(0, -0.02, 0), Blocky._front(r.skel))
	Blocky._block(r.skel, "spine_03", Vector3(0.3, 0.32, 0.04), cloth, Vector3(0, -0.12, 0.15), Blocky._front(r.skel))


# ------------------------------------------------------------------ co-op (RaidSync)

## A man as the wire carries him (PartyWire.MAN): enough to give him the same body on a guest's
## machine. net_id: the band's id times 16 and his place in it (RaidSync.man_id).
static func describe(r: Raider, b: Warband, i: int, net_id: int) -> Dictionary:
	var g := PartyWire.gear_out(r.kit)
	return {"id": net_id, "kind": r.kind, "slots": g.slots, "kit": g.kit, "shirt": _rgba(r.shirt), "paint": _rgba(r.shield_paint),
		"mark": r.shield_mark, "team": r.team, "name": r.display_name, "style": b.style, "faction": b.faction,
		"rank": b.leader_rank if i == 0 else "", "x": r.global_position.x, "z": r.global_position.z, "yaw": r.rotation.y}


## The host's man on a guest's machine: the same kind, kit and colours, with no mind of his own.
## Add him to the scene, then dress_puppet.
static func puppet(d: Dictionary) -> Raider:
	var r: Raider = Wolf.new() if FactionDb.is_beast(str(d.kind)) else Raider.new()
	r.kind = str(d.kind)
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
	sash(r, Palette.player(r.avatar_of))


static func _rgba(c: Color) -> Array:
	return [c.r, c.g, c.b, c.a]


static func _colour(v: Array) -> Color:
	return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3])) if v.size() >= 4 else Color(0, 0, 0, 0)
