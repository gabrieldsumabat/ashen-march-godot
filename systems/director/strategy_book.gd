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
##   beasts       animals
##
## Tactics give every member a combat role for the 3D fighters (Raider.role):
##   press  closes in and attacks     flank  works round your side     hold  waits for an opening

const STRATEGIES := {
	"patrol_line": {"objective": "patrol", "tactic": "line", "label": "on patrol"},
	"patrol_rush": {"objective": "patrol", "tactic": "rush", "label": "on patrol"},
	"sweep_flank": {"objective": "patrol", "tactic": "flank", "label": "sweeping the ground"},
	"hold_post": {"objective": "guard", "tactic": "line", "label": "holding a post"},
	"ambush": {"objective": "guard", "tactic": "flank", "label": "lying in wait"},
	"scavenge": {"objective": "loot", "tactic": "skirmish", "label": "scavenging"},
	"pillage": {"objective": "loot", "tactic": "rush", "label": "pillaging"},
	"manhunt": {"objective": "hunt", "tactic": "flank", "label": "hunting"},
	"prowl": {"objective": "prowl", "tactic": "rush", "label": "prowling"},
}

## attackers: how many may swing at once. engage: metres at which a bold party commits.
## break_chance: the odds fodder run when their elite falls.
const TACTICS := {
	"line": {"label": "holds a line", "attackers": 1, "engage": 14.0, "break_chance": 0.6},
	"rush": {"label": "rushes", "attackers": 2, "engage": 18.0, "break_chance": 0.25},
	"flank": {"label": "flanks", "attackers": 1, "engage": 16.0, "break_chance": 0.5},
	"skirmish": {"label": "skirmishes", "attackers": 1, "engage": 10.0, "break_chance": 0.8},
}

const BOOK := {
	"host": {
		"elite_led": [["patrol_line", 3.0], ["hold_post", 2.0], ["sweep_flank", 2.0]],
		"fodder_pack": [["patrol_rush", 3.0], ["pillage", 1.0]],
		"lone_elite": [["hold_post", 3.0], ["patrol_line", 1.0]],
		"lone": [["patrol_line", 1.0]],
	},
	"bandits": {
		"elite_led": [["scavenge", 3.0], ["ambush", 2.0], ["pillage", 1.0]],
		"fodder_pack": [["scavenge", 4.0], ["ambush", 1.0], ["pillage", 1.0]],
		"lone_elite": [["ambush", 2.0], ["scavenge", 1.0]],
		"lone": [["scavenge", 1.0]],
	},
	"order": {
		"elite_led": [["hold_post", 3.0], ["patrol_line", 3.0], ["sweep_flank", 1.0]],
		"fodder_pack": [["patrol_line", 2.0], ["sweep_flank", 2.0]],
		"lone_elite": [["hold_post", 1.0]],
		"lone": [["patrol_line", 1.0]],
	},
	"beasts": {
		"beasts": [["prowl", 1.0]],
	},
}


static func composition(units: Array) -> String:
	var elites := 0
	for u in units:
		if u == "wolf":
			return "beasts"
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


## One role per member (dead members get ""). Elites take the front.
static func roles_for(tactic: String, units: Array, alive: Array) -> Array[String]:
	var roles: Array[String] = []
	roles.resize(units.size())
	roles.fill("")
	var order := []
	for i in units.size():
		if alive[i]:
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return FactionDb.is_elite(units[a]) and not FactionDb.is_elite(units[b]))
	for n in order.size():
		var i: int = order[n]
		match tactic:
			"rush":
				roles[i] = "press"
			"line":
				roles[i] = "press" if n == 0 or FactionDb.is_elite(units[i]) else "hold"
			"flank":
				roles[i] = "press" if n == 0 else ("flank" if n <= 2 else "hold")
			"skirmish":
				roles[i] = "hold" if n == 0 else "flank"
			_:
				roles[i] = "press" if n == 0 else "hold"
	return roles


## How close you can come before a party commits to the fight, by its mood.
static func engage_range(tactic: String, aggression: int) -> float:
	var base: float = TACTICS[tactic].engage
	match aggression:
		0:
			return 0.0          # timid: never starts it
		1:
			return base * 0.45  # wary: only if you crowd them
		3:
			return base * 1.3
	return base
