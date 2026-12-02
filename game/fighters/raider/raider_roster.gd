class_name RaiderRoster
extends RefCounted
## The enemy as data: each kind of man (TYPES), the weapons that take both hands, and the sets of
## moves made from scratch (MoveBook) that each way of holding a weapon fights with.

## The roster. Roles follow Vermintide's: fodder that swarms and dies to anything, tougher
## fodder, an armoured elite, a heavily armoured elite. Names and looks are Ashen March's own.
##   pace: how fast he moves; atk_pace: how fast his blows play; dmg: [light, heavy];
##   reach: centre-to-centre metres; arc: cos of the half-angle the blow covers (sweeps go wide);
##   pool: whose turn to swing; breath: his guard's (it breaks when it runs out). How well he
##   fights (his heavies, parries, feints, how soon he reads you) is his CombatRank's.
const TYPES := {
	"levy": {"name": "Levy", "weight": 0.9, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "atk_pace": 1.35, "dmg": [9.0, 18.0],
		"reach": 1.65, "arc": 0.5, "pool": "fodder",
		"breath": 12.5},
	"marauder": {"name": "Marauder", "weight": 1.0, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.5, "pace": 1.08, "atk_pace": 1.1, "dmg": [16.0, 30.0],
		"reach": 1.75, "arc": 0.45, "pool": "fodder",
		"breath": 25.0},
	"halberdier": {"name": "Halberdier", "weight": 1.4, "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "atk_pace": 1.0, "dmg": [24.0, 45.0],
		"reach": 2.5, "arc": 0.3, "pool": "elite",
		"breath": 37.5},
	"knight": {"name": "Knight", "weight": 1.7, "weapon": "greatsword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.82, "atk_pace": 0.9, "dmg": [32.0, 62.0],
		"reach": 2.5, "arc": 0.3, "pool": "elite",
		"breath": 60.0, "scale": 1.12},
	# the original duellists, kept for --duel
	"raider": {"name": "Raider", "weight": 1.0, "weapon": "sword", "armor": "none", "helmed": false,
		"poise": 0.8, "pace": 1.0, "atk_pace": 1.0, "dmg": [30.0, 48.0],
		"reach": 1.75, "arc": 0.45, "pool": "elite",
		"breath": 37.5},
	"thrall": {"name": "Thrall", "weight": 1.1, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.3, "pace": 1.12, "atk_pace": 1.0, "dmg": [18.0, 30.0],
		"reach": 1.75, "arc": 0.45, "pool": "fodder",
		"breath": 20.0},
}
const TWO_HANDED := ["halberd", "greatsword"]   # his kind's weapon takes both hands: no shield
## The moves made from scratch (MoveBook), a set for each way of holding a weapon: the stance, the
## guard with a shield and without, the light blows and the heavy one, and how a blow is taken.
const FORGED := {
	"sword": {"idle": "fm/sword_guard", "guard": "fm/sword_parry", "shield_guard": "fm/shield_up",
		"light": ["fm/sword_cut_side", "fm/sword_cut_back", "fm/sword_thrust"], "heavy": ["fm/sword_cut_high"],
		"hit": "fm/hit_body", "hit_head": "fm/hit_head"},
	"long": {"idle": "fm/long_guard", "guard": "fm/long_parry", "shield_guard": "fm/long_parry",
		"light": ["fm/long_cut_side", "fm/long_cut_back", "fm/long_thrust"], "heavy": ["fm/long_cut_high"],
		"hit": "fm/long_hit_body", "hit_head": "fm/long_hit_head"},
	"pole": {"idle": "fm/pole_guard", "guard": "fm/pole_parry", "shield_guard": "fm/pole_parry",
		"light": ["fm/pole_cut_side", "fm/pole_thrust"], "heavy": ["fm/pole_cut_high"],
		"hit": "fm/pole_hit_body", "hit_head": "fm/pole_hit_head"},
	"spear": {"idle": "fm/spear_guard", "guard": "fm/spear_parry", "shield_guard": "fm/spear_parry",
		"light": ["fm/spear_thrust_high", "fm/spear_thrust_low"], "heavy": ["fm/spear_thrust_heavy"],
		"hit": "fm/spear_hit_body", "hit_head": "fm/spear_hit_head"},
	# a spear in one hand beside a shield: the one-handed stance and gaits ("gait"), and it only thrusts
	"spear_shield": {"gait": "sword", "idle": "fm/sword_guard", "guard": "fm/sword_parry", "shield_guard": "fm/shield_up",
		"light": ["fm/sword_thrust"], "heavy": ["fm/sword_lunge"],
		"hit": "fm/hit_body", "hit_head": "fm/hit_head"},
}
## Which set a weapon's model fights with, where it is not "sword"; and those that only thrust.
const FORGED_SET := {"greatsword": "long", "longsword": "long", "estoc": "long", "halberd": "pole", "bill": "pole", "poleaxe": "pole", "staff": "pole", "fork": "pole", "spear": "spear"}
const THRUSTS_ONLY := {"estoc": "fm/long_thrust", "fork": "fm/pole_thrust"}


## The set of moves (FORGED) a weapon's model is fought with. A spear takes both hands unless a
## shield is on the other arm.
static func forged_set(weapon: String, shielded: bool) -> String:
	var set_name := str(FORGED_SET.get(weapon, "sword"))
	return "spear_shield" if set_name == "spear" and shielded else set_name
