class_name BanditNerve
extends RefCounted
## Whether a bandit party falls on another party (or on you), goes round it, or runs for a way out
## with what it carries (the user, 2026-12-02). It weighs:
##   - the odds: its men against theirs, by number and rank (CombatRank: a boss is worth four levies)
##   - its gang's way (GangStyles "nerve": how far the odds must favour it; crows want a fight that
##     someone else began)
##   - what it has to lose: the fuller its sacks, the better the odds must be
## A party already in the fight fights: it does not turn its back on men at its throat.

const FIGHT := "fight"
const AROUND := "around"           # goes round them and keeps at its errand
const FLEE := "flee"               # makes for a way out, round them, with what it carries
const PLAYER_RANK := 3             # what one of you counts for in the odds: a seasoned man
const LOOT_RISK := 1.0             # a full party wants the odds this much better again
const FLEES_WITH := 0.3            # a party this full runs rather than going round and carrying on
const THIRD_PARTY := 0.6           # falling on men already fighting someone else: the odds needed shrink so
const ONLY_THIRD_PARTY := 2.0      # a gang that waits for others' fights (crows) wants this much more to start its own


## What a party's living men count for in a fight: each man's rank.
static func strength(units: Array) -> int:
	var n := 0
	for u in units:
		n += CombatRank.of(str(u))
	return n


## What a party of players counts for.
static func players_strength(count: int) -> int:
	return PLAYER_RANK * maxi(1, count)


## The odds this party needs before it fights, by its gang's way, what it carries, and whether its foe
## is already busy with someone else.
static func odds_needed(style: Dictionary, fill: float, foe_busy: bool) -> float:
	var need := float(style.get("nerve", 1.0)) * (1.0 + LOOT_RISK * clampf(fill, 0.0, 1.0))
	if foe_busy:
		need *= THIRD_PARTY
	elif style.get("strategy", "") == StrategyBook.PROWL:
		need *= ONLY_THIRD_PARTY
	return need


## What it does: FIGHT, AROUND or FLEE. ours, theirs: strength; fill: how full its sacks are (0..1);
## foe_busy: its foe is fighting someone else; engaged: it is in the fight already.
static func decide(style: Dictionary, ours: int, theirs: int, fill: float, foe_busy: bool, engaged: bool) -> String:
	if engaged:
		return FIGHT
	var odds := float(ours) / maxf(1.0, float(theirs))
	if odds >= odds_needed(style, fill, foe_busy):
		return FIGHT
	return FLEE if fill >= FLEES_WITH else AROUND
