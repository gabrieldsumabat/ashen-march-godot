class_name WornDb
extends RefCounted
## The forged pieces people wear (assets/people/<piece>.glb, made by the forge) and which items
## show as which piece. One piece a slot: a layered look (mail under a tabard) is one piece.
##   slot:  head, body or legs
##   hides: the body regions under it (BodyRegions), so skin never shows through
##   hair:  false if it covers the hair

const PIECES := {
	"kettle_coif": {"slot": "head", "hides": ["neck"], "hair": false},
	"mail_tabard_duke": {"slot": "body", "hides": ["torso", "upper_arms", "forearms", "hands", "hips"]},
	"hose_boots": {"slot": "legs", "hides": ["hips", "thighs", "calves", "feet"]},
}

## item id -> side -> the piece it shows as on that side's men ("" for any side). An item with no
## piece here is still drawn the old way, in blocks (Armour), until its piece is forged.
const WORN := {
	"kettle_helm": {"host": "kettle_coif"},
	"mail_hauberk": {"host": "mail_tabard_duke"},
}

## side -> slot -> what its men wear there under or without armour: their clothes, not an item.
const CLOTHES := {
	"host": {"legs": "hose_boots"},
}


static func piece_for(item_id: String, side: String) -> String:
	var by_side: Dictionary = WORN.get(item_id, {})
	return str(by_side.get(side, by_side.get("", "")))


static func clothes_for(side: String, slot: String) -> String:
	return str((CLOTHES.get(side, {}) as Dictionary).get(slot, ""))
