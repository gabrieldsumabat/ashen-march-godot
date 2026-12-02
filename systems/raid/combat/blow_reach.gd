class_name BlowReach
extends RefCounted
## How far a man's blow reaches: as far as his weapon is seen to go, and no further. A blow lands on
## whoever's body the weapon's tip came to during the strike, so a man who is out of the steel's way
## is out of the blow's; and the man swinging steps in until his weapon will reach.

const BODY := 0.35             # from a man's middle to the outside of him, m
const CUT_ARM := 0.35          # how far ahead of his middle his hand is in a cut
const STEP_INSIDE := 0.25      # he steps through to this far inside his reach as the blow falls
const CREEP_INSIDE := 0.2      # and creeps to this far inside it while he winds up: the same cut reaches a hand more or less each time
const CLOSEST := 0.85          # never nearer than two men can stand
const OVERHEAD := 0.82         # a cut from above comes down nearer him than a level cut goes out: this share of it
const TRUSTS := 0.25           # how much of a longer reach than he knew he believes at once


## The reach of a blow whose tip went tip_out metres from his middle (flat), never past his kind's.
static func seen(tip_out: float, kind_reach: float) -> float:
	return minf(kind_reach, tip_out + BODY)


## Whether a blow lands on someone dist metres away, middle to middle.
static func lands(dist: float, tip_out: float, kind_reach: float) -> bool:
	return dist <= seen(tip_out, kind_reach)


## The reach to expect of a cut with a weapon this long (hand to tip), before one has been swung.
static func guess(weapon_len: float, kind_reach: float, overhead := false) -> float:
	return seen(CUT_ARM + weapon_len, kind_reach) * (OVERHEAD if overhead else 1.0)


## What he takes a blow's reach to be, having known it as so much (none: 0) and now seen it reach
## so far. The same cut reaches a hand more or less each time: he believes a shorter reach at
## once, and a longer one only a little, so he stands where even his short cuts arrive.
static func remembered(known: float, now_seen: float) -> float:
	if known <= 0.0 or now_seen <= known:
		return now_seen
	return lerpf(known, now_seen, TRUSTS)


## How near he steps as the blow falls, for a blow that reaches this far.
static func step_to(reach: float) -> float:
	return maxf(CLOSEST, reach - STEP_INSIDE)


## How near he creeps while he winds up.
static func creep_to(reach: float) -> float:
	return maxf(CLOSEST, reach - CREEP_INSIDE)
