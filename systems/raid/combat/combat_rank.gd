class_name CombatRank
extends RefCounted
## How well a man fights, 1 to 5, by his kind and his place in his party. Each rank reads you
## sooner and strikes with more:
##   1  light blows only; slow to see yours coming; a held heavy only after 3 s
##   2  heavy blows (yellow: a guard is smashed aside by them)
##   3  heavy blows that no guard stops (red)
##   4  parries, shoves, and feints a heavy into a quick light
##   5  less warning of his blows, answers yours at once (a held heavy after 1 s), chains his
##      blows and strikes into your recovery
##   skill        how often he gets his guard up to a blow he sees coming (DefenceOdds.block_chance)
##   react        seconds he needs to answer a blow he sees coming
##   charge_read  seconds you must hold a heavy before he raises his guard against it
##   heavy        the share of his blows that are heavy; red: the share of those no guard stops
##   parry        his parry odds (ShieldRules.parry_odds); feint: the share of his heavies he feints
##   tell         how much quicker his heavy wind-ups come than a plain man's (less warning; never slower:
##                a low rank is weak by what he does, not by how long he takes to do it);
##                tell_light: his light ones (never quicker than a plain man's: they must stay blockable)
##   chain        the chance he comes again at once after a blow
##   punish       whether your recovery from a blow is an opening to him
##   tempo        times the pause before his next blow: the better he is, the more he swings and
##                the sooner (the user, 2026-12-02: higher ranks more aggressive)
##   breath       his share of a full bar of breath (BreathRules.BREATH, yours): all of it at rank 5,
##                15% less each rank down (the user, 2026-12-03)
##   dodge        the share of the blows he would guard that he sidesteps instead, by your dodge's rules
##                (DefenceOdds.can_dodge); he dodges, too, a blow he cannot afford to hold or would step
##                back from. Rank 5 only (the user, 2026-12-03)

const MOST := 5
const TABLE := {
	1: {"skill": 0.25, "react": 0.35, "charge_read": 3.0, "heavy": 0.0, "red": 0.0, "parry": 0.0, "feint": 0.0, "shoves": false, "tell": 1.0, "tell_light": 1.0, "chain": 0.0, "punish": false, "tempo": 1.2, "breath": 0.4, "dodge": 0.0},
	2: {"skill": 0.4, "react": 0.26, "charge_read": 2.5, "heavy": 0.25, "red": 0.0, "parry": 0.0, "feint": 0.0, "shoves": false, "tell": 1.0, "tell_light": 1.0, "chain": 0.0, "punish": false, "tempo": 1.1, "breath": 0.55, "dodge": 0.0},
	3: {"skill": 0.55, "react": 0.18, "charge_read": 2.0, "heavy": 0.3, "red": 0.25, "parry": 0.0, "feint": 0.0, "shoves": false, "tell": 1.0, "tell_light": 1.0, "chain": 0.1, "punish": false, "tempo": 1.0, "breath": 0.7, "dodge": 0.0},
	4: {"skill": 0.7, "react": 0.1, "charge_read": 1.5, "heavy": 0.35, "red": 0.3, "parry": 0.3, "feint": 0.25, "shoves": true, "tell": 1.08, "tell_light": 1.0, "chain": 0.2, "punish": false, "tempo": 0.8, "breath": 0.85, "dodge": 0.0},
	5: {"skill": 0.85, "react": 0.04, "charge_read": 1.0, "heavy": 0.4, "red": 0.35, "parry": 0.5, "feint": 0.3, "shoves": true, "tell": 1.2, "tell_light": 1.0, "chain": 0.4, "punish": true, "tempo": 0.65, "breath": 1.0, "dodge": 0.3},
}
## A plain man's rank by his kind; one not named here is a 3. Knights are always rank 5 (the user,
## 2026-12-02), the Duke's here and the Order's in FIXED.
const BY_KIND := {"levy": 1, "thrall": 1, "marauder": 2, "raider": 3, "halberdier": 3, "knight": 5}
## The bandits' men are their rank whatever their place (the user, 2026-12-02): a lieutenant and a
## boss are kinds of their own.
const FIXED := {"bandit_levy": 1, "bandit_thrall": 1, "bandit_marauder": 1, "bandit_raider": 2, "bandit_lieutenant": 3, "bandit_boss": 4,
	"order_man_at_arms": 3, "order_halberdier": 3, "order_knight": 5, "halqa": 3,
	"host_levy": 1, "host_footman": 2, "host_sergeant": 3, "host_man_at_arms": 3, "host_halberdier": 3, "host_captain": 4, "host_knight": 5}
## Kinds whose rank is rolled when they come out (the user, 2026-12-02): [least, most].
const ROLLED := {"royal_mamluk": [4, 5]}


## His rank: his kind's, one more for a lieutenant, the most for a boss or a captain; a kind whose
## rank is fixed (FIXED) keeps it, and one whose rank is rolled (ROLLED) counts as its least.
static func of(kind: String, leader_rank := "") -> int:
	if FIXED.has(kind):
		return int(FIXED[kind])
	if ROLLED.has(kind):
		return int(ROLLED[kind][0])
	if leader_rank in [LeaderRank.BOSS, LeaderRank.CAPTAIN]:
		return MOST
	var n := int(BY_KIND.get(kind, 3))
	if leader_rank != "":
		n += 1
	return clampi(n, 1, MOST)


## His rank as he comes out: rolled for a kind that rolls it (ROLLED), else of().
static func roll(kind: String, leader_rank: String, dice: Dice) -> int:
	if ROLLED.has(kind):
		return dice.range_i(int(ROLLED[kind][0]), int(ROLLED[kind][1]))
	return of(kind, leader_rank)


## A rank's numbers (TABLE).
static func numbers(rank: int) -> Dictionary:
	return TABLE[clampi(rank, 1, MOST)]


## His breath, a full bar of it, by his rank, and by his kind where it says so (FactionDb "breath": the
## halqa's 1.15, the user, 2026-12-03).
static func breath(rank: int, kind := "") -> float:
	return BreathRules.BREATH * float(numbers(rank).breath) * float(FactionDb.trait_of(kind, "breath", 1.0))


## Whether he raises his guard against a heavy you have held this long.
static func reads_charge(rank: int, held: float) -> bool:
	return held >= float(numbers(rank).charge_read)


## Whether he parries, shoves and feints.
static func is_cunning(rank: int) -> bool:
	return bool(numbers(rank).shoves)
