class_name Args
extends RefCounted
## The options given after "--" on the command line (OS.get_cmdline_user_args): flags such as
## "--still" and named values such as "--open=strongroom_coffer" or "--at=12,-40". Names are asked
## for whole, dashes included, without the "=".


static func has(flag: String) -> bool:
	return OS.get_cmdline_user_args().has(flag)


## The value given for a name ("--open=kit" -> "kit"), or the fallback if it was not given.
static func text(name: String, fallback := "") -> String:
	var prefix := name + "="
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


static func given(name: String) -> bool:
	return text(name, "\n") != "\n"


static func number(name: String, fallback := -1.0) -> float:
	return float(text(name)) if given(name) else fallback


static func whole(name: String, fallback := -1) -> int:
	return int(text(name)) if given(name) else fallback


## A comma-separated value ("--shot=a.png,b.png"), or an empty list.
static func list(name: String) -> PackedStringArray:
	return text(name).split(",", false)


## Two numbers ("--at=12,-40"), or the fallback.
static func vec2(name: String, fallback := Vector2.INF) -> Vector2:
	var parts := list(name)
	return Vector2(float(parts[0]), float(parts[1])) if parts.size() >= 2 else fallback
