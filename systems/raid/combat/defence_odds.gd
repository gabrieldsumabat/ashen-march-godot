class_name DefenceOdds
extends RefCounted
## How an enemy meets a blow he sees coming (the browser version's raid-ai.js): his guard comes up
## by his skill, and the more he is hurt the harder he tries, a man fighting for his life; if not,
## he may step back out of reach. Badly hurt, he fights warily: gives ground more, swings less.

const BLOCK_FLOOR := 0.28      # the least of chances to get his guard up
const BLOCK_SKILL := 0.67      # and what his skill adds: 65% at rank 3, 85% at rank 5 (the user, 2026-12-03)
const DESPERATE := 0.45        # added when he is all but dead
const MOST_BLOCK := 0.9
const STEP_BACK_SKILL := 0.35
const STEP_BACK_HURT := 0.25
const WARY_HURT := 0.55        # this much of his life gone, and he fights warily


## hurt: how much of his life is gone, 0..1. shielded: a shield on his arm (ShieldRules.SHIELD_BLOCKS).
static func block_chance(skill: float, hurt: float, shielded := false) -> float:
	var c := BLOCK_FLOOR + skill * BLOCK_SKILL + DESPERATE * clampf(hurt, 0.0, 1.0) + (ShieldRules.SHIELD_BLOCKS if shielded else 0.0)
	return clampf(c, 0.0, MOST_BLOCK)


## If his guard does not come up, the chance he steps back out of reach.
static func step_back_chance(skill: float, hurt: float) -> float:
	return clampf(skill * STEP_BACK_SKILL + STEP_BACK_HURT * clampf(hurt, 0.0, 1.0), 0.0, 0.6)


## After a swing, the chance he gives ground before the next.
static func give_ground_chance(hurt: float) -> float:
	return 0.3 + (0.4 if hurt >= WARY_HURT else 0.0)


## How much longer he waits for his next swing.
static func patience(hurt: float) -> float:
	return 1.0 + (0.8 if hurt >= WARY_HURT else 0.0)


## Whether a man whose rank dodges (CombatRank "dodge") has the breath and is ready for one, by your
## dodge's rules (PlayerMovement): half its breath needed, and a moment between one dodge and the next.
static func can_dodge(rank_dodge: float, breath: float, now: float, ready_at: float) -> bool:
	return rank_dodge > 0.0 and breath >= PlayerMovement.DODGE_BREATH * PlayerMovement.BREATH_NEEDED and now >= ready_at
