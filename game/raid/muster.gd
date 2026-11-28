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
	GangLooks.mark(r, b.style)
	if b.faction == "order":
		GangLooks.surcoat(r)
	if b.faction == "mamluks":
		GangLooks.turban(r)
	var guard_bonus := float(FactionDb.FACTIONS.get(b.faction, {}).get("guard_bonus", 0.0))
	if guard_bonus > 0.0:
		r.skill = minf(0.95, r.skill + guard_bonus)
		r.parry_skill = minf(0.9, r.parry_skill + guard_bonus)
	if r is Wolf:
		if b.faction != "beasts":
			(r as Wolf).collar(Palette.faction(b.faction))   # a war hound wears its side's collar
		return
	var sash := Mats.flat(GangStyles.colour(b.style) if b.style != "" else Palette.faction(b.faction))
	Blocky._block(r.skel, "spine_03", Vector3(0.46, 0.1, 0.3), sash, Vector3(0, -0.02, 0), Blocky._front(r.skel))
	Blocky._block(r.skel, "spine_03", Vector3(0.3, 0.32, 0.04), sash, Vector3(0, -0.12, 0.15), Blocky._front(r.skel))
