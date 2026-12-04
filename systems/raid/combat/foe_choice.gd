class_name FoeChoice
extends RefCounted
## Whom a man in a fight between parties goes at, chosen afresh twice a second (Brawls, PartyFight) so
## nobody is held to one foe who walks off while another cuts at him (the user, 2026-12-02). Each foe
## near him is weighed by how far off he is, less if he is at this man's throat, more if others of
## this man's party are on him already; what the man is about leans it; and he sticks with the one he
## has unless another is clearly better.
## A candidate: {"dist": metres, "at_me": he is going at this man, "marks": how many of this man's
## party are on him, "back_to_me": he has his back to this man, "current": he is this man's foe now,
## "isolated": none of his own stand near him, "duel_target": this man's royal mamluk has chosen him,
## "reeling": he is staggered or down, "finisher": this man goes first for such a man (a Carrion Lord),
## "strength": how much of a fighter he is (rank by the share of his health left), "struck_me": his blow
## came at this man a moment ago, "in_reach": he stands within this man's reach, "in_formation": he stands
## within reach of this man's formation (PartyFight.FORMATION_RANGE)}. Whatever the man is
## about, the foe cutting at him and the foe he can strike now count first (the user, 2026-12-02: "it
## constantly chases one while the second gets to attack it for free"); only a duel is seen through.
##   nearest  whoever is nearest (the rabble)
##   backs    whoever has his back turned (the knifemen)
##   spread   share the foes out, and answer whoever is at you (most men)
##   team     a foe one of his fellows is on, the two of them together (the Order's halberdier); but
##            any foe in his reach he strikes, one nobody else is on first (the user, 2026-12-03)
##   pair     a foe one of his fellows is on alone, or one drawn off from his own; never the one his
##            royal mamluk duels (the halqa)
##   duel     the strongest of them (a royal mamluk who has gone in)

const AT_ME := 3.0           # metres a foe at your throat counts nearer by
const MARKED := 1.5          # and a foe your fellows are on already counts further by, for each
const BACK_TURNED := 4.0     # a stalker counts a turned back this much nearer
const TEAM_UP := 6.0         # a halberdier counts a foe one of his fellows is on this much nearer, out of his reach
const PAIR_UP := 2.5         # a halqa counts a foe one fellow is on alone this much nearer
const DRAWN_OFF := 2.0       # and one drawn off from his own this much
const LEAVE_THE_DUEL := 8.0  # and the foe his royal mamluk duels this much further
const STRUCK_ME := 4.0       # a foe whose blow came at you in the last moments counts this much nearer
const IN_REACH := 2.5        # and one within reach of your weapon this much: a man you can strike beats one you chase
const FINISHES := 6.0        # a leader who finishes men (GangLeaders "finisher") counts a man reeling or down this much nearer
const STICK := 1.5           # another must be this much better to turn to him
const STICK_OUT_OF_REACH := 0.6   # and only this much while the one he has is out of his reach
const BEHIND_COS := -0.2     # a man faces away from you when you stand this far round behind his shoulders
const ISOLATED := 4.0        # metres from the nearest of his own, a man is drawn off
const NEAREST := "nearest"
const BACKS := "backs"
const SPREAD := "spread"
const TEAM := "team"
const PAIR := "pair"
const DUEL := "duel"


## His weight for one candidate under this intent: the lower, the likelier.
static func score(c: Dictionary, intent: String) -> float:
	var s := float(c.dist)
	var marks := maxi(0, int(c.get("marks", 0)))
	match intent:
		NEAREST:
			pass
		DUEL:
			s = -10.0 * float(c.get("strength", 0.0)) + 0.1 * float(c.dist)
		TEAM:
			s -= AT_ME if c.get("at_me", false) else 0.0
			if c.get("in_reach", false):
				s += MARKED * marks   # one in his reach he strikes, best one nobody else is on
			else:
				s -= TEAM_UP if marks >= 1 else 0.0
		PAIR:
			s -= AT_ME if c.get("at_me", false) else 0.0
			s += -PAIR_UP if marks == 1 else MARKED * maxi(0, marks - 1)
			s -= DRAWN_OFF if c.get("isolated", false) else 0.0
			s += LEAVE_THE_DUEL if c.get("duel_target", false) else 0.0
		_:
			s -= AT_ME if c.get("at_me", false) else 0.0
			s += MARKED * marks
			if intent == BACKS and c.get("back_to_me", false):
				s -= BACK_TURNED
	if intent != DUEL:
		s -= STRUCK_ME if c.get("struck_me", false) else 0.0
		s -= IN_REACH if c.get("in_reach", false) else 0.0
		s -= FINISHES if c.get("finisher", false) and c.get("reeling", false) else 0.0
	if c.get("current", false):
		s -= STICK if c.get("in_reach", false) or intent == DUEL else STICK_OUT_OF_REACH
	return s


## The index of the candidate he goes at, or -1 if there are none, in the order the user set
## (2026-12-02): first a foe within his reach; with none, one within his formation's range (he keeps his
## place in it meanwhile: Formation, Raider.anchor); only then anyone. Within each, the best by score.
## A royal mamluk's duel goes by strength alone.
static func pick(candidates: Array, intent: String) -> int:
	if intent == DUEL:
		return _best(candidates, intent, func(_c: Dictionary) -> bool: return true)
	for tier: Callable in [func(c: Dictionary) -> bool: return c.get("in_reach", false), func(c: Dictionary) -> bool: return c.get("in_formation", false)]:
		var k := _best(candidates, intent, tier)
		if k >= 0:
			return k
	return _best(candidates, intent, func(_c: Dictionary) -> bool: return true)


static func _best(candidates: Array, intent: String, fits: Callable) -> int:
	var best := -1
	var best_s := INF
	for i in candidates.size():
		if not fits.call(candidates[i]):
			continue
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


## What this man goes at: his kind's own way (FactionDb "fights"), else his party's.
static func intent_for(kind: String, tactic: String) -> String:
	return str(FactionDb.trait_of(kind, "fights", intent_of(tactic)))
