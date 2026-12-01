class_name Contact
extends RefCounted
## What a blow sounds and looks like when a guard stops it: steel on steel rings and throws
## sparks; anything on wood knocks and throws none. The user (2026-12-01): "If they hit wood
## instead of metal there should be a separate sound and no sparks". Weapons are named by their
## model (Sword.kind).

const WOODEN_BLOWS: Array[String] = ["cudgel", "staff"]   # weapons that strike with wood
## Weapons whose guard is their haft: a blow stopped by one lands on wood.
const HAFTED: Array[String] = ["axe", "spear", "halberd", "staff", "fork", "bill", "poleaxe", "cudgel", "hammer"]


## Whether a blow stopped by a guard rings: steel met steel. striker: the weapon that struck.
## guard: the weapon held up against it. shielded: a shield took it, which is boards.
static func rings(striker: String, guard: String, shielded: bool) -> bool:
	return not shielded and not WOODEN_BLOWS.has(striker) and not HAFTED.has(guard)


## Whether a blow that glances off a man's harness rings: all but a wooden one does.
static func rings_on_harness(striker: String) -> bool:
	return not WOODEN_BLOWS.has(striker)
