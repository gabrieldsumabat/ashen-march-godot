class_name RaidAftermath
extends RefCounted
## What a raid's result does to the campaign once you are home, or are not.

const RANSOM_SHARE := 1.0 / 3.0     # of the purse, when the Order of the White Hart takes you


## Applies how a raid went: gear lost or brought home, silver banked, quest progress, a trader
## brought home. Returns lines for the summary screen.
static func apply(c: Campaign, result: RaidResult) -> Array[String]:
	var lines: Array[String] = []
	c.in_raid = false
	if RunMode.ends_run(c.mode, result):
		c.fallen = {"day": c.day, "map": result.map_id, "by": result.killed_by, "how": RaidOutcome.FELL}
	c.stats.raids += 1
	c.last_outcome = result.outcome
	c.stats.kills += result.kills.size()
	for k in result.kills:
		if str(k.get("boss", "")) != "":
			c.flags.bosses[k.boss] = true
			if FactionDb.BOSSES.has(k.boss):
				c.chronicle.add(c.day, "%s is dead. The hills are already saying who did it." % FactionDb.BOSSES[k.boss].name, "deeds", c)
	if result.outcome == RaidOutcome.DIED:
		c.stats.died += 1
		lines.append(_fall(c, result))
	else:
		c.stats.extracted += 1
		_come_home(c, result, lines)
	lines.append_array(_war_moves(c))
	lines.append_array(c.progress.after_raid(result))
	lines.append_array(c.quests.apply_raid(result, c))
	lines.append_array(c.world.on_raid(result, result.searched, Dice.new(hash([c.day, result.map_id, "gangs"]))))
	c.hear_the_world()
	return lines


## What a fall costs you, and the line the summary tells it by.
static func _fall(c: Campaign, result: RaidResult) -> String:
	if result.killed_by == FactionDb.THE_ORDER:
		var ransom := ransomed(c)
		c.note("The White Hart sold me back to my own people.")
		return "The Order of the White Hart took you for ransom. They kept the silver you carried and %d from the purse, and sent you home in your own kit." % ransom
	c.loadout.lose_all_but_pouch()
	if c.is_over():
		return "You fell in the ruins, and nobody carried you back. Your march ends here."
	c.note("I did not come back on my own feet.")
	return "You fell. They carried you back, but everything you had on you is gone."


static func _come_home(c: Campaign, result: RaidResult, lines: Array[String]) -> void:
	var banked := bank_coins(c)
	if banked > 0:
		lines.append("%d silver counted into the purse." % banked)
	if result.toll > 0:
		c.coin = maxi(0, c.coin - result.toll)
		lines.append("Paid %d silver for the way out." % result.toll)
	if result.key_used != "" and c.loadout.use_key(result.key_used):
		lines.append("The %s stays in the lock of the way out." % ItemDb.display_name(result.key_used))
	for f in result.freed:
		c.stats.freed += 1
		c.flags.rescued[f.id] = true
		lines.append("%s is free and back at the cellar." % f.name)
		c.chronicle.add(c.day, "%s is home, and the cellar is the better for it." % f.name, "cellar", c)
	c.note("Came back alive from %s." % MapDb.get_map(result.map_id).get("name", result.map_id))


## What the raid's end means for the holy war (HolyWar.after_raid): the assault is behind you
## whether you saw its end or not, and a side that is done here is gone by the next raid.
static func _war_moves(c: Campaign) -> Array[String]:
	var lines := c.war.after_raid()
	for line in lines:
		c.chronicle.add(c.day, line, "church", c)
	if c.war.over():
		c.world.gangs.open_hold(Gangs.KINGS_HOLD)   # the abbey is the bandits' from the next night
	return lines


## Taken by the Order of the White Hart: they keep the silver you carry and a third of the purse at
## home as your ransom, and leave you your kit. Returns what they took from the purse.
static func ransomed(c: Campaign) -> int:
	for g in c.loadout.all_grids():
		for it in g.items():
			if it.id == "coin":
				g.remove(it)
	var ransom := ceili(c.coin * RANSOM_SHARE)
	c.coin -= ransom
	return ransom


## Silver found in a raid goes into the purse.
static func bank_coins(c: Campaign) -> int:
	var got := 0
	for g in c.loadout.all_grids():
		got += g.count("coin")
		g.take("coin", g.count("coin"))
	c.coin += got
	return got
