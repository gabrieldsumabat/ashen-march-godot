class_name ReadyCheck
extends RefCounted
## What you would be going up with, read at a glance before you go: each thing that decides how
## a raid goes for you, whether it is in hand, and one short line on it. The camp shows it beside
## your kit and above the button that takes you up. The user (2026-12-01): the camp's screens
## should make it "much easier for the player to process whats going and decide on their in raid
## decisions".
##
## A line: {"what": its name, "state": "good", "warn" or "bad", "says": the short line}.

const GOOD := "good"
const WARN := "warn"
const BAD := "bad"
const WORN: Array[String] = ["head", "body", "legs"]
const HEAVY_LOAD := "Burdened"


## Every line, in the order a man checks himself over: his arms, his harness, his own body, what
## he carries to mend it and to keep going, the room he has for what he finds, and what he
## stands to lose.
static func of(loadout: Loadout, body: Body) -> Array[Dictionary]:
	var lines: Array[Dictionary] = [_weapon(loadout), _harness(loadout)]
	if body:
		lines.append(_body(body))
	lines.append(_carried(loadout, "med", "Dressings", "Nothing to bind a wound with", BAD))
	lines.append(_carried(loadout, "food", "Food and drink", "Nothing to eat or drink up there", WARN))
	lines.append(_room(loadout))
	lines.append(_load(loadout))
	return lines


## The worst state among some lines: what colour the whole check is.
static func worst(lines: Array[Dictionary]) -> String:
	var out := GOOD
	for line in lines:
		if line.state == BAD:
			return BAD
		if line.state == WARN:
			out = WARN
	return out


static func _weapon(loadout: Loadout) -> Dictionary:
	var weapon := loadout.item_in("weapon")
	if weapon == null:
		return _line("Weapon", WARN, "None: the cellar's old hatchet goes up with you")
	var shield := loadout.shield_in_use()
	return _line("Weapon", GOOD, weapon.display_name() + (" and %s" % shield.display_name().to_lower() if shield else ""))


static func _harness(loadout: Loadout) -> Dictionary:
	var bare: Array[String] = []
	for slot in WORN:
		if loadout.item_in(slot) == null:
			bare.append(slot)
	if bare.is_empty():
		return _line("Harness", GOOD, "Head, body and legs covered")
	if bare.size() == WORN.size():
		return _line("Harness", BAD, "Nothing on: every blow lands on you")
	return _line("Harness", WARN, "Bare: %s" % " and ".join(bare))


static func _body(body: Body) -> Dictionary:
	var hurt: Array[String] = []
	for part: String in Body.PARTS:
		if body.fraction(part) < 0.999:
			hurt.append(str(Body.NAMES[part]))
	var bleeding := body.bleeding()
	if bleeding.x + bleeding.y > 0 or body.has_fracture():
		return _line("Your body", BAD, "Bleeding or broken: get it tended first")
	if hurt.is_empty():
		return _line("Your body", GOOD, "Whole")
	return _line("Your body", WARN, "Hurt: %s" % ", ".join(hurt))


static func _carried(loadout: Loadout, category: String, what: String, none: String, if_none: String) -> Dictionary:
	var count := 0
	for item in loadout.all_items():
		if item.category() == category:
			count += item.count
	if count == 0:
		return _line(what, if_none, none)
	return _line(what, GOOD, "%d to hand" % count)


static func _room(loadout: Loadout) -> Dictionary:
	if loadout.item_in("pack") == null:
		return _line("Room", WARN, "No pack: little room for what you find")
	return _line("Room", GOOD, loadout.item_in("pack").display_name())


static func _load(loadout: Loadout) -> Dictionary:
	var kg := loadout.total_weight()
	var at_risk := int(loadout.total_value() - loadout.pouch.total_value())
	var says := "%.0f kg, %d silver of kit at risk" % [kg, at_risk]
	if Burden.burdened(kg):
		return _line("Load", WARN, "%s: %s, %d%% pace" % [HEAVY_LOAD, says, roundi(Burden.pace(kg) * 100.0)])
	return _line("Load", GOOD, says)


static func _line(what: String, state: String, says: String) -> Dictionary:
	return {"what": what, "state": state, "says": says}
