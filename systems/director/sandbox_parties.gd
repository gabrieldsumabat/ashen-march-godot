class_name SandboxParties
extends RefCounted
## The parties the arena can call up (raid.tscn -- --arena, ArenaConsole), each as a raid fields it:
## a side's own template, or a party of a bandit gang's style, or a gang's boss (GangLeaders) with its
## cheapest party. A party called up holds the spot it comes to (a post) and falls on whatever hostile
## party comes near (Brawls).

const CHOICES := [
	{"id": "order", "label": "Order of the White Hart", "faction": "order", "template": "lance"},
	{"id": "mamluks", "label": "Sultan's men", "faction": "mamluks", "template": "four_halqa"},
	{"id": "host_patrol", "label": "Duke's Host: patrol", "faction": "host", "template": "patrol"},
	{"id": "host_guarding", "label": "Duke's Host: guarding", "faction": "host", "template": "guarding"},
	{"id": "host_combat", "label": "Duke's Host: combat", "faction": "host", "template": "combat"},
	{"id": "host_linemen", "label": "Duke's Host: linemen", "faction": "host", "template": "linemen"},
	{"id": "host_captain_squad", "label": "Duke's Host: captain's squad", "faction": "host", "template": "captain_squad"},
	{"id": "host_lance", "label": "Duke's Host: lance", "faction": "host", "template": "lance"},
	{"id": "brutes", "label": "Bandits: brutes", "faction": "bandits", "style": "brutes"},
	{"id": "knifemen", "label": "Bandits: knifemen", "faction": "bandits", "style": "knifemen"},
	{"id": "deserters", "label": "Bandits: deserters", "faction": "bandits", "style": "deserters"},
	{"id": "rabble", "label": "Bandits: rabble", "faction": "bandits", "style": "rabble"},
	{"id": "crows", "label": "Bandits: crows", "faction": "bandits", "style": "crows"},
	{"id": "fenmen", "label": "Bandits: fenmen", "faction": "bandits", "style": "fenmen"},
	{"id": "knifemen_boss", "label": "Bandits: the Quick Knife (knifemen's boss)", "faction": "bandits", "style": "knifemen", "lead": "boss"},
	{"id": "brutes_boss", "label": "Bandits: the Butcher (brutes' boss)", "faction": "bandits", "style": "brutes", "lead": "boss"},
	{"id": "deserters_boss", "label": "Bandits: the Sergeant (deserters' boss)", "faction": "bandits", "style": "deserters", "lead": "boss"},
	{"id": "rabble_boss", "label": "Bandits: King of the Ditch (rabble's boss)", "faction": "bandits", "style": "rabble", "lead": "boss"},
	{"id": "crows_boss", "label": "Bandits: the Carrion Lord (crows' boss)", "faction": "bandits", "style": "crows", "lead": "boss"},
	{"id": "fenmen_boss", "label": "Bandits: the Fen Warden (fenmen's boss)", "faction": "bandits", "style": "fenmen", "lead": "boss"},
]


static func choice(id: String) -> Dictionary:
	for c: Dictionary in CHOICES:
		if c.id == id:
			return c
	return {}


## The party for a choice, holding `at`: its side's template's men (or its gang style's), its way of
## fighting, and set on fighting whoever comes near. band_no: its own, so two of a gang fall out. Null
## for an unknown choice.
static func band(id: String, at: Vector2, band_no: int, dice: Dice) -> Warband:
	var c := choice(id)
	if c.is_empty():
		return null
	var faction := str(c.faction)
	var b: Warband = null
	var tactic := ""
	if c.has("style"):
		var style := GangStyles.style(str(c.style))
		var men: Array = GangStyles.roll_units(str(c.style), dice)
		if c.has("lead"):   # a gang's boss with its cheapest party (GangLeaders)
			men = [Gang.BOSS_UNIT] + GangBank.parties(str(c.style))[0]
		b = Warband.of(faction, men)
		b.style = str(c.style)
		b.morale = float(style.morale)
		b.gang_name = str(dice.pick(style.names))
		b.want = str(dice.pick(style.wants))
		tactic = StrategyBook.tactic_of(str(style.strategy))
		if c.has("lead"):
			b.leader_rank = str(c.lead)
			b.title = GangLeaders.called(str(c.style))
			if b.leader_way().get("rally", false):
				b.morale = 0.0
	else:
		b = Warband.of(faction, _template(faction, str(c.template)).units)
		b.template = str(c.template)
		tactic = StrategyBook.HARRY if faction == FactionDb.MAMLUKS else (StrategyBook.CLOSE if faction == FactionDb.HOST else StrategyBook.LINE)
	b.band_no = band_no
	b.adopt(StrategyBook.HOLD_POST, tactic)
	b.post = at
	b.pos = at
	b.aggression = Aggression.SAVAGE
	return b


static func _template(faction: String, id: String) -> Dictionary:
	var templates: Array = FactionDb.FACTIONS[faction].templates
	for t: Dictionary in templates:
		if t.id == id:
			return t
	return templates[0]
