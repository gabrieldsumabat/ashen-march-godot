class_name RaidSetup
extends RefCounted
## Builds a RaidState from a static map and a seed: the loot, the open road, the captives, the
## weather. The same options always give the same raid, which is what lets party members agree.

## options:
##   map_id, seed, day, start_id
##   abundance  how much is left to find on this map (CampaignDirector), default 1
##   rescued    traders already brought home: {id: true}
##   minutes    overrides the map's raid length (for tests and short demo runs)
static func create(options: Dictionary) -> RaidState:
	var map_id := str(options.map_id)
	var map := MapDb.get_map(map_id)
	assert(not map.is_empty(), "unknown map " + map_id)
	var raid := RaidState.new()
	var dice := Dice.new(int(options.get("seed", 1)))
	raid.map_id = map_id
	raid.map = map
	raid.tier = int(map.tier)
	raid.day = int(options.get("day", 1))
	raid.seed_value = dice.seed_value
	raid.start_id = str(options.get("start_id", map.starts[0].id))
	raid.duration = float(options.get("minutes", map.minutes)) * 60.0
	raid.weather = Weather.for_day(map_id, raid.day)
	raid.event = Weather.event_for_day(map_id, raid.day)
	raid.spent = options.get("spent", {})
	_roll_loot(raid, dice.fork("loot"), float(options.get("abundance", 1.0)))
	raid.road_open = roll_open_road(map_id, raid.start_id, dice.fork("exits"))
	_place_captives(raid, options.get("rescued", {}))
	return raid


## One road out is open each raid, never the one you came in by.
static func roll_open_road(map_id: String, start_id: String, dice: Dice) -> String:
	var roads := []
	for e in MapDb.get_map(map_id).exits:
		if e.rule == "road" and e.id != start_id:
			roads.append(e.id)
	return str(dice.pick(roads)) if not roads.is_empty() else ""


## Each container draws by its kind and its place (LootTables.PLACES), better the nearer it stands to
## the castle gate (LootQuality; a bandits' hold keeps its own); what a place has every raid ("sure")
## lies in one of its stores, picked by the dice.
static func _roll_loot(raid: RaidState, dice: Dice, abundance: float) -> void:
	var sure_at := _sure_stores(raid.map.containers, dice)
	for def in raid.map.containers:
		var c := RaidContainer.make(def.id, def.kind, def.pos, def.get("lock", ""))
		c.where = str(def.get("where", ""))
		c.place = str(def.get("place", ""))
		var items := LootRoller.roll(def.get("table", def.kind), raid.tier, dice, abundance, c.place, LootQuality.of(raid.map, c.place, def.pos))
		if sure_at.get(c.place, "") == c.id:
			for s: Array in LootTables.sure_in(c.place):
				items.push_front(Item.found(str(s[0]), dice.range_i(int(s[1]), int(s[2]))))
		for extra in def.get("extra", []):
			if not raid.spent.has(extra):
				items.push_front(Item.found(extra))
		LootRoller.fill(c.grid, items)
		raid.containers[c.id] = c


## The traders the map holds who are not home yet: only traders are ever held, and once each is
## brought home nobody is.
static func _place_captives(raid: RaidState, rescued: Dictionary) -> void:
	for def in raid.map.get("captives", []):
		if not rescued.has(def.id):
			raid.captives[def.id] = {"key": def.id, "id": def.id, "name": def.name, "pos": def.pos, "freed_by": -1}


## For each kind of place with something sure in it, the store it lies in: {place: container id}.
static func _sure_stores(containers: Array, dice: Dice) -> Dictionary:
	var stores := {}
	for def in containers:
		var place := str(def.get("place", ""))
		if not LootTables.sure_in(place).is_empty() and str(def.kind) in LootTables.STORES and def.get("lock", "") == "":
			if not stores.has(place):
				stores[place] = []
			stores[place].append(str(def.id))
	var out := {}
	for place in stores:
		out[place] = dice.pick(stores[place])
	return out
