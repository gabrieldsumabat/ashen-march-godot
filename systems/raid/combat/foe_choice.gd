class_name FoeChoice
extends RefCounted
## Whom a man in a fight between parties goes at, chosen afresh twice a second (Brawls) so nobody is
## held to one foe who walks off while another cuts at him (the user, 2026-12-02). Each foe near him
## is weighed by how far off he is, less if he is at this man's throat, more if others of this man's
## party are on him already; what his party is about leans it (a knifeman wants a back turned to him,
## the rabble the nearest man); and he sticks with the one he has unless another is clearly better.
## A candidate: {"dist": metres, "at_me": he is going at this man, "marks": how many of this man's
## party are on him, "back_to_me": he has his back to this man, "current": he is this man's foe now}.

const AT_ME := 3.0           # metres a foe at your throat counts nearer by
const MARKED := 1.5          # and a foe your fellows are on already counts further by, for each
const BACK_TURNED := 4.0     # a stalker counts a turned back this much nearer
const STICK := 1.5           # another must be this much better to turn to him
const BEHIND_COS := -0.2     # a man faces away from you when you stand this far round behind his shoulders
const NEAREST := "nearest"   # intent: whoever is nearest (the rabble)
const BACKS := "backs"       # intent: whoever has his back turned (the knifemen)
const SPREAD := "spread"     # intent: share the foes out, and answer whoever is at you (the rest)


## His weight for one candidate under this intent: the lower, the likelier.
static func score(c: Dictionary, intent: String) -> float:
	var s := float(c.dist)
	if intent != NEAREST:
		if c.get("at_me", false):
			s -= AT_ME
		s += MARKED * maxi(0, int(c.get("marks", 0)))
	if intent == BACKS and c.get("back_to_me", false):
		s -= BACK_TURNED
	if c.get("current", false):
		s -= STICK
	return s


## The index of the candidate he goes at, or -1 if there are none.
static func pick(candidates: Array, intent: String) -> int:
	var best := -1
	var best_s := INF
	for i in candidates.size():
		var s := score(candidates[i], intent)
		if s < best_s:
			best_s = s
			best = i
	return best


## What a party's way of fighting makes its men go at (StrategyBook tactics).
static func intent_of(tactic: String) -> String:
	match tactic:
		StrategyBook.MOB, StrategyBook.RUSH:
			return NEAREST
		StrategyBook.STALK:
			return BACKS
	return SPREAD
