class_name WornDb
extends RefCounted
## The forged pieces people wear (assets/people/<piece>.glb, made by forge/wardrobe.py) and which
## items show as which piece. One piece a slot: a layered look (mail under a tabard) is one piece.
##   slot:   head, body or legs; "sash" for the sash of a man's side, "bonds" for a captive's rope,
##           "apron" and "cloak" for what a gang's boss wears over his coat (GangLeaders "wears")
##   hides:  the body regions under it (BodyRegions), so skin never shows through
##   hair:   false if it covers the hair (and with it a beard, unless "beard" says otherwise)
##   livery: it carries its side's colours itself, so no sash goes over it
##   dyed:   forged pale and dyed by the game in the wearer's colour (his gang's, his side's)
##   cloth:  plain cloth that a man with a colour of his own (a gang boss) wears dyed in it

const OVER_SLOTS := ["sash", "bonds", "apron", "cloak"]   # what goes on over the three a man is dressed in (WornLook.SLOTS)

const _COAT := ["torso", "upper_arms", "hips"]
const _SLEEVED := ["torso", "upper_arms", "forearms", "hips"]
const _HARNESS := ["torso", "upper_arms", "forearms", "hands", "hips"]
const _LEGS := ["hips", "thighs", "calves", "feet"]

const PIECES := {
	"coif_padded": {"slot": "head", "hides": [], "hair": false},
	"kettle_coif": {"slot": "head", "hides": [], "hair": false},
	"nasal_helm": {"slot": "head", "hides": [], "hair": false},
	"bascinet": {"slot": "head", "hides": [], "hair": false},
	"great_helm": {"slot": "head", "hides": [], "hair": false},
	"turban_helm": {"slot": "head", "hides": [], "hair": false},
	"mail_coif": {"slot": "head", "hides": [], "hair": false},
	"skull_cap": {"slot": "head", "hides": [], "hair": false},
	"straw_hat": {"slot": "head", "hides": [], "hair": false, "beard": true},
	"wool_hood": {"slot": "head", "hides": [], "hair": false},
	"barbute": {"slot": "head", "hides": [], "hair": false},
	"turban": {"slot": "head", "hides": []},
	"mark_hood": {"slot": "head", "hides": [], "hair": false, "dyed": true},
	"mark_band": {"slot": "head", "hides": [], "dyed": true},
	"mark_cap": {"slot": "head", "hides": [], "dyed": true},
	"mark_scarf": {"slot": "head", "hides": [], "dyed": true, "beard": false},
	"wimple": {"slot": "head", "hides": [], "hair": false},
	"headscarf": {"slot": "head", "hides": [], "hair": false},
	"tunic_plain": {"slot": "body", "hides": _SLEEVED, "cloth": true},
	"gown_maud": {"slot": "body", "hides": _SLEEVED},
	"gown_ysolde": {"slot": "body", "hides": _SLEEVED},
	"habit": {"slot": "body", "hides": _SLEEVED},
	"smith_apron": {"slot": "body", "hides": _SLEEVED},
	"tunic_host": {"slot": "body", "hides": _SLEEVED, "livery": true},
	"tunic_order": {"slot": "body", "hides": _SLEEVED, "livery": true},
	"tunic_mamluk": {"slot": "body", "hides": _SLEEVED, "livery": true},
	"gambeson": {"slot": "body", "hides": _SLEEVED, "cloth": true},
	"gambeson_order": {"slot": "body", "hides": _SLEEVED, "livery": true},
	"leather_jack": {"slot": "body", "hides": _SLEEVED, "cloth": true},
	"padded_jack": {"slot": "body", "hides": _SLEEVED, "cloth": true},
	"breastplate": {"slot": "body", "hides": _SLEEVED},
	"kaftan": {"slot": "body", "hides": _SLEEVED},
	"mail_plain": {"slot": "body", "hides": _COAT},
	"mail_tabard_duke": {"slot": "body", "hides": _HARNESS, "livery": true},
	"mail_surcoat_order": {"slot": "body", "hides": _COAT, "livery": true},
	"brigandine": {"slot": "body", "hides": _COAT, "cloth": true},
	"brigandine_order": {"slot": "body", "hides": _COAT, "livery": true},
	"lamellar_coat": {"slot": "body", "hides": _COAT},
	"plate_harness": {"slot": "body", "hides": _HARNESS},
	"trousers_shoes": {"slot": "legs", "hides": _LEGS, "cloth": true},
	"hose_boots": {"slot": "legs", "hides": _LEGS},
	"padded_chausses": {"slot": "legs", "hides": _LEGS, "cloth": true},
	"leg_wraps": {"slot": "legs", "hides": _LEGS, "cloth": true},
	"leather_greaves": {"slot": "legs", "hides": _LEGS},
	"mail_chausses": {"slot": "legs", "hides": _LEGS},
	"plate_greaves": {"slot": "legs", "hides": _LEGS},
	"circlet_crude": {"slot": "head", "hides": []},
	"hood_crow": {"slot": "head", "hides": [], "hair": false},
	"scarf_long": {"slot": "head", "hides": [], "cloth": true, "beard": false},
	"mail_tabard_sergeant": {"slot": "body", "hides": _COAT, "livery": true},
	"apron_butcher": {"slot": "apron", "hides": []},
	"cloak_reeds": {"slot": "cloak", "hides": []},
	"sash": {"slot": "sash", "hides": [], "dyed": true},
	"rope_bonds": {"slot": "bonds", "hides": []},
}

## item id -> side -> the piece it shows as on that side's men ("": any side with none of its own).
const WORN := {
	"coif": {"": "coif_padded"},
	"straw_hat": {"": "straw_hat"},
	"wool_hood": {"": "wool_hood"},
	"skull_cap": {"": "skull_cap"},
	"mail_coif": {"": "mail_coif"},
	"nasal_helm": {"": "nasal_helm"},
	"kettle_helm": {"": "kettle_coif"},
	"bascinet": {"": "bascinet"},
	"barbute": {"": "barbute"},
	"great_helm": {"": "great_helm"},
	"turban_helm": {"": "turban_helm"},
	"leather_jack": {"": "leather_jack"},
	"padded_jack": {"": "padded_jack"},
	"kaftan": {"": "kaftan"},
	"breastplate": {"": "breastplate"},
	"gambeson": {"": "gambeson", "order": "gambeson_order"},
	"mail_hauberk": {"": "mail_plain", "host": "mail_tabard_duke", "order": "mail_surcoat_order"},
	"brigandine": {"": "brigandine", "order": "brigandine_order"},
	"lamellar_coat": {"": "lamellar_coat"},
	"plate_harness": {"": "plate_harness"},
	"padded_chausses": {"": "padded_chausses"},
	"leg_wraps": {"": "leg_wraps"},
	"leather_greaves": {"": "leather_greaves"},
	"mail_chausses": {"": "mail_chausses"},
	"plate_greaves": {"": "plate_greaves"},
}

## side -> slot -> what its men wear there with no armour on: their clothes, not an item ("": any
## side with none of its own).
const CLOTHES := {
	"": {"body": "tunic_plain", "legs": "trousers_shoes"},
	"host": {"body": "tunic_host", "legs": "hose_boots"},
	"order": {"body": "tunic_order"},
	"mamluks": {"body": "tunic_mamluk", "head": "turban"},
}

## A bandit gang's mark (GangStyles "mark") -> what its men wear on a bare head, in its colour.
const MARKS := {"hood": "mark_hood", "band": "mark_band", "cap": "mark_cap", "scarf": "mark_scarf"}

## What a kind wears when he has been given no kit of his own (the arena's plain waves).
const USUAL := {
	"halberdier": {"head": "kettle_helm", "body": "brigandine"},
	"knight": {"head": "great_helm", "body": "plate_harness", "legs": "plate_greaves"},
}


static func piece_for(item_id: String, side: String) -> String:
	var by_side: Dictionary = WORN.get(item_id, {})
	return str(by_side.get(side, by_side.get("", "")))


static func clothes_for(side: String, slot: String) -> String:
	var own: Dictionary = CLOTHES.get(side, {})
	return str(own.get(slot, (CLOTHES[""] as Dictionary).get(slot, "")))


static func is_livery(piece: String) -> bool:
	return bool((PIECES.get(piece, {}) as Dictionary).get("livery", false))


static func is_dyed(piece: String) -> bool:
	return bool((PIECES.get(piece, {}) as Dictionary).get("dyed", false))


static func is_cloth(piece: String) -> bool:
	return bool((PIECES.get(piece, {}) as Dictionary).get("cloth", false))
