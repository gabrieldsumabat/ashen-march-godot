class_name GangStyles
extends RefCounted
## How each kind of bandit gang fights and what it carries. Four gangs are in the hills at a time,
## each of a different style (Gangs); a gang's parties are built from its roster, armed from its
## kits, fight by its strategies and come for what it wants.
##   names       what such a gang calls itself (one is taken at random, never twice at once)
##   colour      its sash and the cloth of its shirts
##   roster      [unit, weight]: who it fields; elite: who renown brings (a boss is always "raider")
##   strategies  [StrategyBook strategy, weight]
##   heavy       the share of blows that are heavies; feint: of swings that are feints
##   parry       added to a man's parry skill; pace: his speed; aggression: an Aggression level
##   morale      times the chance a party breaks when its elite falls (low: they stand)
##   wants       what its looting parties come for (FactionDb.WANTS)
##   kits        unit -> slot -> [[item, weight]], over UnitKits.KITS (one-handed weapons for one-handed men)
##   mark        what its men wear on their heads in its colour: hood, band, cap or scarf

const STYLES := {
	"brutes": {
		"names": ["the Gallows Lot", "the Hammermen", "the Butcher's Boys"],
		"colour": "5c3a1e", "mark": "band", "roster": [["marauder", 3.0], ["thrall", 2.0]], "elite": "raider",
		"strategies": [["pillage", 3.0], ["scavenge", 1.0]],
		"heavy": 0.55, "feint": 0.0, "parry": 0.0, "pace": 0.95, "aggression": Aggression.BOLD, "morale": 0.4, "wants": ["iron"],
		"kits": {
			"marauder": {"weapon": [["bearded_axe", 0.5], ["war_hammer", 0.25], ["cudgel", 0.25]], "shield": [["", 0.75], ["round_shield", 0.25]], "body": [["gambeson", 0.6], ["leather_jack", 0.4]], "head": [["coif", 0.5], ["", 0.5]]},
			"thrall": {"weapon": [["bearded_axe", 0.5], ["cudgel", 0.5]], "shield": [["", 0.85], ["round_shield", 0.15]], "body": [["leather_jack", 0.6], ["", 0.4]]},
			"raider": {"weapon": [["falchion", 0.6], ["war_hammer", 0.4]], "shield": [["", 0.6], ["round_shield", 0.4]], "body": [["gambeson", 1.0]], "head": [["nasal_helm", 0.5], ["coif", 0.5]]}}},
	"knifemen": {
		"names": ["the Lean Dogs", "the Quick Knives", "the Alley Rats"],
		"colour": "3c4a3a", "mark": "scarf", "roster": [["levy", 3.0], ["thrall", 1.0]], "elite": "raider",
		"strategies": [["ambush", 2.0], ["scavenge", 2.0]],
		"heavy": 0.15, "feint": 0.3, "parry": 0.05, "pace": 1.12, "aggression": Aggression.WARY, "morale": 1.4, "wants": ["silver"],
		"kits": {
			"levy": {"weapon": [["seax", 0.5], ["rusty_knife", 0.3], ["hatchet", 0.2]], "shield": [["buckler", 0.4], ["", 0.6]], "body": [["", 0.8], ["leather_jack", 0.2]], "head": [["", 1.0]]},
			"thrall": {"weapon": [["seax", 0.5], ["hatchet", 0.5]], "shield": [["buckler", 0.3], ["", 0.7]], "body": [["leather_jack", 0.3], ["", 0.7]]},
			"raider": {"weapon": [["falchion", 0.5], ["rondel_dagger", 0.5]], "shield": [["buckler", 0.7], ["", 0.3]], "body": [["leather_jack", 1.0]], "head": [["", 1.0]]}}},
	"deserters": {
		"names": ["the Tallymen", "the Broken Company", "the Turncoats"],
		"colour": "4a5568", "mark": "band", "roster": [["marauder", 2.0], ["raider", 1.0], ["levy", 1.0]], "elite": "raider",
		"strategies": [["scavenge", 2.0], ["ambush", 1.0], ["pillage", 1.0]],
		"heavy": 0.3, "feint": 0.1, "parry": 0.15, "pace": 1.0, "aggression": Aggression.WARY, "morale": 0.7, "wants": ["iron", "silver"],
		"kits": {
			"marauder": {"weapon": [["bearded_axe", 1.0]], "shield": [["round_shield", 0.6], ["kite_shield", 0.2], ["", 0.2]], "body": [["gambeson", 0.8], ["mail_hauberk", 0.2]], "head": [["coif", 0.6], ["nasal_helm", 0.4]], "legs": [["padded_chausses", 0.6], ["", 0.4]]},
			"raider": {"weapon": [["arming_sword", 0.8], ["flanged_mace", 0.2]], "shield": [["kite_shield", 0.5], ["round_shield", 0.4], ["", 0.1]], "body": [["gambeson", 0.6], ["mail_hauberk", 0.4]], "head": [["nasal_helm", 0.6], ["kettle_helm", 0.4]], "legs": [["padded_chausses", 1.0]]},
			"levy": {"weapon": [["hatchet", 1.0]], "shield": [["round_shield", 0.5], ["", 0.5]], "body": [["gambeson", 0.5], ["", 0.5]], "head": [["coif", 0.6], ["", 0.4]]}}},
	"rabble": {
		"names": ["the Ditchers", "the Scrapers", "the Mudlarks"],
		"colour": "8a7a4a", "mark": "cap", "roster": [["levy", 3.0], ["thrall", 2.0]], "elite": "marauder",
		"strategies": [["scavenge", 4.0], ["pillage", 1.0]],
		"heavy": 0.2, "feint": 0.0, "parry": 0.0, "pace": 1.05, "aggression": Aggression.TIMID, "morale": 1.6, "wants": ["food"],
		"kits": {
			"levy": {"weapon": [["cudgel", 0.4], ["hatchet", 0.3], ["rusty_knife", 0.3]], "shield": [["", 0.85], ["round_shield", 0.15]], "body": [["", 1.0]], "head": [["", 1.0]]},
			"thrall": {"weapon": [["hatchet", 0.4], ["cudgel", 0.4], ["bearded_axe", 0.2]], "shield": [["", 0.85], ["round_shield", 0.15]], "body": [["", 0.8], ["leather_jack", 0.2]]},
			"marauder": {"weapon": [["bearded_axe", 0.6], ["cudgel", 0.4]], "shield": [["round_shield", 0.4], ["", 0.6]], "body": [["leather_jack", 1.0]]}}},
	"crows": {
		"names": ["the Crows", "the Rooks", "the Black Hoods"],
		"colour": "1e1e24", "mark": "hood", "roster": [["thrall", 2.0], ["marauder", 1.0]], "elite": "raider",
		"strategies": [["ambush", 4.0], ["scavenge", 1.0]],
		"heavy": 0.45, "feint": 0.15, "parry": 0.05, "pace": 1.05, "aggression": Aggression.WARY, "morale": 0.8, "wants": ["physic"],
		"kits": {
			"thrall": {"weapon": [["bearded_axe", 0.4], ["seax", 0.3], ["hatchet", 0.3]], "shield": [["buckler", 0.35], ["", 0.65]], "body": [["leather_jack", 0.7], ["", 0.3]], "head": [["coif", 0.5], ["", 0.5]]},
			"marauder": {"weapon": [["bearded_axe", 1.0]], "shield": [["buckler", 0.5], ["", 0.5]], "body": [["leather_jack", 0.6], ["gambeson", 0.4]], "head": [["coif", 1.0]]},
			"raider": {"weapon": [["falchion", 0.4], ["arming_sword", 0.3], ["rondel_dagger", 0.3]], "shield": [["buckler", 0.6], ["", 0.4]], "body": [["gambeson", 1.0]], "head": [["coif", 1.0]]}}},
	"fenmen": {
		"names": ["the Marsh Boys", "the Eel Catchers", "the Fen Wardens"],
		"colour": "3e5a52", "mark": "hood", "roster": [["thrall", 3.0], ["marauder", 1.0]], "elite": "marauder",
		"strategies": [["scavenge", 2.0], ["ambush", 2.0]],
		"heavy": 0.35, "feint": 0.1, "parry": 0.0, "pace": 1.08, "aggression": Aggression.WARY, "morale": 1.0, "wants": ["food", "iron"],
		"kits": {
			"thrall": {"weapon": [["bearded_axe", 0.6], ["seax", 0.4]], "shield": [["round_shield", 0.45], ["", 0.55]], "body": [["leather_jack", 0.8], ["", 0.2]], "legs": [["padded_chausses", 0.3], ["", 0.7]]},
			"marauder": {"weapon": [["bearded_axe", 0.7], ["cudgel", 0.3]], "shield": [["round_shield", 0.6], ["", 0.4]], "body": [["leather_jack", 1.0]], "legs": [["padded_chausses", 1.0]]}}},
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
