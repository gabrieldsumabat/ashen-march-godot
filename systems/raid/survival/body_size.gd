class_name BodySize
extends RefCounted
## How big a man of the enemy's body is (Body), by what he is: his place in the party and his kind.

## How many of your body an enemy's is, every part alike, by what he is (body_for): a plain man
## yours; a lieutenant or a man-at-arms (a raider, a halberdier) half as much again; a knight or a
## boss twice. What he wears does the rest of making him hard to kill.
const SIZES := {"man": 1.0, "lieutenant": 1.5, "man_at_arms": 1.5, "knight": 2.0, "boss": 2.0}
## The kinds who are men-at-arms or knights, whatever their place in the party.
const KIND_RANKS := {"raider": "man_at_arms", "halberdier": "man_at_arms", "knight": "knight",
	"bandit_raider": "man_at_arms", "bandit_lieutenant": "lieutenant", "bandit_boss": "boss",
	"order_man_at_arms": "man_at_arms", "order_halberdier": "man_at_arms", "order_knight": "knight", "royal_mamluk": "knight",
	"host_sergeant": "man_at_arms", "host_man_at_arms": "man_at_arms", "host_halberdier": "man_at_arms", "host_captain": "boss", "host_knight": "knight"}


## An enemy's body by his rank (SIZES), all of it times scale (a fever's toll, a grown gang's boss).
static func body_for(rank: String, scale := 1.0) -> Body:
	return Body.new(float(SIZES.get(rank, 1.0)) * scale)


## The rank his body is sized by: his place in the party (a lieutenant, a boss), or what his kind
## is (a man-at-arms, a knight), whichever is the bigger.
static func rank_of(kind: String, place := "man") -> String:
	var by_kind := str(KIND_RANKS.get(kind, "man"))
	return by_kind if float(SIZES[by_kind]) > float(SIZES.get(place, 1.0)) else place
