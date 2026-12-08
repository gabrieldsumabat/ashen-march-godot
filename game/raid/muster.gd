class_name Muster
extends RefCounted
## A party's men given bodies, the same way wherever they fight (the raid's bridge, the arena):
## each man's kind and kit (UnitKits.overrides), his side's colours and shield and team, and once he
## stands in the scene his health and rank, his gang's way of fighting, his side's guard, its looks
## and its sash. The raid adds what only it needs: where he stands, his pip, his signals.


## A man of the party, ready to add to the scene.
static func man(b: Warband, i: int, dice: Dice) -> Raider:
	var r: Raider = Raider.new()
	r.kind = b.units[i]
	r.dice = dice.fork("man %d %d" % [b.id, i])
	r.kit = UnitKits.roll(r.kind, dice, UnitKits.overrides(b, r.kind, i))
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
## "guard_bonus"), a gang leader's own way and his men's guard under a Sergeant (lead, GangLeaders),
## its looks, and the sash of his side (his gang's colour for bandits). gang: the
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
	var way := b.leader_way()
	if i == 0:
		size *= float(way.get("size", 1.0))
	r.grow_body(rank, size)
	r.set_rank(CombatRank.roll(r.kind, "" if rank == "man" else rank, r.dice))
	take_traits(r)
	if i == 0 and b.leader_rank != "":
		r.harden(b.leader_rank)
	if b.style != "":
		_take(r, StyleStats.styled(_numbers(r), GangStyles.style(b.style), r.is_cunning()))
	_take(r, StyleStats.drilled(_numbers(r), float(FactionDb.FACTIONS.get(b.faction, {}).get("guard_bonus", 0.0)), r.is_cunning()))
	if i == 0:
		lead(r, way)
	else:
		r.skill = minf(StyleStats.MOST_SKILL, r.skill + float(way.get("line", 0.0)))   # the Sergeant's line
	look(r, b.faction, b.style, rank == "boss" and b.leader_rank == "boss")


## A gang leader's way of fighting (GangLeaders): what makes him dangerous, and his weakness.
static func lead(r: Raider, way: Dictionary) -> void:
	if way.is_empty():
		return
	r.pace *= float(way.get("pace", 1.0))
	r.never_blocks = bool(way.get("never_blocks", false))
	r.dodge_share = float(way.get("dodge", -1.0))
	r.parry_stun = float(way.get("parry_stun", 0.0))
	if way.has("feint"):
		r.T["feint"] = float(way.feint)
	if way.has("heavy"):
		r.heavy_chance = float(way.heavy)
	if way.has("red"):
		r.unblockable_chance = float(way.red)
	r.recover_mult = float(way.get("recover", 1.0))
	r.swing_breath = float(way.get("swing_breath", 1.0))
	r.max_stamina *= float(way.get("breath", 1.0))
	r.stamina = r.max_stamina
	r.breath_back_mult = float(way.get("breath_back", 1.0))
	if way.get("no_parry", false):
		r.parry_skill = 0.0
		r.parry_odds_bonus = 0.0
	r.skill = clampf(r.skill + float(way.get("guard", 0.0)), 0.0, StyleStats.MOST_SKILL)
	r.finisher = bool(way.get("finisher", false))
	r.keeps_reach = bool(way.get("keeps_reach", false))
	r.hooks = bool(way.get("hooks", false))


## What his kind brings beyond his rank (FactionDb.UNITS): a surer parry, a guard that comes up more
## often, more or less patience between blows, springing back rather than blocking.
static func take_traits(r: Raider) -> void:
	var parry := float(FactionDb.trait_of(r.kind, "parry", 0.0))
	r.parry_odds_bonus = parry
	r.parry_time = float(FactionDb.trait_of(r.kind, "parry_time", 0.0))
	r.parry_skill = minf(StyleStats.MOST_PARRY, r.parry_skill + parry)
	r.skill = minf(StyleStats.MOST_SKILL, r.skill + float(FactionDb.trait_of(r.kind, "guard", 0.0)))
	r.patience = float(FactionDb.trait_of(r.kind, "patience", 1.0))
	r.dodges = bool(FactionDb.trait_of(r.kind, "dodges", false))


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
## coats are his already (WornDb: the Order's surcoat, a Mamluk's turban). A gang's boss wears his
## own colour (GangLeaders.colour) on his plain cloth, and carries it as "boss_colour" for the HUD;
## he wears the piece that is his alone (GangLeaders.wears) and is drawn at his own size.
static func look(r: Raider, faction: String, style: String, boss := false) -> void:
	if style == "":
		r.dress_as("", Palette.faction(faction))
		return
	var own := GangLeaders.colour(style) if boss else Color(0, 0, 0, 0)
	if own.a > 0.0:
		r.set_meta("boss_colour", own)
	r.dress_as(str(GangStyles.style(style).get("mark", "")), GangStyles.colour(style).lightened(0.08), true, own if own.a > 0.0 else Color.WHITE,
			GangLeaders.wears(style) if boss else {})
	if boss:
		r.outfit.stand_tall(GangLeaders.drawn_size(style))
