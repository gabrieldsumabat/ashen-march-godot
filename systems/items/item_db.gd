class_name ItemDb
extends RefCounted
## Every item the game knows. Sizes are grid cells (w × h), weight is kg, value is silver.
## Optional keys:
##   stack     how many share one cell          cond      wears (condition 0..1)
##   pool      uses in one item (pots, skins)   box       [w, h]: it holds a grid of its own
##   only      the one category a box accepts   rig       first-person weapon (Weapons.ALL)
##   armor     body armour class for Fighter.armor ("none", "armored", "super")
##   mix       a weapon's blows: shares of "cut", "pierce", "blunt" (BlowRules: cuts harm most and
##             armour soon stops them; points go through cloth; clubs through all but plate)
##   stuff     what armour is made of: "cloth", "mail" or "plate" (BlowRules.stops_worn)
##   crush     a mace: crushes through a guard held without a shield, and a hit knocks breath out
##             of a man without one (ShieldRules.CRUSH_DRAIN times its swing's)
##   shield_wear  times the wear a shield takes stopping its blows (an axe: 2)
##   parry_free   a sword: parrying with it costs no breath ("guard" 0.7: blocks 30% cheaper)
##   windup    times as long to draw back (a halberd; its "guard" 2.0: clumsy to block with)
##   heavy     too heavy for the cliff path     portions  larder portions when stored at camp
##   fx        what a medicine does to the body (Body.treat): bleed, heavy, heal (from its pool),
##             frac, surgery, pain (seconds)
##   use       seconds it takes to use in a raid    key   its quick-use number (1-9)
##   energy / water  restored when eaten or drunk
##   quest     cannot be sold                   raw       cannot be eaten (only stored)
##   no_sale   no trader buys it (the cellar's old hatchet, given to whoever goes up unarmed)
##   relic     a holy thing (its worth as one; nothing is done with it since the holy war was rebuilt, 2026-12-08)
## Player ranged weapons are not in the game (decided 2026-11-26).

const CATEGORIES := ["weapon", "shield", "head", "body", "legs", "pack", "belt", "case", "med", "food", "mat", "tool", "valuable", "key", "quest"]

const ITEMS := {
	# ---------------------------------------------------------------- weapons
	"hatchet": {"name": "Hatchet", "cat": "weapon", "dmg": 24, "mix": {"cut": 0.7, "blunt": 0.3}, "reach": 1.4, "blow": 0.78, "stam": 12, "guard": 1.2, "w": 1, "h": 2, "value": 28, "weight": 1.1, "cond": true, "rig": "axe", "shield_wear": 2.0,
		"desc": "Meant for kindling."},
	"rough_hatchet": {"name": "Rough Hatchet", "cat": "weapon", "dmg": 22, "mix": {"cut": 0.7, "blunt": 0.3}, "reach": 1.4, "blow": 0.78, "stam": 12, "guard": 1.2, "w": 1, "h": 2, "value": 0, "weight": 1.1, "cond": true, "rig": "axe", "shield_wear": 2.0, "no_sale": true,
		"desc": "The cellar's old wood-axe, notched, its head loose on the haft. Whoever goes up with nothing takes it. No trader will give a coin for it."},
	"bearded_axe": {"name": "Bearded Axe", "cat": "weapon", "dmg": 36, "mix": {"cut": 0.7, "blunt": 0.3}, "reach": 1.7, "blow": 0.92, "stam": 15, "guard": 1.1, "w": 1, "h": 3, "value": 110, "weight": 1.8, "cond": true, "rig": "axe", "shield_wear": 2.0,
		"desc": "The beard hooks a shield rim or a man's neck."},
	"falchion": {"name": "Falchion", "cat": "weapon", "dmg": 32, "mix": {"cut": 0.85, "blunt": 0.15}, "reach": 1.75, "blow": 0.74, "stam": 12, "guard": 0.7, "w": 1, "h": 3, "value": 90, "weight": 1.3, "cond": true, "rig": "sword", "parry_free": true,
		"desc": "A butcher's cleaver that went to war."},
	"arming_sword": {"name": "Arming Sword", "cat": "weapon", "dmg": 31, "mix": {"cut": 0.75, "pierce": 0.25}, "reach": 1.9, "blow": 0.67, "stam": 11, "guard": 0.7, "w": 1, "h": 3, "value": 140, "weight": 1.2, "cond": true, "rig": "sword", "parry_free": true,
		"desc": "Quick, balanced, honest steel. Your company's issue."},
	"spear": {"name": "Short Spear", "cat": "weapon", "dmg": 26, "mix": {"pierce": 1.0}, "reach": 2.65, "blow": 0.88, "stam": 13, "guard": 1.0, "pen": 0.2, "w": 1, "h": 4, "value": 62, "weight": 1.6, "cond": true, "rig": "spear",
		"desc": "Reach wins fights."},
	"boar_spear": {"name": "Boar Spear", "cat": "weapon", "dmg": 29, "mix": {"pierce": 0.85, "cut": 0.15}, "reach": 2.7, "blow": 0.92, "stam": 14, "guard": 0.95, "pen": 0.25, "w": 1, "h": 4, "value": 130, "weight": 1.9, "cond": true, "rig": "spear",
		"desc": "Lugs behind the head stop a charging beast, or a man."},
	"longsword": {"name": "Longsword", "cat": "weapon", "dmg": 38, "mix": {"cut": 0.65, "pierce": 0.35}, "reach": 2.25, "blow": 0.8, "stam": 15, "guard": 0.7, "two_hand": true, "w": 1, "h": 4, "value": 260, "weight": 1.6, "cond": true, "rig": "greatsword", "parry_free": true, "model": "longsword",
		"desc": "Two-handed. Guards as well as it cuts."},
	"greatsword": {"name": "Greatsword", "cat": "weapon", "dmg": 44, "mix": {"cut": 0.6, "blunt": 0.4}, "reach": 2.5, "blow": 0.98, "stam": 18, "guard": 0.7, "two_hand": true, "w": 1, "h": 5, "value": 380, "weight": 3.0, "cond": true, "rig": "greatsword", "parry_free": true,
		"desc": "Two-handed. Slow, wide and final."},
	"halberd": {"name": "Halberd", "cat": "weapon", "dmg": 40, "mix": {"pierce": 0.5, "blunt": 0.5}, "reach": 2.8, "blow": 1.06, "stam": 19, "guard": 2.0, "two_hand": true, "pen": 0.25, "w": 1, "h": 5, "value": 170, "weight": 2.6, "cond": true, "rig": "polearm", "windup": 1.35, "model": "halberd",
		"desc": "Axe, spike and hook on a long haft. The Host's sergeants carry them."},
	"rusty_knife": {"name": "Rusty Knife", "cat": "weapon", "dmg": 13, "mix": {"pierce": 1.0}, "reach": 1.05, "blow": 0.5, "stam": 7, "guard": 1.5, "pen": 0.15, "w": 1, "h": 1, "value": 8, "weight": 0.3, "cond": true, "rig": "knife", "model": "knife",
		"desc": "Pitted and bent. It will still open a throat."},
	"seax": {"name": "Seax", "cat": "weapon", "dmg": 17, "mix": {"cut": 1.0}, "reach": 1.2, "blow": 0.55, "stam": 8, "guard": 1.3, "w": 1, "h": 2, "value": 24, "weight": 0.5, "cond": true, "rig": "knife", "model": "seax",
		"desc": "A long single-edged knife. Every farm has one."},
	"rondel_dagger": {"name": "Rondel Dagger", "cat": "weapon", "dmg": 18, "mix": {"pierce": 1.0}, "reach": 1.15, "blow": 0.47, "stam": 7, "guard": 1.4, "pen": 0.4, "w": 1, "h": 2, "value": 38, "weight": 0.5, "cond": true, "rig": "knife", "model": "rondel",
		"desc": "A stiff spike made for the gaps in a harness."},
	"cudgel": {"name": "Cudgel", "cat": "weapon", "dmg": 15, "mix": {"blunt": 1.0}, "reach": 1.45, "blow": 0.77, "stam": 13, "guard": 1.1, "w": 1, "h": 2, "value": 10, "weight": 1.2, "cond": true, "rig": "mace", "crush": true, "model": "cudgel",
		"desc": "A length of ash with the bark still on it."},
	"flanged_mace": {"name": "Flanged Mace", "cat": "weapon", "dmg": 22, "mix": {"blunt": 1.0}, "reach": 1.5, "blow": 0.85, "stam": 17, "guard": 1.0, "pen": 0.25, "w": 1, "h": 2, "value": 120, "weight": 1.7, "cond": true, "rig": "mace", "crush": true, "model": "mace",
		"desc": "Mail does nothing against it. Breaks bones."},
	"war_hammer": {"name": "War Hammer", "cat": "weapon", "dmg": 26, "mix": {"blunt": 0.7, "pierce": 0.3}, "reach": 1.65, "blow": 0.92, "stam": 18, "guard": 1.0, "pen": 0.45, "w": 1, "h": 3, "value": 210, "weight": 1.9, "cond": true, "rig": "mace", "crush": true, "model": "hammer",
		"desc": "A beak on one side, a hammer on the other. Opens plate like an oyster."},
	"quarterstaff": {"name": "Quarterstaff", "cat": "weapon", "dmg": 15, "mix": {"blunt": 1.0}, "reach": 2.4, "blow": 0.72, "stam": 10, "guard": 0.7, "two_hand": true, "w": 1, "h": 4, "value": 14, "weight": 1.4, "cond": true, "rig": "staff", "model": "staff",
		"desc": "Two-handed. Cheap, long, and it guards well."},
	"pitchfork": {"name": "Pitchfork", "cat": "weapon", "dmg": 19, "mix": {"pierce": 1.0}, "reach": 2.5, "blow": 0.96, "stam": 13, "guard": 1.0, "two_hand": true, "w": 1, "h": 4, "value": 15, "weight": 1.8, "cond": true, "rig": "spear", "model": "fork",
		"desc": "Two-handed. Keeps a man at the length of his fear."},
	"billhook": {"name": "Billhook", "cat": "weapon", "dmg": 36, "mix": {"cut": 0.6, "pierce": 0.4}, "reach": 2.7, "blow": 1.06, "stam": 17, "guard": 0.9, "two_hand": true, "w": 1, "h": 5, "value": 95, "weight": 2.6, "cond": true, "rig": "polearm", "model": "bill",
		"desc": "Two-handed. A hedging tool on a long pole."},
	"poleaxe": {"name": "Poleaxe", "cat": "weapon", "dmg": 38, "mix": {"blunt": 0.6, "pierce": 0.4}, "reach": 2.65, "blow": 1.1, "stam": 20, "guard": 0.8, "two_hand": true, "pen": 0.4, "w": 1, "h": 5, "value": 340, "weight": 3.0, "cond": true, "rig": "polearm", "model": "poleaxe",
		"desc": "Two-handed. Made to kill men in plate."},
	"estoc": {"name": "Estoc", "cat": "weapon", "dmg": 32, "mix": {"pierce": 0.7, "cut": 0.3}, "reach": 2.4, "blow": 0.8, "stam": 13, "guard": 0.7, "two_hand": true, "pen": 0.5, "w": 1, "h": 4, "value": 300, "weight": 1.5, "cond": true, "rig": "estoc", "parry_free": true, "model": "estoc",
		"desc": "Two-handed. An edgeless steel needle for killing men in plate."},
	"sabre": {"name": "Sabre", "cat": "weapon", "dmg": 30, "mix": {"cut": 0.9, "pierce": 0.1}, "reach": 1.85, "blow": 0.62, "stam": 10, "guard": 0.7, "w": 1, "h": 3, "value": 160, "weight": 1.1, "cond": true, "rig": "sword", "parry_free": true, "model": "sabre",
		"desc": "A curved blade from the East. Quick, and it draws as it cuts."},
	# ---------------------------------------------------------------- shields (ShieldRules: block = what a
	# blocked blow costs, parry = seconds added to the parry window, flank = covers the left side too)
	"buckler": {"name": "Buckler", "cat": "shield", "block": 0.6, "parry": 0.15, "shape": "buckler", "col": "70757a", "w": 2, "h": 2, "value": 45, "weight": 1.2, "cond": true,
		"desc": "A fist-sized steel shield. Meet a blow with it in time and it turns."},
	"round_shield": {"name": "Round Shield", "cat": "shield", "block": 0.45, "parry": 0.08, "holds": true, "shape": "round", "col": "6b4a2b", "w": 2, "h": 2, "value": 70, "weight": 3.0, "cond": true,
		"desc": "Limewood planks and a steel boss."},
	"kite_shield": {"name": "Kite Shield", "cat": "shield", "block": 0.38, "parry": 0.04, "holds": true, "flank": true, "shape": "kite", "col": "3d4a5a", "w": 2, "h": 3, "value": 120, "weight": 3.8, "cond": true,
		"desc": "Covers a man from shoulder to shin, and his left side with it."},
	"heater_shield": {"name": "Heater Shield", "cat": "shield", "block": 0.35, "parry": 0.05, "holds": true, "shape": "heater", "col": "5a2420", "w": 2, "h": 3, "value": 150, "weight": 3.5, "cond": true,
		"desc": "Some dead knight's arms, scraped off."},
	# ---------------------------------------------------------------- armour
	"straw_hat": {"name": "Straw Hat", "cat": "head", "cls": 0, "prot": {"cut": 0.12, "pierce": 0.05, "blunt": 0.1}, "stuff": "cloth", "w": 2, "h": 2, "value": 6, "weight": 0.3, "cond": true, "desc": "Plaited straw over a linen coif. Keeps the sun off, and little else."},
	"wool_hood": {"name": "Woollen Hood", "cat": "head", "cls": 0, "prot": {"cut": 0.2, "pierce": 0.08, "blunt": 0.15}, "stuff": "cloth", "w": 2, "h": 2, "value": 12, "weight": 0.4, "cond": true, "desc": "Brown wool to the shoulders. A countryman's, and warm."},
	"coif": {"name": "Padded Coif", "cat": "head", "cls": 1, "prot": {"cut": 0.35, "pierce": 0.2, "blunt": 0.25}, "stuff": "cloth", "w": 2, "h": 2, "value": 22, "weight": 0.5, "cond": true, "desc": "Quilted linen. Better than hair."},
	"skull_cap": {"name": "Iron Skullcap", "cat": "head", "cls": 2, "prot": {"cut": 0.6, "pierce": 0.45, "blunt": 0.36}, "stuff": "plate", "w": 2, "h": 2, "value": 50, "weight": 1.0, "cond": true, "desc": "A bowl of iron beaten to the head, on a padded coif."},
	"mail_coif": {"name": "Mail Coif", "cat": "head", "cls": 2, "prot": {"cut": 0.7, "pierce": 0.42, "blunt": 0.2}, "stuff": "mail", "w": 2, "h": 2, "value": 85, "weight": 1.5, "cond": true, "desc": "A hood of rings to the shoulders. Stops an edge and not the blow behind it."},
	"nasal_helm": {"name": "Nasal Helm", "cat": "head", "cls": 2, "prot": {"cut": 0.65, "pierce": 0.5, "blunt": 0.4}, "stuff": "plate", "w": 2, "h": 2, "value": 70, "weight": 1.3, "cond": true, "desc": "An old iron cap with a bar for the nose."},
	"kettle_helm": {"name": "Kettle Helm", "cat": "head", "cls": 3, "prot": {"cut": 0.75, "pierce": 0.6, "blunt": 0.45}, "stuff": "plate", "w": 2, "h": 2, "value": 110, "weight": 1.6, "cond": true, "desc": "A broad-brimmed iron hat."},
	"barbute": {"name": "Barbute", "cat": "head", "cls": 4, "prot": {"cut": 0.87, "pierce": 0.74, "blunt": 0.52}, "stuff": "plate", "w": 2, "h": 2, "value": 240, "weight": 2.2, "cond": true, "desc": "One deep shell of steel, open in a T. You can see, and breathe."},
	"bascinet": {"name": "Bascinet", "cat": "head", "cls": 4, "prot": {"cut": 0.9, "pierce": 0.8, "blunt": 0.55}, "stuff": "plate", "closed": true, "w": 2, "h": 2, "value": 290, "weight": 2.4, "cond": true, "desc": "Close steel. You hear your own breath."},
	"great_helm": {"name": "Great Helm", "cat": "head", "cls": 5, "prot": {"cut": 0.95, "pierce": 0.9, "blunt": 0.62}, "stuff": "plate", "closed": true, "w": 2, "h": 2, "value": 420, "weight": 3.2, "cond": true, "desc": "A steel bucket with a slit."},
	"turban_helm": {"name": "Turban Helm", "cat": "head", "cls": 3, "prot": {"cut": 0.72, "pierce": 0.58, "blunt": 0.45}, "stuff": "plate", "w": 2, "h": 2, "value": 120, "weight": 1.4, "cond": true, "desc": "A spiked iron helm with a cloth wound round it."},
	"leather_jack": {"name": "Leather Jack", "cat": "body", "cls": 1, "prot": {"cut": 0.35, "pierce": 0.25, "blunt": 0.2}, "stuff": "cloth", "w": 2, "h": 2, "value": 30, "weight": 2.0, "cond": true, "armor": "none", "desc": "Boiled hide, cracked at the seams."},
	"padded_jack": {"name": "Padded Jack", "cat": "body", "cls": 1, "prot": {"cut": 0.4, "pierce": 0.27, "blunt": 0.3}, "stuff": "cloth", "w": 2, "h": 2, "value": 48, "weight": 2.4, "cond": true, "armor": "none", "desc": "A short quilted jack, dark with other men's sweat."},
	"gambeson": {"name": "Gambeson", "cat": "body", "cls": 2, "prot": {"cut": 0.45, "pierce": 0.3, "blunt": 0.35}, "stuff": "cloth", "arms": true, "w": 2, "h": 3, "value": 75, "weight": 3.0, "cond": true, "armor": "none", "desc": "Thirty layers of linen. Turns a lazy cut."},
	"kaftan": {"name": "Quilted Kaftan", "cat": "body", "cls": 2, "prot": {"cut": 0.45, "pierce": 0.32, "blunt": 0.35}, "stuff": "cloth", "arms": true, "w": 2, "h": 3, "value": 85, "weight": 3.0, "cond": true, "armor": "none", "desc": "A saffron coat quilted thick, to the knee. The Sultan's men ride in them."},
	"mail_hauberk": {"name": "Mail Hauberk", "cat": "body", "cls": 3, "prot": {"cut": 0.85, "pierce": 0.6, "blunt": 0.25}, "stuff": "mail", "arms": true, "w": 2, "h": 3, "value": 280, "weight": 10.0, "cond": true, "armor": "armored", "heavy": true, "desc": "Riveted rings. Proof against edges."},
	"brigandine": {"name": "Brigandine", "cat": "body", "cls": 4, "prot": {"cut": 0.8, "pierce": 0.72, "blunt": 0.45}, "stuff": "plate", "w": 2, "h": 3, "value": 360, "weight": 8.0, "cond": true, "armor": "armored", "desc": "Steel plates riveted inside canvas."},
	"lamellar_coat": {"name": "Lamellar Coat", "cat": "body", "cls": 3, "prot": {"cut": 0.8, "pierce": 0.6, "blunt": 0.4}, "stuff": "plate", "w": 2, "h": 3, "value": 260, "weight": 7.0, "cond": true, "armor": "armored", "desc": "Hundreds of little iron plates laced together. Light for what it stops."},
	"breastplate": {"name": "Breastplate", "cat": "body", "cls": 5, "prot": {"cut": 0.9, "pierce": 0.8, "blunt": 0.5}, "stuff": "plate", "w": 2, "h": 3, "value": 560, "weight": 9.5, "cond": true, "armor": "armored", "heavy": true, "desc": "A breast and back of steel over an arming coat. The arms are your own affair."},
	"plate_harness": {"name": "Plate Harness", "cat": "body", "cls": 6, "prot": {"cut": 0.95, "pierce": 0.87, "blunt": 0.55}, "stuff": "plate", "arms": true, "w": 2, "h": 3, "value": 900, "weight": 15.0, "cond": true, "armor": "super", "heavy": true, "desc": "White harness. A fortune, and a slow way to walk."},
	"leg_wraps": {"name": "Leg Wraps", "cat": "legs", "cls": 0, "prot": {"cut": 0.18, "pierce": 0.1, "blunt": 0.15}, "stuff": "cloth", "w": 2, "h": 2, "value": 8, "weight": 0.5, "cond": true, "desc": "Strips of wool wound from ankle to knee. Keeps the brambles off."},
	"padded_chausses": {"name": "Padded Chausses", "cat": "legs", "cls": 1, "prot": {"cut": 0.4, "pierce": 0.25, "blunt": 0.3}, "stuff": "cloth", "w": 2, "h": 2, "value": 35, "weight": 1.5, "cond": true, "desc": "Quilted leggings."},
	"leather_greaves": {"name": "Leather Greaves", "cat": "legs", "cls": 2, "prot": {"cut": 0.55, "pierce": 0.4, "blunt": 0.35}, "stuff": "cloth", "w": 2, "h": 2, "value": 75, "weight": 2.0, "cond": true, "desc": "Hide boiled hard and laced round the shins."},
	"mail_chausses": {"name": "Mail Chausses", "cat": "legs", "cls": 3, "prot": {"cut": 0.8, "pierce": 0.55, "blunt": 0.25}, "stuff": "mail", "w": 2, "h": 2, "value": 160, "weight": 5.0, "cond": true, "desc": "Ring-mail leggings."},
	"plate_greaves": {"name": "Plate Greaves", "cat": "legs", "cls": 5, "prot": {"cut": 0.92, "pierce": 0.8, "blunt": 0.5}, "stuff": "plate", "w": 2, "h": 2, "value": 320, "weight": 6.0, "cond": true, "heavy": true, "desc": "Steel for the shins and knees."},
	# ---------------------------------------------------------------- carrying
	"sack": {"name": "Grain Sack", "cat": "pack", "w": 2, "h": 2, "value": 12, "weight": 0.4, "box": [4, 4], "desc": "Holds 4×4."},
	"satchel": {"name": "Satchel", "cat": "pack", "w": 2, "h": 2, "value": 55, "weight": 0.8, "box": [5, 6], "desc": "Holds 5×6."},
	"rucksack": {"name": "Rucksack", "cat": "pack", "w": 3, "h": 3, "value": 150, "weight": 1.4, "box": [7, 7], "desc": "Holds 7×7."},
	"pack_frame": {"name": "Pack Frame", "cat": "pack", "w": 3, "h": 3, "value": 320, "weight": 2.5, "box": [8, 9], "desc": "Holds 8×9."},
	"rope_belt": {"name": "Rope Belt", "cat": "belt", "w": 2, "h": 1, "value": 6, "weight": 0.2, "box": [3, 2], "desc": "Three things can hang from it, and three more behind."},
	"leather_belt": {"name": "Leather Belt", "cat": "belt", "w": 2, "h": 1, "value": 30, "weight": 0.4, "box": [4, 2], "desc": "Four loops, front and back."},
	"pouch_belt": {"name": "Soldier's Belt", "cat": "belt", "w": 2, "h": 1, "value": 110, "weight": 0.8, "box": [4, 3], "desc": "Pouches front, back and at the hip."},
	"baldric": {"name": "Quartermaster's Harness", "cat": "belt", "w": 2, "h": 2, "value": 260, "weight": 1.2, "box": [5, 3], "desc": "Belt, baldric and pouches three deep."},
	"keyring": {"name": "Key Ring", "cat": "case", "w": 1, "h": 1, "value": 120, "weight": 0.1, "box": [3, 2], "only": "key", "desc": "Six keys in the space of one."},
	# ---------------------------------------------------------------- medicine
	"bandage": {"name": "Linen Bandage", "cat": "med", "w": 1, "h": 1, "value": 14, "weight": 0.1, "stack": 3, "fx": {"bleed": 1}, "use": 2.5, "key": 1, "desc": "Stops a light bleed. Takes a few breaths to tie."},
	"ligature": {"name": "Leather Ligature", "cat": "med", "w": 1, "h": 1, "value": 22, "weight": 0.1, "stack": 2, "fx": {"heavy": 1}, "use": 3.5, "key": 2, "desc": "A strap and a stick to twist it. Stops a heavy bleed."},
	"salve": {"name": "Goose-grease Salve", "cat": "med", "w": 1, "h": 1, "value": 18, "weight": 0.2, "pool": 30, "fx": {"heal": 30}, "use": 2.5, "key": 3, "desc": "Mends 30 health in all before the pot is empty."},
	"poultice": {"name": "Yarrow Poultice", "cat": "med", "w": 1, "h": 1, "value": 45, "weight": 0.3, "pool": 70, "fx": {"heal": 70}, "use": 3.0, "key": 3, "desc": "Mends 70 health in all before the pot is empty."},
	"splint": {"name": "Splint", "cat": "med", "w": 1, "h": 1, "value": 30, "weight": 0.4, "fx": {"frac": 1}, "use": 5.0, "key": 4, "desc": "Sets a broken arm or leg."},
	"surgeon_roll": {"name": "Surgeon's Roll", "cat": "med", "w": 1, "h": 1, "value": 160, "weight": 0.4, "pool": 3, "fx": {"surgery": 1}, "use": 9.0, "key": 5, "desc": "Needle, gut and lancet. Brings a ruined limb back to use, three times."},
	"willow": {"name": "Willow Bark", "cat": "med", "w": 1, "h": 1, "value": 6, "weight": 0.05, "stack": 4, "fx": {"pain": 45}, "use": 1.5, "key": 6, "desc": "Chewed, it dulls pain for a short while."},
	"tincture": {"name": "Poppy Tincture", "cat": "med", "w": 1, "h": 1, "value": 70, "weight": 0.1, "pool": 2, "fx": {"pain": 150}, "use": 2.0, "key": 6, "desc": "Two swallows. For a time you ignore ruined limbs."},
	# ---------------------------------------------------------------- food and drink
	"bread": {"name": "Black Bread", "cat": "food", "w": 1, "h": 1, "value": 5, "weight": 0.3, "stack": 3, "portions": 1, "energy": 20, "water": -3, "desc": "Dense as a brick."},
	"turnip": {"name": "Turnips", "cat": "food", "w": 1, "h": 1, "value": 3, "weight": 0.4, "stack": 4, "portions": 1, "energy": 10, "water": 3, "desc": "Dug from a trampled field."},
	"apple": {"name": "Apples", "cat": "food", "w": 1, "h": 1, "value": 3, "weight": 0.2, "stack": 4, "portions": 1, "energy": 8, "water": 8, "desc": "Windfalls, bruised and sweet."},
	"cheese": {"name": "Hard Cheese", "cat": "food", "w": 1, "h": 1, "value": 14, "weight": 0.5, "portions": 2, "energy": 30, "water": -5, "desc": "A wheel-end, rind like bark."},
	"dried_fish": {"name": "Dried Eels", "cat": "food", "w": 1, "h": 1, "value": 8, "weight": 0.2, "stack": 3, "portions": 1, "energy": 22, "water": -8, "desc": "Fen eels, split and smoked."},
	"salt_pork": {"name": "Salt Pork", "cat": "food", "w": 1, "h": 1, "value": 14, "weight": 0.5, "portions": 2, "energy": 35, "water": -12, "desc": "Keeps for a whole journey."},
	"venison": {"name": "Venison", "cat": "food", "w": 1, "h": 1, "value": 16, "weight": 0.8, "stack": 3, "portions": 3, "energy": 25, "water": 0, "desc": "Fresh meat."},
	"grain": {"name": "Sack of Barley", "cat": "food", "w": 1, "h": 2, "value": 14, "weight": 2.5, "portions": 4, "raw": true, "desc": "Cannot be eaten raw. Four portions once Maud has it."},
	"honey": {"name": "Honeycomb", "cat": "food", "w": 1, "h": 1, "value": 30, "weight": 0.3, "portions": 1, "energy": 18, "water": 0, "desc": "Sweet, and good on a wound."},
	"waterskin": {"name": "Waterskin", "cat": "food", "w": 1, "h": 2, "value": 12, "weight": 1.0, "pool": 3, "energy": 0, "water": 40, "desc": "Three long drinks. Refilled at camp."},
	"ale": {"name": "Small Ale", "cat": "food", "w": 1, "h": 1, "value": 9, "weight": 0.5, "stack": 2, "energy": 5, "water": 22, "desc": "Wets the throat."},
	# ---------------------------------------------------------------- materials and tools
	"timber": {"name": "Seasoned Timber", "cat": "mat", "w": 1, "h": 1, "value": 6, "weight": 1.5, "stack": 4, "desc": "Unburnt wood. The cart is built of this."},
	"nails": {"name": "Handful of Nails", "cat": "mat", "w": 1, "h": 1, "value": 8, "weight": 0.2, "stack": 6, "desc": "Pulled from burnt timbers."},
	"iron_ingot": {"name": "Iron Bloom", "cat": "mat", "w": 1, "h": 1, "value": 30, "weight": 1.5, "stack": 3, "desc": "The smith always wants iron."},
	"cloth": {"name": "Linen Scraps", "cat": "mat", "w": 1, "h": 1, "value": 5, "weight": 0.1, "stack": 6, "desc": "Clean enough to boil into bandages."},
	"rope": {"name": "Hemp Rope", "cat": "mat", "w": 1, "h": 1, "value": 10, "weight": 0.6, "stack": 2, "desc": "Lashings, traces, a cart's cover."},
	"herbs": {"name": "Yarrow", "cat": "mat", "w": 1, "h": 1, "value": 8, "weight": 0.05, "stack": 6, "desc": "Staunches blood."},
	"leather": {"name": "Cured Hide", "cat": "mat", "w": 1, "h": 1, "value": 14, "weight": 0.8, "stack": 2, "desc": "Straps, harness, shoe-soles."},
	"pitch": {"name": "Pot of Pitch", "cat": "mat", "w": 1, "h": 1, "value": 9, "weight": 0.6, "desc": "Seals a barrel or a cart's bed."},
	"charcoal": {"name": "Charcoal", "cat": "mat", "w": 1, "h": 1, "value": 4, "weight": 0.3, "stack": 4, "desc": "Osric's forge eats it."},
	"tallow": {"name": "Tallow Candles", "cat": "mat", "w": 1, "h": 1, "value": 6, "weight": 0.2, "stack": 4, "desc": "Light for the cellar."},
	"flint": {"name": "Flint and Steel", "cat": "mat", "w": 1, "h": 1, "value": 12, "weight": 0.1, "desc": "Fire, when you want it."},
	"whetstone": {"name": "Whetstone", "cat": "tool", "w": 1, "h": 1, "value": 20, "weight": 0.3, "pool": 4, "desc": "Puts an edge back on a weapon."},
	"hammer": {"name": "Claw Hammer", "cat": "tool", "w": 1, "h": 1, "value": 25, "weight": 0.8, "desc": "Building needs one."},
	"saw": {"name": "Frame Saw", "cat": "tool", "w": 1, "h": 1, "value": 35, "weight": 1.0, "desc": "For anything bigger than a shelf."},
	"tongs": {"name": "Smith's Tongs", "cat": "tool", "w": 1, "h": 1, "value": 30, "weight": 0.9, "desc": "Osric lost his when the forge was taken."},
	"needle": {"name": "Needle and Awl", "cat": "tool", "w": 1, "h": 1, "value": 20, "weight": 0.05, "desc": "Leatherwork and wound-work."},
	"wheel": {"name": "Cart Wheel", "cat": "mat", "w": 2, "h": 2, "value": 60, "weight": 6.0, "desc": "Iron-shod. The cart needs two."},
	# ---------------------------------------------------------------- valuables
	"coin": {"name": "Silver Pennies", "cat": "valuable", "w": 1, "h": 1, "value": 1, "weight": 0.01, "stack": 200, "desc": "Counted into your purse when you get out."},
	"tally": {"name": "Muster Tally", "cat": "valuable", "w": 1, "h": 1, "value": 8, "weight": 0.05, "stack": 10, "desc": "Proof of a dead soldier of the Host."},
	"silver_ring": {"name": "Silver Ring", "cat": "valuable", "w": 1, "h": 1, "value": 60, "weight": 0.05, "desc": "Still warm, or you imagine it."},
	"rosary": {"name": "Wooden Rosary", "cat": "valuable", "w": 1, "h": 1, "value": 18, "weight": 0.05, "desc": "Prayed smooth."},
	"comb": {"name": "Ivory Comb", "cat": "valuable", "w": 1, "h": 1, "value": 55, "weight": 0.05, "desc": "Walrus ivory, carved with hounds."},
	"amber": {"name": "Amber Beads", "cat": "valuable", "w": 1, "h": 1, "value": 75, "weight": 0.05, "desc": "Baltic amber on a silk cord."},
	"candlestick": {"name": "Pewter Candlestick", "cat": "valuable", "w": 1, "h": 2, "value": 45, "weight": 0.8, "desc": "From someone's table."},
	"goblet": {"name": "Silver Goblet", "cat": "valuable", "w": 1, "h": 1, "value": 95, "weight": 0.4, "desc": "Dented. Still silver."},
	"spice": {"name": "Pouch of Pepper", "cat": "valuable", "w": 1, "h": 1, "value": 85, "weight": 0.1, "desc": "Worth more than the man who carried it."},
	"saffron": {"name": "Saffron", "cat": "valuable", "w": 1, "h": 1, "value": 160, "weight": 0.05, "desc": "A fistful."},
	"silk": {"name": "Bolt of Silk", "cat": "valuable", "w": 2, "h": 1, "value": 130, "weight": 0.6, "desc": "Come a long way to end up here."},
	"reliquary": {"name": "Reliquary", "cat": "valuable", "relic": 15, "w": 2, "h": 1, "value": 240, "weight": 1.0, "desc": "A saint's finger bone in gilt."},
	"psalter": {"name": "Illuminated Psalter", "cat": "valuable", "relic": 6, "w": 1, "h": 2, "value": 260, "weight": 0.8, "desc": "A year of a monk's life in blue and gold."},
	"chalice": {"name": "Gold Chalice", "cat": "valuable", "relic": 8, "w": 1, "h": 2, "value": 340, "weight": 0.9, "desc": "Mass was said with this."},
	"gold_cross": {"name": "Altar Cross", "cat": "valuable", "relic": 10, "w": 1, "h": 2, "value": 380, "weight": 1.2, "desc": "Gilt, with garnets."},
	"silver_dish": {"name": "Silver Dish", "cat": "valuable", "w": 2, "h": 2, "value": 240, "weight": 1.5, "desc": "A lord's table service."},
	"tapestry": {"name": "Tapestry", "cat": "valuable", "w": 2, "h": 3, "value": 300, "weight": 3.0, "desc": "A hunt in wool and silk."},
	"dispatch": {"name": "Host Dispatch", "cat": "valuable", "w": 1, "h": 1, "value": 45, "weight": 0.02, "desc": "Orders, counts, a list of villages."},
	"writ": {"name": "Ducal Writ", "cat": "valuable", "w": 1, "h": 2, "value": 150, "weight": 0.05, "desc": "The Duke's seal on it."},
	# ---------------------------------------------------------------- quest items
	"tithe_ledger": {"name": "Tithe Ledger", "cat": "quest", "w": 1, "h": 2, "value": 150, "weight": 0.6, "quest": true, "desc": "Who owed what in Dunmere. Proof of whose land this is."},
	"company_colours": {"name": "Grey Company Colours", "cat": "quest", "w": 2, "h": 1, "value": 80, "weight": 0.8, "quest": true, "desc": "Your company's banner, taken as a trophy."},
	"gilded_casket": {"name": "The Gilded Casket", "cat": "quest", "w": 3, "h": 2, "value": 0, "weight": 9.0, "quest": true, "desc": "Gilt and enamel over oak, sealed with the White Hart, and heavier than it looks. The Sultan's men crossed half the world for what is in it. Whoever you are not carrying it to will come for it."},
	"emir_standard": {"name": "The Emir's Standard", "cat": "quest", "w": 1, "h": 3, "value": 0, "weight": 1.8, "quest": true, "desc": "Yellow silk on a short lance, a line of script worked along it in black. It stood before the Emir's pavilion, and his men would rather die than see it carried off."},
	"abbey_keys": {"name": "Keys of St Osyth", "cat": "quest", "w": 1, "h": 1, "value": 0, "weight": 0.4, "quest": true, "desc": "A ring of iron keys, one for every door in the abbey. The Order's quartermaster kept it in his house by the stores."},
	"sacristans_book": {"name": "The Sacristan's Book", "cat": "quest", "w": 1, "h": 2, "value": 0, "weight": 0.7, "quest": true, "desc": "Every cope, candlestick and relic of St Osyth's, entered in a careful hand. The last entry is a casket, and where it was taken the night the Order came."},
	"tom_seal": {"name": "Black Tom's Seal", "cat": "quest", "w": 1, "h": 1, "value": 200, "weight": 0.1, "quest": true, "desc": "Proof the bandit captain is dead."},
	"cart_axle": {"name": "Cart Axle", "cat": "quest", "w": 4, "h": 1, "value": 0, "weight": 14.0, "quest": true, "desc": "A seasoned ash axle with its iron arms. The quarrymen of Rock Woods kept a spare in their sheds, and the band there has not burnt it yet."},
	"cart_wheels": {"name": "Pair of Cart Wheels", "cat": "quest", "w": 3, "h": 3, "value": 0, "weight": 18.0, "quest": true, "desc": "Two iron-shod wheels, lashed together. Taken off a wagon by the band at the Fortified Outpost."},
	"cart_frame": {"name": "Cart Frame", "cat": "quest", "w": 4, "h": 2, "value": 0, "weight": 16.0, "quest": true, "desc": "The bed and shafts of a farm cart, knocked down for carrying. It lay in the abbey's barn."},
	"cart_fittings": {"name": "Cart Ironwork", "cat": "quest", "w": 2, "h": 2, "value": 0, "weight": 9.0, "quest": true, "desc": "Linchpins, strakes, hoops and a drag chain, from the castle smithy. Nobody else in the March has iron to spare for them."},
	"route_map": {"name": "Drover's Route Map", "cat": "quest", "w": 1, "h": 1, "value": 120, "weight": 0.05, "quest": true, "desc": "The old drove roads south, past the Host's pickets."},
	# ---------------------------------------------------------------- keys
	"reeve_key": {"name": "Reeve's Key", "cat": "key", "w": 1, "h": 1, "value": 90, "weight": 0.05, "desc": "Opens the strongroom of the Reeve's Hall. Good for one turn: it stays in the lock."},
	"undercroft_key": {"name": "Undercroft Key", "cat": "key", "w": 1, "h": 1, "value": 70, "weight": 0.05, "desc": "Opens the undercroft by the tithe barn, and the tunnel beyond. Good for one turn: it stays in the lock."},
	"sacristy_key": {"name": "Sacristy Key", "cat": "key", "w": 1, "h": 1, "value": 180, "weight": 0.05, "desc": "Opens the sacristy beside the abbey church. Good for one turn: it stays in the lock."},
	"postern_key": {"name": "Postern Key", "cat": "key", "w": 1, "h": 1, "value": 260, "weight": 0.05, "desc": "Opens the postern gate of the Hold. Good for one turn: it stays in the lock."},
}


static func has(id: String) -> bool:
	return ITEMS.has(id)


static func def(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func display_name(id: String) -> String:
	return def(id).get("name", id)


static func category(id: String) -> String:
	return def(id).get("cat", "")


static func stack_size(id: String) -> int:
	return int(def(id).get("stack", 1))


static func is_stackable(id: String) -> bool:
	return stack_size(id) > 1
