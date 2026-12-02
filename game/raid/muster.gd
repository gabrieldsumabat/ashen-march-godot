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
		# a gang's way of fighting leans on what his rank lets him do, never past it
		var s := GangStyles.style(b.style)
		if r.heavy_chance > 0.0:
			r.heavy_chance = maxf(r.heavy_chance, float(s.heavy))
		if r.is_cunning():
			r.T["feint"] = maxf(float(r.T.feint), float(s.feint))
			r.parry_skill = minf(0.9, r.parry_skill + float(s.parry))
		r.pace *= float(s.pace)
	var guard_bonus := float(FactionDb.FACTIONS.get(b.faction, {}).get("guard_bonus", 0.0))
	if guard_bonus > 0.0:
		r.skill = minf(0.95, r.skill + guard_bonus)
		if r.is_cunning():
			r.parry_skill = minf(0.9, r.parry_skill + guard_bonus)
	look(r, b.faction, b.style)


## What marks a man as his side's: his gang's mark on a bare head and the sash of his side (his
## gang's colour for bandits), unless his coat is his side's livery. His side's own clothes and
## coats are his already (WornDb: the Order's surcoat, a Mamluk's turban).
static func look(r: Raider, faction: String, style: String) -> void:
	if style != "":
		r.dress_as(str(GangStyles.style(style).get("mark", "")), GangStyles.colour(style).lightened(0.08))
	else:
		r.dress_as("", Palette.faction(faction))
