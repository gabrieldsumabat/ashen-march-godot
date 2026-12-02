class_name TorchBearers
extends RefCounted
## Which man of a party carries its torch, and when it is lit. A raid begins at dusk and ends in
## the dark: once the light has gone a party lights its way, one man of it carrying a torch, so
## that you see them coming and its light throws the shadows of the rest. Only a man with a hand
## to spare can: one whose weapon takes one hand and who has no shield on the other. The user
## (2026-12-01): "The enemy should have one fighter with a torch when its dark so they can see.
## When its bright they dont need it."

const DARK_ENOUGH := 0.35   # how far night has fallen (RaidState.sky: 0 dusk, 1 night) before a torch is lit


## The man who carries it, as his place in the party, or -1 if nobody can. free_hand: for each man
## of the party, whether he has a hand to spare (false for one who is not there).
static func pick(free_hand: Array) -> int:
	for i in free_hand.size():
		if free_hand[i]:
			return i
	return -1


## Whether torches are lit: night has fallen far enough to need one.
static func lit(night: float) -> bool:
	return night >= DARK_ENOUGH
