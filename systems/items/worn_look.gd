class_name WornLook
extends RefCounted
## What a person looks like for what they wear: which forged pieces to hang on the body, which
## regions of skin to hide under them, and whether the hair shows.

const SLOTS := ["head", "body", "legs"]


## worn: slot -> item id (only the slots something is worn in). side: whose man he is. mark: his
## gang's mark (GangStyles "mark"), worn on a head with nothing else on it. sashed: he wears his
## side's sash, unless his coat carries its colours itself. own: slot -> piece, what is his alone (a
## gang boss's, GangLeaders.wears): on his head in place of his gang's mark while it is bare; on his
## body or legs in place of what the armour he wears there shows as, for as long as he wears it;
## in any other slot (an apron, a cloak) over the rest.
## Returns {"pieces": slot -> piece, "hidden": [region], "hair": bool, "beard": bool} (hair, beard:
## whether his own show).
static func of(worn: Dictionary, side: String, mark := "", sashed := false, own := {}) -> Dictionary:
	var pieces := {}
	for slot: String in SLOTS:
		var item := str(worn.get(slot, ""))
		var piece := WornDb.piece_for(item, side) if item != "" else ""
		if own.has(slot) and (item == "") == (slot == "head"):
			piece = str(own[slot])
		if piece == "" and slot == "head" and item == "":
			piece = str(WornDb.MARKS.get(mark, ""))
		if piece == "":
			piece = WornDb.clothes_for(side, slot)
		if piece != "":
			pieces[slot] = piece
	for slot: String in own:
		if not SLOTS.has(slot):
			pieces[slot] = own[slot]
	if sashed and not WornDb.is_livery(str(pieces.get("body", ""))):
		pieces["sash"] = "sash"
	return seen_in(pieces)


## The look of someone in these very pieces (slot -> piece): a trader, a captive.
static func seen_in(pieces: Dictionary) -> Dictionary:
	var hidden: Array[String] = []
	var hair := true
	var beard := true
	for piece: String in pieces.values():
		var p: Dictionary = WornDb.PIECES[piece]
		hair = hair and bool(p.get("hair", true))
		beard = beard and bool(p.get("beard", p.get("hair", true)))
		for region: String in p.hides:
			if not hidden.has(region):
				hidden.append(region)
	return {"pieces": pieces, "hidden": hidden, "hair": hair, "beard": beard}
