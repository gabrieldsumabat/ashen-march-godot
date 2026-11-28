class_name TalentDb
extends RefCounted
## The talent tree: three paths, Soldier (the line), Survivor (the road) and Shadow (the ditch). A
## path's tiers open as you spend points in it (TIER_AT); each talent has one to three ranks, each
## rank giving its "per" figure to Progress.mods() under its "mod" key ("add": added; otherwise a
## share taken off or put on, as the key means).

const TIER_AT := [0, 3, 6, 10]

const PATHS := {
	"soldier": {"name": "Soldier", "says": "the line", "talents": [
		{"id": "drilled", "name": "Drilled", "tier": 1, "ranks": 3, "mod": "light_speed", "per": 0.04, "text": "Light blows %d%% quicker."},
		{"id": "shield_wall", "name": "Shield Wall", "tier": 1, "ranks": 3, "mod": "shield_cost", "per": 0.06, "text": "Blocks on a shield cost %d%% less breath."},
		{"id": "heavy_hand", "name": "Heavy Hand", "tier": 2, "ranks": 3, "mod": "heavy_harm", "per": 0.08, "text": "Heavies %d%% harder."},
		{"id": "riposte", "name": "Riposte", "tier": 2, "ranks": 2, "mod": "riposte", "per": 0.2, "text": "A riposte after a parry %d%% harder, and its moment longer."},
		{"id": "sure_footing", "name": "Sure Footing", "tier": 3, "ranks": 2, "mod": "rocked", "per": 0.2, "text": "Rocked %d%% less by a blow on your guard."},
		{"id": "shoulder", "name": "Shoulder", "tier": 3, "ranks": 1, "mod": "shoulder", "per": 1.0, "text": "Your shoves cost half the breath and land as if you were 15 kg heavier."},
		{"id": "cleaver", "name": "Cleaver", "tier": 4, "ranks": 1, "mod": "cleave", "per": 1.0, "text": "Your heavies pass through one more man."},
	]},
	"survivor": {"name": "Survivor", "says": "the road", "talents": [
		{"id": "deep_lungs", "name": "Deep Lungs", "tier": 1, "ranks": 3, "mod": "breath", "per": 5.0, "text": "%d more breath."},
		{"id": "thick_skin", "name": "Thick Skin", "tier": 1, "ranks": 3, "mod": "health", "per": 0.05, "text": "%d%% more health in every part."},
		{"id": "packhorse", "name": "Packhorse", "tier": 2, "ranks": 3, "mod": "free_kg", "per": 4.0, "text": "%d kg more before your load slows you."},
		{"id": "field_dressing", "name": "Field Dressing", "tier": 2, "ranks": 2, "mod": "treat", "per": 0.2, "text": "Wounds treated %d%% quicker."},
		{"id": "iron_gut", "name": "Iron Gut", "tier": 3, "ranks": 2, "mod": "hunger", "per": 0.15, "text": "Hunger and thirst %d%% slower."},
		{"id": "second_wind", "name": "Second Wind", "tier": 3, "ranks": 1, "mod": "second_wind", "per": 1.0, "text": "Once a raid, when your breath runs out, half of it comes back at once."},
		{"id": "hard_to_kill", "name": "Hard to Kill", "tier": 4, "ranks": 1, "mod": "hard_to_kill", "per": 1.0, "text": "Once a raid, a blow that would kill you leaves you standing on a sliver."},
	]},
	"shadow": {"name": "Shadow", "says": "the ditch", "talents": [
		{"id": "soft_step", "name": "Soft Step", "tier": 1, "ranks": 3, "mod": "heard", "per": 0.1, "text": "Your footfalls carry %d%% less far."},
		{"id": "light_fingers", "name": "Light Fingers", "tier": 1, "ranks": 3, "mod": "find", "per": 0.1, "text": "A %d%% chance of turning up something more where you search first."},
		{"id": "low_profile", "name": "Low Profile", "tier": 2, "ranks": 2, "mod": "seen_crouched", "per": 0.15, "text": "Crouched, you are seen from %d%% closer."},
		{"id": "fleet", "name": "Fleet", "tier": 2, "ranks": 2, "mod": "run", "per": 0.04, "text": "You run %d%% faster."},
		{"id": "backstab", "name": "Backstab", "tier": 3, "ranks": 2, "mod": "backstab", "per": 0.4, "text": "%d%% more harm to a man who has not seen you."},
		{"id": "throat", "name": "Throat", "tier": 3, "ranks": 1, "mod": "horn_delay", "per": 10.0, "text": "A party of the Host takes ten seconds longer to blow its horn after you drop one of its men."},
		{"id": "ghost", "name": "Ghost", "tier": 4, "ranks": 1, "mod": "ghost", "per": 1.0, "text": "Men who saw you count for half as witnesses with the Host."},
	]},
}
const ORDER := ["soldier", "survivor", "shadow"]


static func talent(id: String) -> Dictionary:
	for p in ORDER:
		for t: Dictionary in PATHS[p].talents:
			if t.id == id:
				return t
	return {}


static func path_of(id: String) -> String:
	for p in ORDER:
		for t: Dictionary in PATHS[p].talents:
			if t.id == id:
				return p
	return ""


## What one rank gives, in words.
static func says(t: Dictionary, ranks := 1) -> String:
	var per := float(t.per) * ranks
	if not str(t.text).contains("%d"):
		return str(t.text)
	var shown := per * 100.0 if per < 1.0 else per
	return str(t.text) % roundi(shown)
