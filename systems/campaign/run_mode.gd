class_name RunMode
extends RefCounted
## How hard a campaign is, chosen when it begins (decided 2026-11-28):
##   softcore  fall in the ruins and you lose what you wore and carried (the secure pouch stays),
##             but you wake whole in the cellar and the march goes on
##   hardcore  one life: fall and the march ends. Taken by the Order of the White Hart you are
##             ransomed, not killed, and go on. Closing the game while you are in the ruins counts
##             as falling there. The save stays as a memorial line on the main menu.

const SOFTCORE := "softcore"
const HARDCORE := "hardcore"
const MODES := [SOFTCORE, HARDCORE]
const NAMES := {SOFTCORE: "Softcore", HARDCORE: "Hardcore"}
const BADGES := {SOFTCORE: "Softcore", HARDCORE: "Hardcore · one life"}
const RULES := {
	SOFTCORE: "Fall in the ruins and you lose everything you wore and carried but your secure pouch. You wake whole in the cellar, and the march goes on.",
	HARDCORE: "One life. Fall in the ruins and your march ends there. The Order of the White Hart takes you for ransom rather than killing you. Closing the game while you are in the ruins counts as falling there.",
}


static func valid(mode: Variant) -> String:
	return str(mode) if str(mode) in MODES else SOFTCORE


## Whether a raid that went this way ends the run.
static func ends_run(mode: String, result: RaidResult) -> bool:
	return mode == HARDCORE and result.outcome == RaidOutcome.DIED and result.killed_by != FactionDb.THE_ORDER


## What the menu remembers of a run that has ended: where and when it ended, and what it came to.
static func epitaph(camp: Campaign) -> String:
	var f := camp.fallen
	var head := ""
	if str(f.get("how", "")) == RaidOutcome.QUIT:
		head = "Lost in the ruins on day %d" % int(f.day)
	else:
		head = "Fell on day %d" % int(f.day)
		var map_id := str(f.get("map", ""))
		if map_id != "" and MapDb.get_map(map_id).has("name"):
			head += " in %s" % MapDb.get_map(map_id).name
		var by := killer(camp, str(f.get("by", "")))
		if by != "":
			head += ", to %s" % by
	var raids := int(camp.stats.raids)
	return "%s. %d %s, %d felled, %d freed." % [head, raids, "raid" if raids == 1 else "raids", int(camp.stats.kills), int(camp.stats.freed)]


## Who a killer was, in words: a gang by its name, a side by what it is called, or "" if nobody knows.
static func killer(camp: Campaign, by: String) -> String:
	if by == "":
		return ""
	var g := camp.world.gangs.by_who(by)
	if g:
		return g.called()
	return FactionDb.called(by)
