class_name PartyScale
extends RefCounted
## How the enemy grows for a co-op party (decided 2026-11-28): each extra player is a full share, a
## solo raid's worth of men again, elites and all, and all of it comes as bigger parties, never more
## of them. Each party of the director's takes its whole make-up again for every extra player, up to
## MOST_MEN. A titled leader (a boss, a lieutenant, a captain) stays the only one of his
## name: his place in the copy is a plain man of his kind. A guest who drops in brings a party of
## reinforcements by the roads (RaidDirector.party_joined). The campaign keeps a solo pace: each
## unnamed death weighs 1/players in what the raid tells it (the gangs' renown, the Host's notice).

const MOST_EACH := 6   # men in a party for each player up: the biggest a side sends alone (the Sultan's royal mamluk and five halqa)
const MOST_MEN := 12
## A reinforcing party comes in by a road this long after a guest drops in (seconds).
const REINFORCE_AFTER := Vector2(15.0, 30.0)


## The men a party of these units takes on for this many players, in the order they join it.
static func extra_men(units: Array, players: int) -> Array[String]:
	var out: Array[String] = []
	if players <= 1:
		return out
	var room := mini(MOST_MEN, MOST_EACH * players) - units.size()
	for p in players - 1:
		for u in units:
			if out.size() >= room:
				return out
			out.append(str(u))
	return out


## A party cut to MOST_EACH men: its leader and those first in it stay.
static func trim(b: Warband) -> void:
	if b.units.size() > MOST_EACH:
		b.units.resize(MOST_EACH)
		b.alive.resize(MOST_EACH)
		b.saw_you.resize(MOST_EACH)
		b.prices.resize(MOST_EACH)


## How much one death weighs in what the raid tells the campaign: a named man (rank) always whole,
## any other a share of the party that faced him.
static func death_share(rank: String, players: int) -> float:
	return 1.0 if rank != "" else 1.0 / maxf(1.0, float(players))


## How many of one party may be in the fight at once, for this many players up (the rest wait their
## turn): StrategyBook's own number for each of them.
static func most_in_a_fight(players: int) -> int:
	return StrategyBook.MOST_IN_A_FIGHT * maxi(1, players)
