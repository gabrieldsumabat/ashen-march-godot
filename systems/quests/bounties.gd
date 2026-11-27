class_name Bounties
extends RefCounted
## Traders put a price on the bosses of the gangs that grow too strong: a quest to kill whoever
## leads the gang when you find him (a kill_boss on the gang, "gang:<id>"). The trader is the one
## the gang hurts most, by what it comes for (food: Maud, iron: Osric, silver: Ysolde, medicine:
## Brother Anselm), or Sergeant Brand, or Maud. It pays in silver and in that trader's goods, more
## for a bigger gang. A bounty on a gang that is swallowed or scatters is withdrawn, unless you
## have already done it.

const POSTED_AT := 6               # renown at which a gang's boss gets a price on his head
const BY_WANT := {"food": "maud", "iron": "osric", "silver": "ysolde", "physic": "anselm"}
const PAYS_IN := {"maud": ["cloth", 3], "osric": ["iron_ingot", 1], "ysolde": ["tally", 2], "anselm": ["herbs", 3], "brand": ["iron_ingot", 1]}


## Posts bounties on gangs grown strong enough and withdraws those on gangs gone. Returns lines for
## the morning report.
static func update(camp: Campaign) -> Array[String]:
	var lines: Array[String] = []
	var gangs := camp.world.gangs
	var log := camp.quests
	for q in log.bounties.duplicate():
		var g := gangs.by_who(str(q.objectives[0].boss))
		if g == null and log.state(q, camp) == "active":
			log.bounties.erase(q)
			log.progress.erase(q.id)
			lines.append("The price on %s is gone with them." % q.gang_name)
	for g in gangs.list:
		if g.renown < POSTED_AT or _posted(log, g):
			continue
		var q := make(g, camp)
		log.bounties.append(q)
		lines.append("%s has put a price on the head of whoever leads %s." % [TraderDb.get_trader(q.by).name, g.called()])
	return lines


static func _posted(log: QuestLog, g: Gang) -> bool:
	for q in log.bounties:
		if q.objectives[0].boss == g.who() and not log.is_done(q.id):
			return true
	return false


## The bounty quest on a gang's boss.
static func make(g: Gang, camp: Campaign) -> Dictionary:
	var by := trader_for(g, camp)
	var pay: Array = PAYS_IN[by]
	var n := int(pay[1]) + int(int(pay[1]) * g.renown / 8)
	return {
		"id": "b%d_%d" % [g.id, camp.day], "by": by, "bounty": true, "gang_name": g.called(),
		"name": "A Price on %s" % Wording.sentence(g.called()),
		"text": "%s leads %s, and they take every %s they can find. Kill whoever leads them when you find him, and come back." % [g.boss, g.called(), FactionDb.seeking(str(g.wants()[0]))],
		"objectives": [{"kind": "kill_boss", "boss": g.who(), "n": 1, "label": "whoever leads %s" % g.called()}],
		"reward": {"coin": 30 + 8 * g.renown, "items": [[pay[0], n]]},
	}


## The trader a gang hurts most, if here; else Sergeant Brand, else Maud.
static func trader_for(g: Gang, camp: Campaign) -> String:
	var by := str(BY_WANT.get(str(g.wants()[0]), "maud"))
	if camp.trade.is_unlocked(by, camp):
		return by
	return "brand" if camp.trade.is_unlocked("brand", camp) else "maud"


## Bounties are saved whole, so a loaded one must have exactly the shape make() gives.
## A bounty's id: "b<gang id>_<day posted>".
static func is_id(id: String) -> bool:
	return id.begins_with("b") and id.substr(1).get_slice("_", 0).is_valid_int() and id.get_slice("_", 1).is_valid_int()


static func is_valid(q: Variant) -> bool:
	if not q is Dictionary or not is_id(str(q.get("id", ""))) or not TraderDb.TRADERS.has(str(q.get("by", ""))):
		return false
	if not q.get("objectives") is Array or (q.objectives as Array).size() != 1 or not q.get("reward") is Dictionary:
		return false
	var o: Variant = q.objectives[0]
	if not o is Dictionary or o.get("kind") != "kill_boss" or not str(o.get("boss", "")).begins_with("gang:"):
		return false
	for pair in q.reward.get("items", []):
		if not pair is Array or (pair as Array).size() != 2 or not ItemDb.has(str(pair[0])):
			return false
	return true
