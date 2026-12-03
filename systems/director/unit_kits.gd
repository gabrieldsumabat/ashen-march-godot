class_name UnitKits
extends RefCounted
## What each kind of enemy wears and carries, so his body can be stripped of all of it: his
## weapon, helm, coat, leggings, belt and pack. A kit matches the man in 3D: his weapon is the
## one he swings, and in his kind's own kit only the armoured (halberdiers, knights) wear metal; a
## side that arms its men better (FACTION_KITS, HOST_SETS) puts them in it. Everything taken off a
## body is worn from use and counts as found in the raid.
##   slot: [[item id, weight], ...]   ("" = nothing in that slot)

## Each kind's pool, from the poorest to the best armed. What he carries is what he strikes with
## (WeaponStats) and what he wears is what stops your blows, so his kit is most of how hard he is.
##   levy        farm and kitchen steel, a spear at best; rags or a jack
##   thrall      woodsmen's axes, a spear or a short blade; a jack, now and then a padded coat
##   marauder    axes, maces and hammers and a boar spear; padded, leggings now and then
##   raider      swords first, a mace, hammer or spear; padded, a cap or coif
##   halberdier  the polearms; mail or plates, an open helm or a bascinet
##   knight      the two-handed swords and the poleaxe; plate or plates, a closed helm
## The bandits' own men (2026-12-02); a gang's style puts its own weapons in their hands (GangStyles):
##   bandit_levy        cheap steel and rags
##   bandit_thrall      light for speed, and a sack to fill
##   bandit_marauder    a thrall a little better found: a belt and a shield
##   bandit_raider      a deserter or a sellsword: leather or old mail, a shield, a sword, axe or spear
##   bandit_lieutenant  mail and a polearm, to strike from behind his men
##   bandit_boss        mail, a kite shield and a good weapon
const KITS := {
	"levy": {
		"weapon": [["hatchet", 0.25], ["rough_hatchet", 0.1], ["cudgel", 0.2], ["seax", 0.15], ["rusty_knife", 0.15], ["spear", 0.15]],
		"shield": [["", 0.6], ["buckler", 0.15], ["round_shield", 0.25]], "head": [["coif", 0.3], ["", 0.7]], "body": [["leather_jack", 0.3], ["gambeson", 0.05], ["", 0.65]],
		"legs": [["padded_chausses", 0.1], ["", 0.9]], "belt": [["rope_belt", 0.6], ["", 0.4]]},
	"thrall": {
		"weapon": [["hatchet", 0.3], ["bearded_axe", 0.25], ["cudgel", 0.1], ["seax", 0.1], ["spear", 0.15], ["falchion", 0.1]],
		"shield": [["", 0.6], ["round_shield", 0.3], ["buckler", 0.1]], "head": [["coif", 0.4], ["", 0.6]], "body": [["leather_jack", 0.5], ["gambeson", 0.15], ["", 0.35]],
		"legs": [["padded_chausses", 0.2], ["", 0.8]], "belt": [["rope_belt", 0.7], ["", 0.3]], "pack": [["sack", 0.2], ["", 0.8]]},
	"marauder": {
		"weapon": [["bearded_axe", 0.4], ["flanged_mace", 0.15], ["war_hammer", 0.1], ["cudgel", 0.1], ["falchion", 0.1], ["boar_spear", 0.15]],
		"shield": [["", 0.45], ["round_shield", 0.4], ["buckler", 0.15]], "head": [["coif", 0.6], ["", 0.4]], "body": [["leather_jack", 0.35], ["gambeson", 0.5], ["", 0.15]],
		"legs": [["padded_chausses", 0.4], ["", 0.6]], "belt": [["leather_belt", 1.0]], "pack": [["satchel", 0.25], ["", 0.75]]},
	"raider": {
		"weapon": [["arming_sword", 0.4], ["falchion", 0.2], ["sabre", 0.05], ["flanged_mace", 0.1], ["war_hammer", 0.05], ["spear", 0.1], ["rondel_dagger", 0.05], ["seax", 0.05]],
		"shield": [["", 0.3], ["round_shield", 0.35], ["heater_shield", 0.15], ["buckler", 0.2]], "head": [["coif", 0.7], ["", 0.3]], "body": [["gambeson", 0.7], ["leather_jack", 0.3]],
		"legs": [["padded_chausses", 0.6], ["", 0.4]], "belt": [["leather_belt", 0.6], ["pouch_belt", 0.4]], "pack": [["satchel", 0.3], ["", 0.7]]},
	"halberdier": {
		"weapon": [["halberd", 0.5], ["billhook", 0.3], ["poleaxe", 0.2]], "head": [["kettle_helm", 0.5], ["nasal_helm", 0.2], ["bascinet", 0.3]],
		"body": [["mail_hauberk", 0.45], ["brigandine", 0.35], ["gambeson", 0.2]],
		"legs": [["mail_chausses", 0.35], ["padded_chausses", 0.5], ["plate_greaves", 0.15]], "belt": [["pouch_belt", 1.0]]},
	"knight": {
		"weapon": [["greatsword", 0.35], ["longsword", 0.3], ["estoc", 0.15], ["poleaxe", 0.2]], "head": [["great_helm", 0.45], ["bascinet", 0.55]],
		"body": [["plate_harness", 0.5], ["brigandine", 0.35], ["mail_hauberk", 0.15]],
		"legs": [["plate_greaves", 0.5], ["mail_chausses", 0.5]], "belt": [["baldric", 0.4], ["pouch_belt", 0.6]]},
	"bandit_levy": {
		"weapon": [["hatchet", 0.25], ["rough_hatchet", 0.15], ["cudgel", 0.2], ["seax", 0.15], ["rusty_knife", 0.15], ["spear", 0.1]],
		"shield": [["", 0.8], ["buckler", 0.1], ["round_shield", 0.1]], "head": [["coif", 0.2], ["", 0.8]], "body": [["leather_jack", 0.2], ["", 0.8]],
		"belt": [["rope_belt", 0.5], ["", 0.5]]},
	"bandit_thrall": {
		"weapon": [["hatchet", 0.3], ["seax", 0.25], ["cudgel", 0.15], ["spear", 0.15], ["rough_hatchet", 0.15]],
		"shield": [["", 0.85], ["buckler", 0.15]], "head": [["coif", 0.25], ["", 0.75]], "body": [["leather_jack", 0.5], ["", 0.5]],
		"belt": [["rope_belt", 0.7], ["", 0.3]], "pack": [["sack", 1.0]]},
	"bandit_marauder": {
		"weapon": [["bearded_axe", 0.35], ["hatchet", 0.2], ["flanged_mace", 0.15], ["cudgel", 0.1], ["spear", 0.2]],
		"shield": [["round_shield", 0.75], ["buckler", 0.25]], "head": [["coif", 0.5], ["", 0.5]], "body": [["leather_jack", 0.6], ["gambeson", 0.3], ["", 0.1]],
		"legs": [["padded_chausses", 0.25], ["", 0.75]], "belt": [["leather_belt", 1.0]], "pack": [["sack", 0.5], ["", 0.5]]},
	"bandit_raider": {
		"weapon": [["arming_sword", 0.3], ["falchion", 0.1], ["bearded_axe", 0.35], ["spear", 0.25]],
		"shield": [["round_shield", 0.5], ["heater_shield", 0.2], ["kite_shield", 0.1], ["buckler", 0.2]], "head": [["nasal_helm", 0.35], ["coif", 0.5], ["", 0.15]],
		"body": [["leather_jack", 0.35], ["gambeson", 0.35], ["mail_hauberk", 0.3]], "legs": [["padded_chausses", 0.5], ["mail_chausses", 0.1], ["", 0.4]],
		"belt": [["leather_belt", 0.6], ["pouch_belt", 0.4]], "pack": [["satchel", 0.3], ["", 0.7]]},
	"bandit_lieutenant": {
		"weapon": [["halberd", 0.45], ["billhook", 0.35], ["poleaxe", 0.2]], "head": [["kettle_helm", 0.5], ["nasal_helm", 0.5]], "body": [["mail_hauberk", 1.0]],
		"legs": [["padded_chausses", 0.6], ["mail_chausses", 0.4]], "belt": [["pouch_belt", 1.0]]},
	"bandit_boss": {
		"weapon": [["arming_sword", 0.35], ["war_hammer", 0.2], ["falchion", 0.15], ["flanged_mace", 0.15], ["sabre", 0.15]], "shield": [["kite_shield", 1.0]],
		"head": [["kettle_helm", 0.4], ["bascinet", 0.3], ["nasal_helm", 0.3]], "body": [["mail_hauberk", 0.7], ["brigandine", 0.3]],
		"legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]], "belt": [["pouch_belt", 0.5], ["baldric", 0.5]]},
	"order_man_at_arms": {
		"weapon": [["arming_sword", 0.35], ["bearded_axe", 0.3], ["flanged_mace", 0.35]], "shield": [["kite_shield", 1.0]],
		"head": [["kettle_helm", 0.5], ["nasal_helm", 0.5]], "body": [["mail_hauberk", 1.0]],
		"legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]], "belt": [["leather_belt", 1.0]]},
	"order_halberdier": {
		"weapon": [["halberd", 0.6], ["poleaxe", 0.2], ["billhook", 0.2]], "head": [["kettle_helm", 0.7], ["bascinet", 0.3]], "body": [["mail_hauberk", 1.0]],
		"legs": [["mail_chausses", 0.7], ["padded_chausses", 0.3]], "belt": [["pouch_belt", 1.0]]},
	"order_knight": {
		"weapon": [["greatsword", 0.5], ["war_hammer", 0.5]], "shield": [["heater_shield", 0.6], ["kite_shield", 0.4]],
		"head": [["great_helm", 0.6], ["bascinet", 0.4]], "body": [["plate_harness", 1.0]], "legs": [["plate_greaves", 1.0]], "belt": [["baldric", 1.0]]},
	"halqa": {
		"weapon": [["sabre", 0.5], ["flanged_mace", 0.5]], "shield": [["round_shield", 0.6], ["buckler", 0.4]],
		"head": [["turban_helm", 1.0]], "body": [["gambeson", 0.6], ["leather_jack", 0.4]],
		"legs": [["padded_chausses", 0.4], ["", 0.6]], "belt": [["leather_belt", 1.0]]},
	"royal_mamluk": {
		"weapon": [["war_hammer", 0.5], ["flanged_mace", 0.5]], "shield": [["buckler", 1.0]],
		"head": [["turban_helm", 1.0]], "body": [["lamellar_coat", 1.0]],
		"legs": [["mail_chausses", 0.7], ["padded_chausses", 0.3]], "belt": [["pouch_belt", 1.0]]},
}
## What a faction's men wear over their kind's usual kit (the Duke's Host has its own, HOST_SETS).
## slot -> [[item, weight]], as KITS.
const FACTION_KITS := {
	"mamluks": {
		"raider": {"weapon": [["sabre", 0.8], ["flanged_mace", 0.2]], "shield": [["buckler", 0.5], ["round_shield", 0.3], ["", 0.2]], "body": [["gambeson", 0.7], ["lamellar_coat", 0.3]],
			"head": [["turban_helm", 0.7], ["coif", 0.3]], "legs": [["padded_chausses", 0.5], ["", 0.5]], "belt": [["leather_belt", 1.0]]},
		"thrall": {"weapon": [["sabre", 0.6], ["flanged_mace", 0.2], ["seax", 0.2]], "shield": [["buckler", 0.5], ["", 0.5]], "body": [["gambeson", 0.6], ["leather_jack", 0.4]],
			"head": [["turban_helm", 0.5], ["", 0.5]], "belt": [["rope_belt", 1.0]]},
		"marauder": {"weapon": [["flanged_mace", 0.6], ["war_hammer", 0.4]], "shield": [["round_shield", 0.8], ["", 0.2]], "body": [["lamellar_coat", 1.0]],
			"head": [["turban_helm", 1.0]], "legs": [["mail_chausses", 0.5], ["padded_chausses", 0.5]], "belt": [["leather_belt", 1.0]]},
		"halberdier": {"weapon": [["halberd", 0.7], ["poleaxe", 0.3]], "body": [["lamellar_coat", 0.8], ["mail_hauberk", 0.2]], "head": [["turban_helm", 1.0]],
			"legs": [["mail_chausses", 0.5], ["padded_chausses", 0.5]]},
	},
	"order": {
		"raider": {"weapon": [["arming_sword", 0.6], ["flanged_mace", 0.4]], "shield": [["kite_shield", 0.9], ["", 0.1]], "body": [["mail_hauberk", 0.8], ["brigandine", 0.2]],
			"head": [["kettle_helm", 0.6], ["nasal_helm", 0.4]], "legs": [["mail_chausses", 0.5], ["padded_chausses", 0.5]], "belt": [["leather_belt", 1.0]]},
		"marauder": {"weapon": [["flanged_mace", 0.7], ["bearded_axe", 0.3]], "shield": [["kite_shield", 0.85], ["", 0.15]], "body": [["mail_hauberk", 0.7], ["gambeson", 0.3]], "head": [["kettle_helm", 0.6], ["nasal_helm", 0.4]],
			"legs": [["padded_chausses", 1.0]], "belt": [["leather_belt", 1.0]]},
		"halberdier": {"weapon": [["halberd", 0.4], ["poleaxe", 0.4], ["billhook", 0.2]], "body": [["mail_hauberk", 0.7], ["brigandine", 0.3]],
			"head": [["kettle_helm", 0.6], ["bascinet", 0.4]], "legs": [["mail_chausses", 0.7], ["plate_greaves", 0.3]]},
		"knight": {"weapon": [["longsword", 0.5], ["greatsword", 0.3], ["poleaxe", 0.2]], "body": [["plate_harness", 0.7], ["brigandine", 0.3]],
			"head": [["great_helm", 0.7], ["bascinet", 0.3]], "legs": [["plate_greaves", 0.7], ["mail_chausses", 0.3]]},
	},
}
## What a leader wears over his kind's kit: a boss or captain in mail and a helm, a lieutenant in a helm.
const BOSS_KIT := {"body": [["mail_hauberk", 0.6], ["brigandine", 0.4]], "head": [["kettle_helm", 0.4], ["bascinet", 0.4], ["nasal_helm", 0.2]],
	"legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]]}
const LIEUTENANT_KIT := {"head": [["nasal_helm", 0.6], ["kettle_helm", 0.4]], "body": [["gambeson", 0.5], ["mail_hauberk", 0.5]]}
## The Duke's Host by class, each in its own kit, and better kitted the better the Host knows you
## (HostNotice stage: 0 unknown, 1 armed, 2 watched, 3 hunted, 4 captains). For each kind, "from": the
## stage he first comes out at (FactionDb templates "notice"), and "grades": his kit there and at each
## stage after (the last kept). slot -> choices, over his kind's own (KITS).
##   levy        light troops and scouts: a hatchet, a seax or a cudgel, a jack at most; never mail
##   raider      men-at-arms: a sword and a shield, a padded coat and a helm, then mail
##   marauder    axemen: a bearded axe (a hammer or a mace later), padded, then mail
##   halberdier  a polearm and a helm, padded or mail, then mail and plate at the legs
##   knight      heavy armour: plate, a great helm or a bascinet, a two-handed sword
const HOST_SETS := {
	"levy": {"from": 0, "grades": [
		{"weapon": [["hatchet", 0.4], ["seax", 0.35], ["cudgel", 0.25]], "shield": [["round_shield", 0.2], ["", 0.8]], "head": [["coif", 0.3], ["", 0.7]],
			"body": [["leather_jack", 0.3], ["", 0.7]], "legs": [["", 1.0]], "belt": [["rope_belt", 0.7], ["", 0.3]]},
		{"weapon": [["seax", 0.4], ["hatchet", 0.4], ["flanged_mace", 0.2]], "shield": [["buckler", 0.3], ["round_shield", 0.2], ["", 0.5]], "head": [["coif", 0.6], ["", 0.4]],
			"body": [["leather_jack", 0.6], ["gambeson", 0.2], ["", 0.2]], "legs": [["", 1.0]], "belt": [["rope_belt", 0.6], ["leather_belt", 0.4]]},
		{"weapon": [["seax", 0.35], ["hatchet", 0.35], ["arming_sword", 0.3]], "shield": [["buckler", 0.4], ["round_shield", 0.3], ["", 0.3]], "head": [["coif", 0.5], ["nasal_helm", 0.3], ["", 0.2]],
			"body": [["leather_jack", 0.5], ["gambeson", 0.5]], "legs": [["padded_chausses", 0.3], ["", 0.7]], "belt": [["leather_belt", 1.0]]},
	]},
	"raider": {"from": 1, "grades": [
		{"weapon": [["arming_sword", 0.8], ["falchion", 0.2]], "shield": [["heater_shield", 0.5], ["round_shield", 0.5]], "head": [["nasal_helm", 0.6], ["coif", 0.4]],
			"body": [["gambeson", 0.7], ["leather_jack", 0.3]], "legs": [["padded_chausses", 0.5], ["", 0.5]], "belt": [["leather_belt", 1.0]]},
		{"weapon": [["arming_sword", 0.7], ["falchion", 0.3]], "shield": [["heater_shield", 0.6], ["kite_shield", 0.4]], "head": [["nasal_helm", 0.5], ["kettle_helm", 0.5]],
			"body": [["gambeson", 0.5], ["mail_hauberk", 0.5]], "legs": [["padded_chausses", 0.7], ["mail_chausses", 0.3]], "belt": [["pouch_belt", 1.0]]},
		{"weapon": [["arming_sword", 0.75], ["flanged_mace", 0.25]], "shield": [["heater_shield", 0.5], ["kite_shield", 0.5]], "head": [["kettle_helm", 0.6], ["bascinet", 0.4]],
			"body": [["mail_hauberk", 0.7], ["brigandine", 0.3]], "legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]], "belt": [["pouch_belt", 1.0]]},
	]},
	"marauder": {"from": 1, "grades": [
		{"weapon": [["bearded_axe", 0.8], ["flanged_mace", 0.2]], "shield": [["round_shield", 0.3], ["", 0.7]], "head": [["nasal_helm", 0.5], ["coif", 0.5]],
			"body": [["gambeson", 0.6], ["leather_jack", 0.4]], "legs": [["padded_chausses", 0.4], ["", 0.6]], "belt": [["leather_belt", 1.0]]},
		{"weapon": [["bearded_axe", 0.6], ["flanged_mace", 0.2], ["war_hammer", 0.2]], "shield": [["round_shield", 0.4], ["", 0.6]], "head": [["nasal_helm", 0.7], ["kettle_helm", 0.3]],
			"body": [["gambeson", 0.6], ["mail_hauberk", 0.4]], "legs": [["padded_chausses", 0.6], ["", 0.4]], "belt": [["leather_belt", 1.0]]},
		{"weapon": [["bearded_axe", 0.5], ["war_hammer", 0.3], ["flanged_mace", 0.2]], "shield": [["kite_shield", 0.3], ["round_shield", 0.3], ["", 0.4]], "head": [["kettle_helm", 0.6], ["nasal_helm", 0.4]],
			"body": [["mail_hauberk", 0.8], ["brigandine", 0.2]], "legs": [["mail_chausses", 0.4], ["padded_chausses", 0.6]], "belt": [["leather_belt", 1.0]]},
	]},
	"halberdier": {"from": 1, "grades": [
		{"weapon": [["halberd", 0.5], ["billhook", 0.3], ["poleaxe", 0.2]], "shield": [["", 1.0]], "head": [["kettle_helm", 0.5], ["nasal_helm", 0.5]],
			"body": [["gambeson", 0.6], ["mail_hauberk", 0.4]], "legs": [["padded_chausses", 0.7], ["", 0.3]], "belt": [["pouch_belt", 1.0]]},
		{"weapon": [["halberd", 0.5], ["billhook", 0.25], ["poleaxe", 0.25]], "shield": [["", 1.0]], "head": [["kettle_helm", 0.6], ["bascinet", 0.4]],
			"body": [["mail_hauberk", 0.6], ["brigandine", 0.4]], "legs": [["padded_chausses", 0.6], ["mail_chausses", 0.4]], "belt": [["pouch_belt", 1.0]]},
		{"weapon": [["halberd", 0.5], ["poleaxe", 0.35], ["billhook", 0.15]], "shield": [["", 1.0]], "head": [["bascinet", 0.6], ["kettle_helm", 0.4]],
			"body": [["brigandine", 0.5], ["mail_hauberk", 0.5]], "legs": [["mail_chausses", 0.7], ["plate_greaves", 0.3]], "belt": [["pouch_belt", 1.0]]},
	]},
	"knight": {"from": 3, "grades": [
		{"weapon": [["greatsword", 0.5], ["longsword", 0.3], ["estoc", 0.2]], "shield": [["", 1.0]], "head": [["great_helm", 0.5], ["bascinet", 0.5]],
			"body": [["plate_harness", 0.7], ["brigandine", 0.3]], "legs": [["plate_greaves", 0.7], ["mail_chausses", 0.3]], "belt": [["baldric", 0.4], ["pouch_belt", 0.6]]},
	]},
}
const WEAR := Vector2(0.25, 0.8)


static func has(unit: String) -> bool:
	return KITS.has(unit)


## slot -> Item for one man of this kind. Wearable items come worn. overrides: slot -> choices that
## replace his kind's (a bandit gang's style, GangStyles.kit_for).
static func roll(unit: String, dice: Dice, overrides := {}) -> Dictionary:
	var out := {}
	var kit: Dictionary = KITS.get(unit, {})
	for slot in Loadout.SLOTS:
		var choices: Array = overrides.get(slot, kit.get(slot, []))
		if choices.is_empty():
			continue
		var ids := []
		var weights := []
		for choice in choices:
			ids.append(choice[0])
			weights.append(float(choice[1]))
		var id := str(dice.pick_weighted(ids, weights))
		if id == "":
			continue
		var it := Item.found(id)
		if it.def().get("cond", false):
			it.condition = dice.range_f(WEAR.x, WEAR.y)
		out[slot] = it
	if out.has("weapon") and out.has("shield") and bool((out.weapon as Item).def().get("two_hand", false)):
		out.erase("shield")   # a knight who took up his greatsword leaves his shield
	return out


## A faction's kit for one of its men, over his kind's (FACTION_KITS; the Duke's Host by his class and
## how well it knows you, host_kit): slot -> choices.
static func faction_kit(faction: String, unit: String, host_stage := 0) -> Dictionary:
	if faction == FactionDb.HOST:
		return host_kit(unit, host_stage)
	return FACTION_KITS.get(faction, {}).get(unit, {})


## What a man of this party wears beyond his kind's usual kit: his gang's style, or his faction's; the
## Host's kit by how well it knows you (host_stage: HostNotice.stage_index, host_kit); a boss or captain
## in mail and a helm, a lieutenant in a helm (index: his place in the party, 0 its leader).
static func overrides(b: Warband, unit: String, index: int, host_stage := 0) -> Dictionary:
	var kit: Dictionary = GangStyles.kit_for(b.style, unit) if b.style != "" else faction_kit(b.faction, unit, host_stage)
	if FactionDb.leads(unit):
		return kit   # a bandit lieutenant or boss brings his own
	if index == 0 and b.leader_rank in [LeaderRank.BOSS, LeaderRank.CAPTAIN]:
		kit = kit.merged(BOSS_KIT, true)
	elif index == 0 and b.leader_rank == LeaderRank.LIEUTENANT:
		kit = kit.merged(LIEUTENANT_KIT, true)
	return kit


## A man of the Duke's Host in his class's kit (HOST_SETS) for this stage of its notice of you; {} for
## a kind it has no set for.
static func host_kit(unit: String, stage: int) -> Dictionary:
	var c: Dictionary = HOST_SETS.get(unit, {})
	if c.is_empty():
		return {}
	var grades: Array = c.grades
	return grades[clampi(stage - int(c.from), 0, grades.size() - 1)]


## Whether a man of this kind fights two-handed (his usual weapon takes both hands: no shield).
static func two_handed(unit: String) -> bool:
	return bool(ItemDb.def(main_weapon(unit)).get("two_hand", false)) if main_weapon(unit) != "" else false


## What a kit weighs, in kg.
static func weight_of(kit: Dictionary) -> float:
	var kg := 0.0
	for it in kit.values():
		kg += (it as Item).weight()
	return kg


## What a man of this kind carries on average, in kg (his kit by its odds): what slows him and
## his breath (Burden), as your own load does you.
static func expected_load(unit: String) -> float:
	var kg := 0.0
	var kit: Dictionary = KITS.get(unit, {})
	for slot in kit:
		for choice: Array in kit[slot]:
			if choice[0] != "":
				kg += float(ItemDb.def(choice[0]).weight) * float(choice[1])
	return kg


## The weapon a man of this kind most likely carries: what he swings and guards with.
static func main_weapon(unit: String) -> String:
	var best := ""
	var odds := -1.0
	for choice: Array in KITS.get(unit, {}).get("weapon", []):
		if float(choice[1]) > odds and choice[0] != "":
			best = choice[0]
			odds = float(choice[1])
	return best
