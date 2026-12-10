class_name SwingTurns
extends RefCounted
## Whose turn it is to swing: only a few swing at a man at once and the rest circle and wait their
## turn (horde etiquette). Turns are counted per target, so two factions fighting each other near
## you don't take turns with the blades aimed at you. A man has his turn from the moment he commits
## to a blow until it is over or dropped (RaiderBlows).

## The men who have a turn now, in the order they took it.
static var holding: Array = []


## Gives him a turn if his target has room for one more blade (Raider.attacker_limit). True if he
## has one, already or now.
static func take(r: Raider) -> bool:
	holding.assign(holding.filter(func(x): return is_instance_valid(x) and not x.dead))
	if r in holding:
		return true
	if holders(r.target) >= r.attacker_limit():
		return false
	holding.append(r)
	return true


static func release(r: Raider) -> void:
	holding.erase(r)


## How many standing men have a turn at this target.
static func holders(t: Fighter) -> int:
	return holding.filter(func(x): return is_instance_valid(x) and not x.dead and x.target == t).size()


## Whether he is waiting for a turn: he has none, and his target has no room for one.
static func waiting(r: Raider) -> bool:
	if r in holding:
		return false
	return holders(r.target) >= r.attacker_limit()


## A fight begins afresh: nobody has a turn.
static func clear() -> void:
	holding.clear()
