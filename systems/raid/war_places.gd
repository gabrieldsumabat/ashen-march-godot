class_name WarPlaces
extends RefCounted
## Where the holy war's things lie in a raid (HolyWar, WarQuests). Each is on the map only while
## the quest that asks for it is in your hand, and is laid again every raid until it is handed
## in: the Emir's standard in the coffer by his pavilion, the abbey's keys in the chest of the
## cellarer's house, the sacristan's book in the locked sacristy, and the casket in the place the
## Order hid it this campaign, unless you keep it already.

## A thing to fetch -> the container it lies in.
const LIES_IN := {"emir_standard": "sultan_lines_coffer", "abbey_keys": "abbey_cellarer_chest", "sacristans_book": "sacristy_chest"}
## What the casket is hidden in, wherever it is: the first kind of these the place has.
const HIDDEN_IN := ["cache", "altar", "chest", "coffer", "desk", "sack", "crate", "barrel"]


## Lays what the quests in hand ask for, where nothing of it lies yet and you do not carry it.
## kept: how many of an item you keep already (the cellar and what you wear and carry). Returns
## the ids of the containers it put something in.
static func lay(raid: RaidState, war: HolyWar, kept: Callable) -> Array[String]:
	var into: Array[String] = []
	for side: String in HolyWar.SIDES:
		if not war.has_taken(side):
			continue
		for o: Dictionary in war.quest(side).objectives:
			if o.kind != "hand" or not LIES_IN.has(str(o.item)):
				continue
			if _put(raid, str(o.item), raid.container(LIES_IN[o.item]), kept):
				into.append(LIES_IN[o.item])
	if war.casket_sought():
		var hide := hiding_container(raid, war.hiding_place)
		if _put(raid, WarQuests.CASKET, hide, kept):
			into.append(hide.id)
	return into


## The container the casket is hidden in, in a zone of the map: the nearest to the zone's middle
## of the likeliest kind it has, unlocked. null if the zone has nothing to hide it in.
static func hiding_container(raid: RaidState, zone_id: String) -> RaidContainer:
	var zone := MapDb.zone_in(raid.map, zone_id)
	if zone.is_empty():
		return null
	for kind: String in HIDDEN_IN:
		var best: RaidContainer = null
		for c: RaidContainer in raid.containers.values():
			if c.kind != kind or c.lock_key != "" or c.pos.distance_to(zone.pos) > float(zone.radius):
				continue
			if best == null or c.pos.distance_to(zone.pos) < best.pos.distance_to(zone.pos):
				best = c
		if best:
			return best
	return null


static func _put(raid: RaidState, item_id: String, c: RaidContainer, kept: Callable) -> bool:
	if c == null or int(kept.call(item_id)) > 0 or _lies_somewhere(raid, item_id):
		return false
	c.hold([Item.found(item_id)] as Array[Item])
	return true


static func _lies_somewhere(raid: RaidState, item_id: String) -> bool:
	for c: RaidContainer in raid.containers.values():
		if c.grid.count(item_id) > 0:
			return true
	return false
