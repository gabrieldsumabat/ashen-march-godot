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
##   press  closes in and attacks     flank  works round your side     hold  stands off, closing
##   wait   hangs back until a part falls to it (past four men, but for a rush)
##   line   stands shoulder to shoulder with the others, walking in together (a line's men)
##   captain  a line's leader: stays behind it, and comes in when you are near, busy, or it falls
##   harry  dart in, strike once, fall back out of reach and round to the other side, come again
##   break  a heavy man who drives straight in to break a line, and does not back off

const STRATEGIES := {
	"patrol_line": {"objective": "patrol", "tactic": "line", "label": "on patrol"},
	"patrol_rush": {"objective": "patrol", "tactic": "rush", "label": "on patrol"},
	"sweep_flank": {"objective": "patrol", "tactic": "flank", "label": "sweeping the ground"},
	"hold_post": {"objective": "guard", "tactic": "line", "label": "holding a post"},
	"ambush": {"objective": "guard", "tactic": "flank", "label": "lying in wait"},
	"scavenge": {"objective": "loot", "tactic": "skirmish", "label": "scavenging"},
	"pillage": {"objective": "loot", "tactic": "rush", "label": "pillaging"},
	"manhunt": {"objective": "hunt", "tactic": "flank", "label": "hunting"},
	"prowl": {"objective": "prowl", "tactic": "flank", "label": "prowling"},
	"hold_gate": {"objective": "gate", "tactic": "line", "label": "holding a gate"},
	"range_harry": {"objective": "patrol", "tactic": "harry", "label": "ranging the roads"},
	"assault": {"objective": "assault", "tactic": "harry", "label": "coming against the church"},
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
}

const BOOK := {
	"host": {
		"elite_led": [["hold_post", 3.0], ["hold_gate", 2.0], ["patrol_line", 3.0]],
		"fodder_pack": [["patrol_line", 1.0]],   # its levies roam
		"lone_elite": [["hold_post", 2.0], ["hold_gate", 1.0]],
		"lone": [["patrol_line", 1.0]],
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
			roles[i] = "captain"   # whatever the tactic, the leader lets his men go first
			continue
		match tactic:
			"rush":
				roles[i] = "press"
			"line":
				roles[i] = "line"
			"flank":
				roles[i] = "press" if n == 0 else ("flank" if n <= 2 else "hold")
			"skirmish":
				roles[i] = "hold" if n == 0 else "flank"
			"harry":
				roles[i] = "break" if units[i] in HEAVY else ("flank" if n % 3 == 2 else "harry")
			_:
				roles[i] = "press" if n == 0 else "hold"
		if n >= most and tactic != "rush":
			roles[i] = "wait"   # more than four (four a player, in co-op): the rest wait their turn
		n += 1
	return roles


## In a harrying party, the men heavy enough to break a line.
const HEAVY := ["marauder", "halberdier", "knight"]

## Past this many in a fight the rest wait their turn (all but a rush).
const MOST_IN_A_FIGHT := 4


## What the log says a party does when it commits to this tactic ("they ...").
static func says(tactic: String) -> String:
	return str(TACTICS.get(tactic, {}).get("says", "come on"))


## How many of a party may swing at you at once.
static func attackers(tactic: String, aggression: int) -> int:
	return int(TACTICS[tactic].attackers) + (1 if aggression >= 3 else 0)


## How near you may come, once a party has seen you, before it sets on you: a bold or savage party
## at once, a wary one only if you crowd it, a timid one never (it gives ground instead).
static func engage_range(tactic: String, aggression: int) -> float:
	match aggression:
		0:
			return 0.0
		1:
			return float(TACTICS[tactic].crowd)
	return INF
