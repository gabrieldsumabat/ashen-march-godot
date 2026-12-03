class_name RaiderRoster
extends RefCounted
## The enemy as data: each kind of man (TYPES), the weapons that take both hands, and the sets of
## moves made from scratch (MoveBook) that each way of holding a weapon fights with.

## The roster. Roles follow Vermintide's: fodder that swarms and dies to anything, tougher
## fodder, an armoured elite, a heavily armoured elite. Names and looks are Ashen March's own.
##   pace: how fast he moves; arc: cos of the half-angle the blow covers (sweeps go wide);
##   pool: whose turn to swing. How well he fights (his heavies, parries, feints, how soon he reads
##   you, his breath) is his CombatRank's.
##   His blows (how hard, how far, how quick) are the weapon he carries (WeaponStats), as yours are.
const TYPES := {
	"levy": {"name": "Levy", "weight": 0.9, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "arc": 0.5, "pool": "fodder"},
	"marauder": {"name": "Marauder", "weight": 1.0, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.5, "pace": 1.08, "arc": 0.45, "pool": "fodder"},
	"halberdier": {"name": "Halberdier", "weight": 1.4, "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "arc": 0.3, "pool": "elite"},
	"knight": {"name": "Knight", "weight": 1.7, "weapon": "greatsword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.82, "arc": 0.3, "pool": "elite", "scale": 1.12},
	# the original duellists, kept for --duel
	"raider": {"name": "Raider", "weight": 1.0, "weapon": "sword", "armor": "none", "helmed": false,
		"poise": 0.8, "pace": 1.0, "arc": 0.45, "pool": "elite"},
	"thrall": {"name": "Thrall", "weight": 1.1, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.3, "pace": 1.12, "arc": 0.45, "pool": "fodder"},
	# the bandits' own men: a thrall goes light for speed, a lieutenant fights with a polearm from
	# behind his men, a boss in mail with a kite shield
	"bandit_levy": {"name": "Levy", "weight": 0.9, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "arc": 0.5, "pool": "fodder"},
	"bandit_thrall": {"name": "Thrall", "weight": 1.0, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.2, "pace": 1.2, "arc": 0.45, "pool": "fodder"},
	"bandit_marauder": {"name": "Marauder", "weight": 1.05, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.4, "pace": 1.08, "arc": 0.45, "pool": "fodder"},
	"bandit_raider": {"name": "Raider", "weight": 1.1, "weapon": "sword", "armor": "none", "helmed": false,
		"poise": 0.8, "pace": 1.0, "arc": 0.45, "pool": "elite"},
	"bandit_lieutenant": {"name": "Lieutenant", "weight": 1.3, "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.97, "arc": 0.3, "pool": "elite"},
	"bandit_boss": {"name": "Boss", "weight": 1.4, "weapon": "sword", "armor": "armored", "helmed": true,
		"poise": 1.4, "pace": 0.95, "arc": 0.45, "pool": "elite", "scale": 1.08},
	# the Duke's Host's own (2026-12-03): its levies and footmen like the bandits', its men-at-arms and
	# knights like the Order's
	"host_levy": {"name": "Levy", "weight": 0.9, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "arc": 0.5, "pool": "fodder"},
	"host_footman": {"name": "Footman", "weight": 1.05, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.4, "pace": 1.08, "arc": 0.45, "pool": "fodder"},
	"host_sergeant": {"name": "Sergeant", "weight": 1.2, "weapon": "sword", "armor": "armored", "helmed": true,
		"poise": 0.8, "pace": 1.0, "arc": 0.45, "pool": "elite"},
	"host_man_at_arms": {"name": "Man-at-Arms", "weight": 1.3, "weapon": "sword", "armor": "armored", "helmed": true,
		"poise": 0.9, "pace": 0.98, "arc": 0.45, "pool": "elite"},
	"host_halberdier": {"name": "Halberdier", "weight": 1.35, "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "arc": 0.3, "pool": "elite"},
	"host_captain": {"name": "Captain", "weight": 1.4, "weapon": "sword", "armor": "armored", "helmed": true,
		"poise": 1.4, "pace": 0.95, "arc": 0.45, "pool": "elite", "scale": 1.08},
	"host_knight": {"name": "Knight", "weight": 1.7, "weapon": "greatsword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.85, "arc": 0.4, "pool": "elite", "scale": 1.1},
	# the Order's: a knight with a greatsword, or a war hammer and a shield (his weapon says which
	# moves); the Sultan's: light halqa, and a royal mamluk in lamellar
	"order_man_at_arms": {"name": "Man-at-Arms", "weight": 1.3, "weapon": "sword", "armor": "armored", "helmed": true,
		"poise": 0.9, "pace": 0.98, "arc": 0.45, "pool": "elite"},
	"order_halberdier": {"name": "Halberdier", "weight": 1.35, "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "arc": 0.3, "pool": "elite"},
	"order_knight": {"name": "Knight", "weight": 1.7, "weapon": "sword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.85, "arc": 0.4, "pool": "elite", "scale": 1.1},
	"halqa": {"name": "Halqa", "weight": 1.0, "weapon": "sword", "armor": "none", "helmed": true,
		"poise": 0.5, "pace": 1.12, "arc": 0.45, "pool": "fodder"},
	"royal_mamluk": {"name": "Royal Mamluk", "weight": 1.3, "weapon": "mace", "armor": "armored", "helmed": true,
		"poise": 1.3, "pace": 1.0, "arc": 0.45, "pool": "elite", "scale": 1.05},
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
