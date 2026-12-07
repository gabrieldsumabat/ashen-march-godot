class_name HallBosses
extends RefCounted
## Who keeps the Reeve's Hall (the user, 2026-12-07): a boss of the quests, and no band's man. He
## has no hold, no bank and no parties; he sits in the hall with his guard until he is killed, and
## the next of CANDIDATES takes it after him. With none left the hall stands empty.

const CANDIDATES := ["black_tom"]   # FactionDb.BOSSES ids, in the order they take the hall


## The boss who keeps the hall, given those already killed (Campaign.flags "bosses"), or "".
static func holder(dead: Dictionary) -> String:
	for id: String in CANDIDATES:
		if not dead.get(id, false):
			return id
	return ""


## Whether a name is one of theirs: no band's man is ever called it.
static func is_named(boss_name: String) -> bool:
	return CANDIDATES.any(func(id: String) -> bool: return str(FactionDb.BOSSES[id].name) == boss_name)
