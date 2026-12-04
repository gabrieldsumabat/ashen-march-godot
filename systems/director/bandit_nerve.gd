class_name BanditNerve
extends RefCounted
## Whether a bandit party falls on another party (or on you), goes round it, or runs for a way out
## with what it carries (the user, 2026-12-02). It weighs:
##   - the odds: its men against theirs, by number and rank (CombatRank: a boss is worth four levies)
##   - its gang's way (GangStyles "nerve": how far the odds must favour it; crows want a fight that
##     someone else began)
##   - what it has to lose: the fuller its sacks, the better the odds must be
## A party already in the fight fights: it does not turn its back on men at its throat.
## Another party it meets it weighs as a chance, not a rule (fight_chance; the user, 2026-12-04): a
## gang is out to get rich, so it falls on
##   - a gang it holds a grudge against when the two are near even (RIVAL)
##   - another gang's party only when it is the stronger and that party carries something worth
##     taking (GANG: the prey's haul against what its own party cost)
##   - the Duke's men seldom, and only at long odds: they carry little worth the risk (HOST)
## Its gang's daring (GangStyles "daring") may take it into a fight that is near even, a small edge
## its way: brutes often, fenmen hardly ever. The farther off a party is, the less it goes out of its
## way to.

const FIGHT := "fight"
const AROUND := "around"           # goes round them and keeps at its errand
const FLEE := "flee"               # makes for a way out, round them, with what it carries
const PLAYER_RANK := 3             # what one of you counts for in the odds: a seasoned man
const LOOT_RISK := 1.0             # a full party wants the odds this much better again
const FLEES_WITH := 0.3            # a party this full runs rather than going round and carrying on
const THIRD_PARTY := 0.6           # falling on men already fighting someone else: the odds needed shrink so
const ONLY_THIRD_PARTY := 2.0      # a gang that waits for others' fights (crows) wants this much more to start its own

const RIVAL := "rival"               # a party of a gang it holds a grudge against
const GANG := "gang"                 # a party of any other gang
const HOST := "host"                 # the Duke's men, or anyone of no gang
const NEAR := 12.0                   # metres within which two parties come to blows (Brawls.START_RANGE)
const NOTICE := 20.0                 # metres within which it sees another party and weighs it (the user, 2026-12-04: not from far off)
const FAR_SHARE := 0.4               # at NOTICE it is this much as keen as close in
const RIVAL_EVEN := Vector2(0.75, 1.1)   # a grudge: it begins to want the fight at these odds (against those it needs), and wants it fully at these
const PREY_ODDS := Vector2(1.3, 2.2)     # another gang's party: the same, only when it is clearly the stronger
const PRIZE_FULL := 0.5              # and the prey's haul, worth this share of its own party's cost, draws it fully
const HOST_PULL := 0.3               # the Duke's men are worth so little to it that it is at best this keen
const HOST_ODDS := Vector2(1.3, 2.5)
const DARING_ODDS := Vector2(0.95, 1.15)  # the odds, man for man, at which its gang's daring (GangStyles "daring") comes in, and in full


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


## How likely it is to fall on a party it has come within NOTICE of, 0..1. kind: RIVAL, GANG or HOST;
## prize: what that party carries, as a share of what this one cost its gang (GangBank); dist: metres
## between them.
static func fight_chance(style: Dictionary, ours: int, theirs: int, fill: float, foe_busy: bool, kind: String, prize: float, dist: float) -> float:
	var edge := (float(ours) / maxf(1.0, float(theirs))) / odds_needed(style, fill, foe_busy)
	var keen := 0.0
	match kind:
		RIVAL:
			keen = _ramp(edge, RIVAL_EVEN)
		GANG:
			keen = _ramp(edge, PREY_ODDS) * clampf(prize / PRIZE_FULL, 0.0, 1.0)
		_:
			keen = HOST_PULL * _ramp(edge, HOST_ODDS)
	var dares := float(style.get("daring", 0.0)) * _ramp(float(ours) / maxf(1.0, float(theirs)), DARING_ODDS)
	keen = maxf(keen, dares * (HOST_PULL if kind == HOST else 1.0))
	return keen * lerpf(1.0, FAR_SHARE, clampf((dist - NEAR) / (NOTICE - NEAR), 0.0, 1.0))


static func _ramp(x: float, from_to: Vector2) -> float:
	return clampf((x - from_to.x) / (from_to.y - from_to.x), 0.0, 1.0)
