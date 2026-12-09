class_name StrategyBook
extends RefCounted
## How an enemy party behaves, chosen from its faction and its make-up.
## A strategy is an objective (what the party does while it hasn't found you) and a tactic (how it
## fights once it has). Each faction has a playbook: for each kind of party composition, the
## strategies it may pick and how likely each is.
##
## Compositions:
##   lone_elite   one elite                 elite_led    an elite with fodder
##   fodder_pack  two or more fodder        lone         one fodder
##
## Tactics give every member a CombatRole for the 3D fighters (Raider.role).

const PATROL_LINE := "patrol_line"
const HOLD_POST := "hold_post"
const HOLD_GATE := "hold_gate"
const SCAVENGE := "scavenge"
const MANHUNT := "manhunt"
const ASSAULT := "assault"
const SHADOW := "shadow"

const PROWL := "prowl"

const RUSH := "rush"
const LINE := "line"
const FLANK := "flank"
const SKIRMISH := "skirmish"
const HARRY := "harry"
const STALK := "stalk"
const MOB := "mob"
const CLOSE := "close"

const STRATEGIES := {
	# the bandit gangs' ways (GangStyles "strategy")
	"loot_line": {"objective": "loot", "tactic": "line", "label": "looting"},
	"loot_stalk": {"objective": "loot", "tactic": "stalk", "label": "looting"},
	"loot_mob": {"objective": "loot", "tactic": "mob", "label": "looting"},
	"prowl": {"objective": "prowl", "tactic": "flank", "label": "keeping to the dark"},
	"patrol_line": {"objective": "patrol", "tactic": "line", "label": "on patrol"},
	"patrol_rush": {"objective": "patrol", "tactic": "rush", "label": "on patrol"},
	"sweep_flank": {"objective": "patrol", "tactic": "flank", "label": "sweeping the ground"},
	"hold_post": {"objective": "guard", "tactic": "line", "label": "holding a post"},
	"ambush": {"objective": "guard", "tactic": "flank", "label": "lying in wait"},
	"scavenge": {"objective": "loot", "tactic": "skirmish", "label": "scavenging"},
	"pillage": {"objective": "loot", "tactic": "rush", "label": "pillaging"},
	"manhunt": {"objective": "hunt", "tactic": "flank", "label": "hunting"},
	"hold_gate": {"objective": "gate", "tactic": "line", "label": "holding a gate"},
	"range_harry": {"objective": "patrol", "tactic": "harry", "label": "ranging the roads"},
	"assault": {"objective": "assault", "tactic": "harry", "label": "coming against a place"},
	"shadow": {"objective": "shadow", "tactic": "line", "label": "keeping after the casket"},
	# the Duke's Host's (the user, 2026-12-03): each party keeps close about its leader, not in a line
	"hold_place": {"objective": "guard", "tactic": "close", "label": "holding a place"},
	"walk_road": {"objective": "road_patrol", "tactic": "close", "label": "walking the road"},
}

## attackers: how many may swing at once (a savage party one more). crowd: how near you may come
## to a wary party that has seen you before it sets on you. break_chance: the odds fodder run when
## their elite falls.
const TACTICS := {
	"line": {"label": "holds a line", "says": "close up and come on in a line", "attackers": 2, "crowd": 6.0, "break_chance": 0.6},
	"rush": {"label": "rushes", "says": "rush you", "attackers": 3, "crowd": 8.0, "break_chance": 0.25},
	"flank": {"label": "flanks", "says": "spread out to flank you", "attackers": 2, "crowd": 7.0, "break_chance": 0.5},
	"skirmish": {"label": "skirmishes", "says": "circle, looking for an opening", "attackers": 2, "crowd": 4.5, "break_chance": 0.8},
	"harry": {"label": "harries", "attackers": 3, "crowd": 6.0, "break_chance": 0.5},
	"stalk": {"label": "stalks", "says": "spread round you and wait for your back", "attackers": 2, "crowd": 5.0, "break_chance": 0.9},
	"mob": {"label": "mobs", "says": "come at you all at once", "attackers": 4, "crowd": 9.0, "break_chance": 0.6},
	"close": {"label": "keeps close about its leader", "says": "close up about their leader and come on", "attackers": 2, "crowd": 6.0, "break_chance": 0.5},
}

const BOOK := {
	"host": {   # what RaidHost does not set itself: it holds places and walks the roads
		"elite_led": [["hold_place", 1.0], ["walk_road", 1.0]],
		"fodder_pack": [["walk_road", 1.0]],
		"lone_elite": [["hold_place", 1.0]],
		"lone": [["walk_road", 1.0]],
	},
	"bandits": {
		"elite_led": [["scavenge", 3.0], ["ambush", 2.0], ["pillage", 1.0]],
		"fodder_pack": [["scavenge", 4.0], ["ambush", 1.0], ["pillage", 1.0]],
		"lone_elite": [["ambush", 2.0], ["scavenge", 1.0]],
		"lone": [["scavenge", 1.0]],
	},
	"order": {   # Templars: a tight line, every party, never a flanking sweep
		"elite_led": [["hold_post", 3.0], ["patrol_line", 3.0]],
		"fodder_pack": [["patrol_line", 2.0]],
		"lone_elite": [["hold_post", 1.0]],
		"lone": [["patrol_line", 1.0]],
	},
	"mamluks": {   # light men who strike and fall back, heavy men to break a line
		"elite_led": [["range_harry", 3.0], ["hold_post", 1.0]],
		"fodder_pack": [["range_harry", 1.0]],
		"lone_elite": [["range_harry", 1.0]],
		"lone": [["range_harry", 1.0]],
	},
}

## In a harrying party, the men heavy enough to break a line.
const HEAVY := ["marauder", "halberdier", "knight"]
## Past this many in a fight the rest wait their turn (all but a rush).
const MOST_IN_A_FIGHT := 4


static func composition(units: Array) -> String:
	var elites := 0
	for u in units:
		if FactionDb.is_elite(u):
			elites += 1
	if elites > 0:
		return "lone_elite" if units.size() == 1 else "elite_led"
	return "lone" if units.size() == 1 else "fodder_pack"


static func options_for(faction: String, units: Array) -> Array:
	return BOOK.get(faction, {}).get(composition(units), [["patrol_line", 1.0]])


static func choose(faction: String, units: Array, dice: Dice) -> String:
	var opts := options_for(faction, units)
	var ids := opts.map(func(o: Array) -> String: return o[0])
	var weights := opts.map(func(o: Array) -> float: return o[1])
	return str(dice.pick_weighted(ids, weights))


static func objective_of(strategy: String) -> String:
	return STRATEGIES[strategy].objective


static func tactic_of(strategy: String) -> String:
	return STRATEGIES[strategy].tactic


## One role per member (dead members get ""). Elites take the front. captain: the index of a
## leader who stays behind his line (a boss or lieutenant), or -1.
static func roles_for(tactic: String, units: Array, alive: Array, captain := -1) -> Array[String]:
	var order := []
	for i in units.size():
		if alive[i]:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return FactionDb.is_elite(units[a]) and not FactionDb.is_elite(units[b]))
	return roles_in_order(tactic, units, order, captain)


## The roles dealt out down a line of members (indices into units), the first the one best placed
## to take the front: as the browser version did each second, so that when the man in front falls,
## tires or is beaten back, the parts move up.
static func roles_in_order(tactic: String, units: Array, order: Array, captain := -1, most := MOST_IN_A_FIGHT) -> Array[String]:
	var roles: Array[String] = []
	roles.resize(units.size())
	roles.fill("")
	var n := 0
	for i: int in order:
		if i == captain:
			roles[i] = CombatRole.CAPTAIN   # whatever the tactic, the leader lets his men go first
			continue
		var own_role := str(FactionDb.trait_of(units[i], "role", ""))
		if own_role != "":
			roles[i] = own_role   # a halberdier or lieutenant strikes over his men; a royal mamluk waits his moment
			continue
		if FactionDb.trait_of(units[i], "centre", false):
			roles[i] = CombatRole.LINE if tactic == LINE else CombatRole.PRESS   # a knight or a boss fights in the middle of his men
			n += 1
			continue
		match tactic:
			RUSH, MOB, CLOSE:
				roles[i] = CombatRole.PRESS
			STALK:
				roles[i] = CombatRole.STALK
			LINE:
				roles[i] = CombatRole.LINE
			FLANK:
				roles[i] = CombatRole.PRESS if n == 0 else (CombatRole.FLANK if n <= 2 else CombatRole.HOLD)
			SKIRMISH:
				roles[i] = CombatRole.HOLD if n == 0 else CombatRole.FLANK
			HARRY:
				roles[i] = CombatRole.BREAK if units[i] in HEAVY else (CombatRole.FLANK if n % 3 == 2 else CombatRole.HARRY)
			_:
				roles[i] = CombatRole.PRESS if n == 0 else CombatRole.HOLD
		if n >= most and not tactic in [RUSH, MOB]:
			roles[i] = CombatRole.WAIT   # more than four (four a player, in co-op): the rest wait their turn
		n += 1
	return roles


## What the log says a party does when it commits to this tactic ("they ...").
static func says(tactic: String) -> String:
	return str(TACTICS.get(tactic, {}).get("says", "come on"))


## How many of a party may swing at you at once.
static func attackers(tactic: String, aggression: int) -> int:
	return int(TACTICS[tactic].attackers) + (1 if aggression >= Aggression.SAVAGE else 0)


## How near you may come, once a party has seen you, before it sets on you: a bold or savage party
## at once, a wary one only if you crowd it, a timid one never (it gives ground instead).
static func engage_range(tactic: String, aggression: int) -> float:
	match aggression:
		Aggression.TIMID:
			return 0.0
		Aggression.WARY:
			return float(TACTICS[tactic].crowd)
	return INF
