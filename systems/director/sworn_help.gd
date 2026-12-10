class_name SwornHelp
extends RefCounted
## A side sworn to you comes to your side in a fight (HolyWar.YOURS): a party of it that is at
## nothing else and near a party you are fighting falls on that party. It comes only against a party
## it could fight where the two stand (RaidDirector.could_fight), so the keepers of its base stay on
## their ground unless your fight is on it, as they fight anybody.

const WITHIN := 30.0      # metres from a fight of yours that a sworn party comes from


## Each party that comes, with the party it falls on: [[ally, foe], ...]. sworn: the sides sworn to
## you (RaidDirector.sworn); brawling: (Warband) -> bool, it is fighting another party already;
## could_fight: (Warband, Warband) -> bool.
static func who_comes(bands: Array[Warband], sworn: Array, brawling: Callable, could_fight: Callable) -> Array:
	var out := []
	for ally in bands:
		if ally.is_gone() or ally.engaged or ally.breaking or not ally.faction in sworn or brawling.call(ally):
			continue
		for foe in bands:
			if foe == ally or foe.is_gone() or not foe.engaged or brawling.call(foe) or foe.pos.distance_to(ally.pos) > WITHIN:
				continue
			if could_fight.call(ally, foe):
				out.append([ally, foe])
				break
	return out
