class_name TorchBearers
extends RefCounted
## Which men of a party carry a torch. A raid begins at dusk and ends in the dark, so a party
## lights its way: one man of it carries a torch, and a big party two, so that you see them
## coming and their light throws the shadows of the rest. Only a man with a hand to spare can:
## one whose weapon takes one hand and who has no shield on the other. The user (2026-12-01): "I
## want to make the map feel more alive with some of the bandits carrying torches to cast shadows".

const SECOND_FROM := 5   # a party of this many men has a second torch


## The men who carry one, as their places in the party. free_hand: for each man of the party,
## whether he has a hand to spare (false for one who is not there).
static func pick(free_hand: Array) -> Array[int]:
	var able: Array[int] = []
	for i in free_hand.size():
		if free_hand[i]:
			able.append(i)
	if able.is_empty():
		return []
	var bearers: Array[int] = [able[0]]
	if free_hand.size() >= SECOND_FROM and able.size() > 1:
		bearers.append(able[able.size() - 1])
	return bearers
