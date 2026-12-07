class_name GangStyles
extends RefCounted
## How each kind of bandit gang fights and what it carries (the user, 2026-12-02). Four gangs are in
## the hills at a time, each of a different style (Gangs); a gang's parties are built from its roster,
## armed from its kits, fight its way and come for what it wants.
##   names       what such a gang calls itself (one is taken at random, never twice at once)
##   colour      its sash and the cloth of its shirts
##   roster      [unit, weight]: who it fields (the bandits' own men, FactionDb.UNITS "side")
##   size        [least, most] men in one of its parties, before its leader
##   ranks       the most its men's ranks may come to between them (CombatRank.FIXED; 0: no cap)
##   strategy    how its parties go about a raid and fight (StrategyBook.STRATEGIES)
##   spacing     metres between its men when they close up (Formation), if not the usual
##   heavy       the share of blows that are heavies, even for a man whose rank has none; feint: of
##               swings that are feints (a cunning man's only)
##   parry       added to a man's parry skill; pace: his speed; aggression: an Aggression level
##   morale      times the chance a party breaks when its elite falls (low: they stand)
##   nerve       how much the odds must favour it before it fights (BanditNerve: 1 is even)
##   wants       what its looting parties come for (FactionDb.WANTS), each kind its own goods (the
##               user, 2026-12-07: "retune the bandits for what they loot for specific types of
##               items again"; anything it could carry, for every gang, from 2026-12-04 till then)
##   kits        unit -> slot -> [[item, weight]], over UnitKits.KITS
##   mark        what its men wear on their heads in its colour: hood, band, cap or scarf
##   daring      how likely its party is to fall on an even party of another gang, or the Duke's, with
##               only a small edge in its favour (BanditNerve.fight_chance): brutes often, fenmen hardly ever
##
##   brutes     marauders and raiders with axes and heavy blows, two, shoulder to shoulder; they
##              come for arms and iron
##   knifemen   levies with cheap blades and no armour, two to four: they surround you, wait for
##              you to turn away and go for your arms and legs; evenly matched, they run with what
##              they have; they come for anything worth silver
##   deserters  a mix of levies, marauders and raiders (their ranks five at most), in a tight line
##              that covers its own; they come for arms, armour and medicine
##   rabble     levies with clubs who each run at whoever is nearest; they come for food
##   crows      thralls and marauders who keep to the dark and fall on a fight someone else began;
##              they come for silver and medicine
##   fenmen     three marauders with polearms, close together, hacking from the length of their
##              weapons; they come for food and stores

const GROWS_BY := 1            # a grown gang's parties are at most this many men bigger than its style's most
const RENOWN_PER_MAN := 6      # renown that brings one more man

const STYLES := {
	"brutes": {
		"names": ["the Gallows Lot", "the Hammermen", "the Butcher's Boys"],
		"colour": "5c3a1e", "daring": 0.3, "mark": "band", "roster": [["bandit_marauder", 2.0], ["bandit_raider", 1.0]], "size": [2, 2], "ranks": 0,
		"strategy": "loot_line", "spacing": 1.1,
		"heavy": 0.55, "feint": 0.0, "parry": 0.0, "pace": 0.95, "aggression": Aggression.BOLD, "morale": 0.4, "nerve": 0.8, "wants": ["iron"],
		"kits": {
			"bandit_marauder": {"weapon": [["bearded_axe", 0.75], ["hatchet", 0.25]], "body": [["gambeson", 0.6], ["leather_jack", 0.4]], "head": [["coif", 0.5], ["", 0.5]]},
			"bandit_raider": {"weapon": [["bearded_axe", 1.0]], "body": [["gambeson", 0.5], ["mail_hauberk", 0.5]], "head": [["nasal_helm", 0.6], ["coif", 0.4]]}}},
	"knifemen": {
		"names": ["the Lean Dogs", "the Quick Knives", "the Alley Rats"],
		"colour": "3c4a3a", "daring": 0.1, "mark": "scarf", "roster": [["bandit_levy", 1.0]], "size": [2, 4], "ranks": 0,
		"strategy": "loot_stalk",
		"heavy": 0.0, "feint": 0.3, "parry": 0.05, "pace": 1.12, "aggression": Aggression.WARY, "morale": 1.4, "nerve": 1.5, "wants": ["silver"],
		"kits": {
			"bandit_levy": {"weapon": [["seax", 0.45], ["rough_hatchet", 0.2], ["hatchet", 0.2], ["falchion", 0.15]], "shield": [["", 1.0]], "body": [["", 0.85], ["leather_jack", 0.15]], "head": [["", 1.0]]}}},
	"deserters": {
		"names": ["the Tallymen", "the Broken Company", "the Turncoats"],
		"colour": "4a5568", "daring": 0.2, "mark": "band", "roster": [["bandit_levy", 1.0], ["bandit_marauder", 1.0], ["bandit_raider", 1.0]], "size": [2, 4], "ranks": 5,
		"strategy": "loot_line", "spacing": 1.15,
		"heavy": 0.0, "feint": 0.1, "parry": 0.15, "pace": 1.0, "aggression": Aggression.WARY, "morale": 0.7, "nerve": 1.0, "wants": ["kit"],
		"kits": {
			"bandit_levy": {"weapon": [["spear", 0.5], ["hatchet", 0.5]], "shield": [["round_shield", 0.7], ["", 0.3]], "body": [["gambeson", 0.5], ["leather_jack", 0.5]], "head": [["coif", 0.6], ["", 0.4]]},
			"bandit_marauder": {"weapon": [["bearded_axe", 0.6], ["spear", 0.4]], "shield": [["round_shield", 0.6], ["kite_shield", 0.4]], "body": [["gambeson", 0.8], ["mail_hauberk", 0.2]], "head": [["coif", 0.6], ["nasal_helm", 0.4]]},
			"bandit_raider": {"weapon": [["arming_sword", 0.7], ["spear", 0.3]], "shield": [["kite_shield", 0.5], ["heater_shield", 0.5]], "body": [["gambeson", 0.5], ["mail_hauberk", 0.5]], "head": [["nasal_helm", 0.6], ["kettle_helm", 0.4]]}}},
	"rabble": {
		"names": ["the Ditchers", "the Scrapers", "the Mudlarks"],
		"colour": "8a7a4a", "daring": 0.35, "mark": "cap", "roster": [["bandit_levy", 1.0]], "size": [2, 4], "ranks": 0,
		"strategy": "loot_mob",
		"heavy": 0.0, "feint": 0.0, "parry": 0.0, "pace": 1.05, "aggression": Aggression.BOLD, "morale": 1.6, "nerve": 0.7, "wants": ["food"],
		"kits": {
			"bandit_levy": {"weapon": [["cudgel", 0.8], ["flanged_mace", 0.2]], "shield": [["", 0.85], ["round_shield", 0.15]], "body": [["", 0.8], ["leather_jack", 0.2]], "head": [["", 1.0]]}}},
	"crows": {
		"names": ["the Crows", "the Rooks", "the Black Hoods"],
		"colour": "1e1e24", "daring": 0.1, "mark": "hood", "roster": [["bandit_thrall", 2.0], ["bandit_marauder", 1.0]], "size": [2, 3], "ranks": 0,
		"strategy": "prowl",
		"heavy": 0.0, "feint": 0.15, "parry": 0.05, "pace": 1.05, "aggression": Aggression.WARY, "morale": 0.8, "nerve": 1.2, "wants": ["pickings"],
		"kits": {
			"bandit_thrall": {"weapon": [["bearded_axe", 0.4], ["seax", 0.3], ["hatchet", 0.3]], "body": [["leather_jack", 0.7], ["", 0.3]], "head": [["coif", 0.5], ["", 0.5]]},
			"bandit_marauder": {"weapon": [["bearded_axe", 0.6], ["falchion", 0.4]], "shield": [["buckler", 0.5], ["round_shield", 0.5]], "body": [["leather_jack", 0.6], ["gambeson", 0.4]], "head": [["coif", 1.0]]}}},
	"fenmen": {
		"names": ["the Marsh Boys", "the Eel Catchers", "the Fen Wardens"],
		"colour": "3e5a52", "daring": 0.05, "mark": "hood", "roster": [["bandit_marauder", 1.0]], "size": [3, 3], "ranks": 0,
		"strategy": "loot_line", "spacing": 1.7,
		"heavy": 0.3, "feint": 0.0, "parry": 0.0, "pace": 1.05, "aggression": Aggression.WARY, "morale": 1.0, "nerve": 1.0, "wants": ["forage"],
		"kits": {
			"bandit_marauder": {"weapon": [["billhook", 0.3], ["pitchfork", 0.25], ["boar_spear", 0.25], ["spear", 0.2]], "shield": [["", 1.0]], "body": [["leather_jack", 0.8], ["gambeson", 0.2]],
				"legs": [["padded_chausses", 0.6], ["", 0.4]], "pack": [["sack", 0.6], ["", 0.4]]}}},
}


## Bosses' and lieutenants' names are a first name and a surname or byname, never used twice (Gangs).
const FIRST := ["Ralf", "Hob", "Jack", "Bess", "Gil", "Will", "Nan", "Tam", "Odo", "Ned", "Kit", "Mag", "Dickon",
	"Roger", "Alys", "Simkin", "Peg", "Hugh", "Col", "Wat", "Cuthbert", "Edric", "Joan", "Ivo", "Agnes", "Piers",
	"Hamo", "Isolda", "Rafe", "Gib"]
const LAST := ["Crowfoot", "Thatcher", "Sixfingers", "Mallory", "Ashby", "Scarlock", "Gristle", "Longshanks",
	"Fenwick", "Pike", "Harrow", "Blackwater", "Tolley", "Shaw", "Rook", "Cole", "the Tanner", "Hollins",
	"Mortlake", "Bramble", "the Flayer", "One-Eye", "the Red", "Greenhand", "Ditchwater", "Halfpenny", "Coldiron",
	"Nettles", "the Lame", "Gallowglass"]


static func style(id: String) -> Dictionary:
	return STYLES.get(id, STYLES.rabble)


static func colour(id: String) -> Color:
	return Color(str(style(id).colour))


## The kit overrides for one of the gang's men: slot -> [[item, weight]] (UnitKits.roll).
static func kit_for(id: String, unit: String) -> Dictionary:
	return style(id).get("kits", {}).get(unit, {})


## The men of one of a gang's parties, before its leader: as many as its style sends, one more at
## most as it grows (a style of a fixed size, the fenmen's three, never grows), drawn from its roster,
## their ranks between them never past its cap (a man who would go past it is swapped for a lesser
## one, or left out).
static func roll_units(id: String, dice: Dice, renown := 0) -> Array[String]:
	var s := style(id)
	var size: Array = s.size
	var most := int(size[1]) + (0 if int(size[0]) == int(size[1]) else GROWS_BY)
	var n := mini(most, dice.range_i(int(size[0]), int(size[1])) + int(renown / RENOWN_PER_MAN))
	var roster: Array = s.roster
	var cap := int(s.get("ranks", 0))
	var units: Array[String] = []
	var ranks := 0
	for i in n:
		var fits := roster.filter(func(r: Array) -> bool: return cap <= 0 or ranks + CombatRank.of(r[0]) <= cap)
		if fits.is_empty():
			break
		var u := str(dice.pick_weighted(fits.map(func(r: Array) -> String: return r[0]), fits.map(func(r: Array) -> float: return float(r[1]))))
		units.append(u)
		ranks += CombatRank.of(u)
	return units


## Metres between a gang's men when they close up, or the usual.
static func spacing(id: String, usual: float) -> float:
	return float(style(id).get("spacing", usual))
