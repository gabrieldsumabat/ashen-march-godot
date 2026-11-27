class_name UnitKits
extends RefCounted
## What each kind of enemy wears and carries, so his body can be stripped of all of it: his
## weapon, helm, coat, leggings, belt and pack. A kit matches the man in 3D: his weapon is the
## one he swings, and only the armoured (halberdiers, knights) wear metal. Everything taken off a
## body is worn from use and counts as found in the raid.
##   slot: [[item id, weight], ...]   ("" = nothing in that slot)

const KITS := {
	"levy": {
		"weapon": [["hatchet", 0.5], ["cudgel", 0.25], ["seax", 0.15], ["rusty_knife", 0.1]], "shield": [["", 0.7], ["buckler", 0.15], ["round_shield", 0.15]], "head": [["coif", 0.3], ["", 0.7]], "body": [["leather_jack", 0.25], ["", 0.75]],
		"belt": [["rope_belt", 0.6], ["", 0.4]]},
	"thrall": {
		"weapon": [["hatchet", 0.45], ["bearded_axe", 0.3], ["cudgel", 0.15], ["seax", 0.1]], "shield": [["", 0.75], ["round_shield", 0.25]], "head": [["coif", 0.3], ["", 0.7]], "body": [["leather_jack", 0.4], ["", 0.6]],
		"belt": [["rope_belt", 0.7], ["", 0.3]], "pack": [["sack", 0.2], ["", 0.8]]},
	"marauder": {
		"weapon": [["bearded_axe", 0.7], ["flanged_mace", 0.15], ["cudgel", 0.15]], "shield": [["", 0.5], ["round_shield", 0.35], ["buckler", 0.15]], "head": [["coif", 0.4], ["", 0.6]], "body": [["leather_jack", 0.5], ["gambeson", 0.3], ["", 0.2]],
		"legs": [["padded_chausses", 0.3], ["", 0.7]], "belt": [["leather_belt", 1.0]], "pack": [["satchel", 0.25], ["", 0.75]]},
	"raider": {
		"weapon": [["arming_sword", 0.55], ["falchion", 0.25], ["flanged_mace", 0.1], ["seax", 0.1]], "shield": [["", 0.45], ["round_shield", 0.35], ["buckler", 0.2]], "head": [["coif", 0.4], ["", 0.6]], "body": [["gambeson", 0.6], ["leather_jack", 0.4]],
		"legs": [["padded_chausses", 0.4], ["", 0.6]], "belt": [["leather_belt", 0.6], ["pouch_belt", 0.4]], "pack": [["satchel", 0.3], ["", 0.7]]},
	"halberdier": {
		"weapon": [["halberd", 0.6], ["billhook", 0.25], ["poleaxe", 0.15]], "head": [["kettle_helm", 0.6], ["bascinet", 0.4]], "body": [["mail_hauberk", 0.6], ["brigandine", 0.4]],
		"legs": [["mail_chausses", 0.4], ["padded_chausses", 0.6]], "belt": [["pouch_belt", 1.0]]},
	"knight": {
		"weapon": [["greatsword", 0.5], ["longsword", 0.3], ["estoc", 0.2]], "head": [["great_helm", 0.5], ["bascinet", 0.5]], "body": [["plate_harness", 0.5], ["brigandine", 0.5]],
		"legs": [["plate_greaves", 0.5], ["mail_chausses", 0.5]], "belt": [["baldric", 0.4], ["pouch_belt", 0.6]]},
}
## What a faction's men wear over their kind's usual kit: the Duke's Host are the best armed men in
## the ruins, in mail and helms. slot -> [[item, weight]], as KITS.
const FACTION_KITS := {
	"host": {
		"marauder": {"weapon": [["bearded_axe", 0.5], ["flanged_mace", 0.35], ["war_hammer", 0.15]], "shield": [["kite_shield", 0.5], ["heater_shield", 0.3], ["", 0.2]], "body": [["gambeson", 0.5], ["mail_hauberk", 0.5]], "head": [["nasal_helm", 0.6], ["kettle_helm", 0.4]],
			"legs": [["padded_chausses", 0.7], ["", 0.3]], "belt": [["leather_belt", 1.0]]},
		"raider": {"weapon": [["arming_sword", 0.6], ["flanged_mace", 0.25], ["war_hammer", 0.15]], "shield": [["heater_shield", 0.6], ["kite_shield", 0.3], ["", 0.1]], "body": [["mail_hauberk", 0.6], ["brigandine", 0.4]], "head": [["kettle_helm", 0.6], ["bascinet", 0.4]],
			"legs": [["mail_chausses", 0.4], ["padded_chausses", 0.6]], "belt": [["pouch_belt", 1.0]]},
		"halberdier": {"weapon": [["halberd", 0.5], ["poleaxe", 0.3], ["billhook", 0.2]]},
	},
	"mamluks": {
		"raider": {"weapon": [["sabre", 0.8], ["flanged_mace", 0.2]], "shield": [["buckler", 0.5], ["round_shield", 0.3], ["", 0.2]], "body": [["gambeson", 0.7], ["lamellar_coat", 0.3]],
			"head": [["turban_helm", 0.7], ["coif", 0.3]], "legs": [["padded_chausses", 0.5], ["", 0.5]], "belt": [["leather_belt", 1.0]]},
		"thrall": {"weapon": [["sabre", 0.6], ["flanged_mace", 0.2], ["seax", 0.2]], "shield": [["buckler", 0.5], ["", 0.5]], "body": [["gambeson", 0.6], ["leather_jack", 0.4]],
			"head": [["turban_helm", 0.5], ["", 0.5]], "belt": [["rope_belt", 1.0]]},
		"marauder": {"weapon": [["flanged_mace", 0.6], ["war_hammer", 0.4]], "shield": [["round_shield", 0.8], ["", 0.2]], "body": [["lamellar_coat", 1.0]],
			"head": [["turban_helm", 1.0]], "legs": [["mail_chausses", 0.5], ["padded_chausses", 0.5]], "belt": [["leather_belt", 1.0]]},
		"halberdier": {"weapon": [["halberd", 1.0]], "body": [["lamellar_coat", 1.0]], "head": [["turban_helm", 1.0]]},
	},
	"order": {
		"raider": {"weapon": [["arming_sword", 0.6], ["flanged_mace", 0.4]], "shield": [["kite_shield", 0.9], ["", 0.1]], "body": [["mail_hauberk", 0.8], ["brigandine", 0.2]],
			"head": [["kettle_helm", 0.6], ["nasal_helm", 0.4]], "legs": [["mail_chausses", 0.5], ["padded_chausses", 0.5]], "belt": [["leather_belt", 1.0]]},
		"marauder": {"weapon": [["flanged_mace", 0.7], ["bearded_axe", 0.3]], "shield": [["kite_shield", 0.85], ["", 0.15]], "body": [["mail_hauberk", 0.7], ["gambeson", 0.3]], "head": [["kettle_helm", 0.6], ["nasal_helm", 0.4]],
			"legs": [["padded_chausses", 1.0]], "belt": [["leather_belt", 1.0]]},
	},
}
## What a leader wears over his kind's kit: a boss or captain in mail and a helm, a lieutenant in a helm.
const BOSS_KIT := {"body": [["mail_hauberk", 0.6], ["brigandine", 0.4]], "head": [["kettle_helm", 0.4], ["bascinet", 0.4], ["nasal_helm", 0.2]],
	"legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]]}
const LIEUTENANT_KIT := {"head": [["nasal_helm", 0.6], ["kettle_helm", 0.4]], "body": [["gambeson", 0.5], ["mail_hauberk", 0.5]]}
## The Duke's Host once it knows what you are (HostNotice "armed"): its men come in mail and helms,
## and its one-handed men with maces, hammers and big shields.
const HOST_ARMED := {"body": [["mail_hauberk", 0.7], ["brigandine", 0.3]], "head": [["kettle_helm", 0.5], ["bascinet", 0.3], ["nasal_helm", 0.2]], "legs": [["mail_chausses", 0.6], ["padded_chausses", 0.4]]}
const HOST_ARMED_HANDS := {"weapon": [["flanged_mace", 0.4], ["war_hammer", 0.3], ["arming_sword", 0.3]], "shield": [["heater_shield", 0.6], ["kite_shield", 0.4]]}
const WEAR := Vector2(0.25, 0.8)
const REACH_SPAN := Vector2(0.7, 1.3)   # how far a carried weapon stretches or shortens a man's reach
const HARM_SPAN := Vector2(0.5, 1.6)    # and how much harder or lighter it makes his blows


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
	return out


## A faction's kit for one of its men, over his kind's (FACTION_KITS): slot -> choices.
static func faction_kit(faction: String, unit: String) -> Dictionary:
	return FACTION_KITS.get(faction, {}).get(unit, {})


## What a man of this party wears beyond his kind's usual kit: his gang's style, or his faction's; the
## Host's heavier kit once it knows you (host_armed); a boss or captain in mail and a helm, a lieutenant
## in a helm (index: his place in the party, 0 its leader).
static func overrides(b: Warband, unit: String, index: int, host_armed: bool) -> Dictionary:
	var kit: Dictionary = GangStyles.kit_for(b.style, unit) if b.style != "" else faction_kit(b.faction, unit)
	if b.faction == "host" and host_armed:
		kit = kit.merged(HOST_ARMED, true)
		if not two_handed(unit) and not FactionDb.is_beast(unit):
			kit = kit.merged(HOST_ARMED_HANDS, true)
	if index == 0 and b.leader_rank in ["boss", "captain"]:
		kit = kit.merged(BOSS_KIT, true)
	elif index == 0 and b.leader_rank == "lieutenant":
		kit = kit.merged(LIEUTENANT_KIT, true)
	return kit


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


## How a weapon he carries changes a man armed for another (Raider._take_up): its reach and its
## harm as shares of the usual weapon's, within REACH_SPAN and HARM_SPAN (his animations only stretch
## so far).
static func fit(usual: Dictionary, carried: Dictionary) -> Dictionary:
	var reach := float(carried.get("reach", 1.0)) / maxf(0.1, float(usual.get("reach", 1.0)))
	var harm := float(carried.get("dmg", 1.0)) / maxf(1.0, float(usual.get("dmg", 1.0)))
	return {"reach": clampf(reach, REACH_SPAN.x, REACH_SPAN.y), "harm": clampf(harm, HARM_SPAN.x, HARM_SPAN.y)}


## The weapon a man of this kind most likely carries: what he swings and guards with.
static func main_weapon(unit: String) -> String:
	var best := ""
	var odds := -1.0
	for choice: Array in KITS.get(unit, {}).get("weapon", []):
		if float(choice[1]) > odds and choice[0] != "":
			best = choice[0]
			odds = float(choice[1])
	return best
