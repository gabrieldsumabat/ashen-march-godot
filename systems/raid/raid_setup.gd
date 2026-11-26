class_name RaidSetup
extends RefCounted
## Builds a RaidState from a static map and a seed: the loot, the open road, the captives, the
## weather. The same options always give the same raid, which is what lets party members agree.

const CAPTIVE_CHANCE := 0.35
const CAPTIVE_CHANCE_TAKEN := 0.8   # the day's event "taken": more villagers roped and kept


## options:
##   map_id, seed, day, start_id
##   abundance  how much is left to find on this map (CampaignDirector), default 1
##   rescued    named captives already brought home: {id: true}
##   minutes    overrides the map's raid length (for tests and short demo runs)
static func create(options: Dictionary) -> RaidState:
	var map_id := str(options.get("map_id", "dunmere"))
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
	_place_captives(raid, dice.fork("captives"), options.get("rescued", {}))
	return raid


## One road out is open each raid, never the one you came in by.
static func roll_open_road(map_id: String, start_id: String, dice: Dice) -> String:
	var roads := []
	for e in MapDb.get_map(map_id).exits:
		if e.rule == "road" and e.id != start_id:
			roads.append(e.id)
	return str(dice.pick(roads)) if not roads.is_empty() else ""


static func _roll_loot(raid: RaidState, dice: Dice, abundance: float) -> void:
	for def in raid.map.containers:
		var c := RaidContainer.make(def.id, def.kind, def.pos, def.get("lock", ""))
		c.where = str(def.get("where", ""))
		var items := LootRoller.roll(def.get("table", def.kind), raid.tier, dice, abundance)
		for extra in def.get("extra", []):
			if not raid.spent.has(extra):
				items.push_front(Item.found(extra))
		LootRoller.fill(c.grid, items)
		raid.containers[c.id] = c


static func _place_captives(raid: RaidState, dice: Dice, rescued: Dictionary) -> void:
	var chance := CAPTIVE_CHANCE_TAKEN if raid.event == "taken" else CAPTIVE_CHANCE
	var n := 0
	for def in raid.map.get("captives", []):
		var named: bool = def.get("named", false)
		if named and rescued.has(def.id):
			continue
		if not named and not dice.chance(chance):
			continue
		n += 1
		var key := str(def.id) if named else "captive_%d" % n
		var who: String = str(def.name) if named else str(dice.pick(VillagerNames.NAMES))
		raid.captives[key] = {"key": key, "id": str(def.id) if named else "", "name": who, "pos": def.pos, "freed_by": -1}
