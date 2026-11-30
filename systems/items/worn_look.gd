class_name WornLook
extends RefCounted
## What a person looks like for what they wear: which forged pieces to hang on the body, which
## regions of skin to hide under them, whether the hair shows, and which worn items have no forged
## piece yet and are still drawn in blocks.

const SLOTS := ["head", "body", "legs"]


## worn: slot -> item id (only the slots something is worn in). side: whose man he is.
## Returns {"pieces": slot -> piece, "hidden": [region], "hair": bool, "blocks": [slot]}.
static func of(worn: Dictionary, side: String) -> Dictionary:
	var pieces := {}
	var blocks: Array[String] = []
	for slot: String in SLOTS:
		var item := str(worn.get(slot, ""))
		var piece := WornDb.piece_for(item, side) if item != "" else ""
		if item != "" and piece == "":
			blocks.append(slot)
		if piece == "":
			piece = WornDb.clothes_for(side, slot)
		if piece != "":
			pieces[slot] = piece
	var hidden: Array[String] = []
	var hair := true
	for piece: String in pieces.values():
		var p: Dictionary = WornDb.PIECES[piece]
		hair = hair and bool(p.get("hair", true))
		for region: String in p.hides:
			if not hidden.has(region):
				hidden.append(region)
	return {"pieces": pieces, "hidden": hidden, "hair": hair, "blocks": blocks}
