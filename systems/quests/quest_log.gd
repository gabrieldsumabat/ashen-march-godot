class_name QuestLog
extends RefCounted
## Quest progress and claiming. A quest is "locked" (its trader isn't here yet or it follows
## another), "active", "ready" (every objective met: claim it) or "done".
## Counted objectives (kill, visit, extract, rescue) tally events as they happen, but only while
## the quest is active. The rest (hand, ransom, larder, day, cart) are read live from the camp.

const COUNTED := ["kill", "kill_boss", "visit", "extract", "rescue"]
const ICONS := {"kill": "skull", "kill_boss": "crown", "hand": "hand", "visit": "eye", "extract": "door",
	"rescue": "chain", "ransom": "coin", "larder": "bowl", "day": "sun", "cart": "wheel"}

var done := {}        # quest id -> true
var progress := {}    # quest id -> [count per objective]
var daily: Array = [] # today's contracts (same shape as QuestDb entries)
var bounties: Array = [] # prices on gang bosses' heads (Bounties)


func all_quests() -> Array:
	return QuestDb.QUESTS + daily + bounties


func quest(quest_id: String) -> Dictionary:
	for q in all_quests():
		if q.id == quest_id:
			return q
	return {}


func is_done(quest_id: String) -> bool:
	return done.has(quest_id)


## Quest items that no longer turn up in the ruins: every quest they serve is done (a seal does
## not drop again once its quest is handed in).
func spent_items() -> Dictionary:
	var out := {}
	for id in ItemDb.ITEMS:
		if ItemDb.category(id) != "quest":
			continue
		var serves := QuestDb.quests_for_item(id)
		if not serves.is_empty() and serves.all(func(q: String) -> bool: return is_done(q)):
			out[id] = true
	return out


func state(q: Dictionary, camp: Campaign) -> String:
	if done.has(q.id):
		return "done"
	if lock_reason(q, camp) != "":
		return "locked"
	for i in q.objectives.size():
		var p := objective_progress(q, i, camp)
		if p.x < p.y:
			return "active"
	return "ready"


func lock_reason(q: Dictionary, camp: Campaign) -> String:
	if not camp.trade.is_unlocked(q.by, camp):
		return "%s is not with you yet" % TraderDb.get_trader(q.by).name
	if q.has("after") and not done.has(q.after):
		return "After “%s”" % QuestDb.find(q.after).get("name", q.after)
	return ""


## (have, need) for one objective.
func objective_progress(q: Dictionary, i: int, camp: Campaign) -> Vector2i:
	var o: Dictionary = q.objectives[i]
	var need := int(o.get("n", 1))
	match str(o.kind):
		"hand":
			return Vector2i(mini(camp.stash.count(o.item, o.get("found", false)), need), need)
		"ransom":
			return Vector2i(mini(camp.coin, int(o.coin)), int(o.coin))
		"larder":
			return Vector2i(mini(int(camp.larder), need), need)
		"day":
			return Vector2i(mini(camp.day, need), need)
		"cart":
			return Vector2i(mini(camp.journey.cart_stage, need), need)
	return Vector2i(mini(_counts(q)[i], need), need)


func objective_text(o: Dictionary) -> String:
	var n := int(o.get("n", 1))
	var where := " in %s" % MapDb.get_map(o.map).name if o.has("map") else ""
	match str(o.kind):
		"kill":
			var who: String = FactionDb.faction_name(o.faction) if o.has("faction") else " or ".join(o.units.map(func(u: String) -> String: return FactionDb.unit_name(u)))
			return "Kill %d · %s%s" % [n, who, where]
		"kill_boss":
			return "Kill %s" % str(o.get("label", FactionDb.boss_name(o.boss)))
		"hand":
			return "Hand over %d · %s%s" % [n, ItemDb.display_name(o.item), " (found)" if o.get("found", false) else ""]
		"visit":
			return "Stand in %s" % MapDb.zone_name(o.map, o.zone)
		"extract":
			return "Get out alive%s" % where + (" ×%d" % n if n > 1 else "")
		"rescue":
			if str(o.get("captive", "")) != "":
				return "Free %s and get out" % MapDb.captive_name(str(o.captive))
			return "Free %d captives and get out" % n
		"ransom":
			return "Pay %d silver" % int(o.coin)
		"larder":
			return "%d portions in the larder" % n
		"day":
			return "See day %d" % n
		"cart":
			return "Build the cart (%d of %d)" % [n, Journey.CART_STAGES.size()]
	return str(o.kind)


static func icon_for(o: Dictionary) -> String:
	return ICONS.get(str(o.kind), "dot")


## A raid's events: kills and visits count whatever happened; getting out and rescues count only
## if you got out. Returns lines to show ("Teeth: 2 of 3").
func apply_raid(result: RaidResult, camp: Campaign) -> Array[String]:
	var lines: Array[String] = []
	for k in result.kills:
		_count(camp, "kill", {"unit": k.unit, "faction": k.faction, "map": result.map_id}, lines)
		if str(k.get("boss", "")) != "" or str(k.get("gang", "")) != "":
			_count(camp, "kill_boss", {"boss": str(k.get("boss", "")), "gang": str(k.get("gang", ""))}, lines)
	for z in result.visited:
		_count(camp, "visit", {"map": result.map_id, "zone": z}, lines)
	if result.outcome == "extracted":
		_count(camp, "extract", {"map": result.map_id}, lines)
		for f in result.freed:
			_count(camp, "rescue", {"captive": f.id}, lines)
	return lines


func _count(camp: Campaign, kind: String, ev: Dictionary, lines: Array[String]) -> void:
	for q in all_quests():
		if state(q, camp) != "active":
			continue
		var counts := _counts(q)
		for i in q.objectives.size():
			var o: Dictionary = q.objectives[i]
			if o.kind != kind or counts[i] >= int(o.get("n", 1)) or not _matches(o, ev):
				continue
			counts[i] += 1
			lines.append("%s: %d of %d" % [q.name, counts[i], int(o.get("n", 1))])


func _matches(o: Dictionary, ev: Dictionary) -> bool:
	match str(o.kind):
		"kill":
			if o.has("faction") and o.faction != ev.faction:
				return false
			if o.has("units") and not ev.unit in o.units:
				return false
			return not o.has("map") or o.map == ev.map
		"kill_boss":
			return o.boss == ev.boss or o.boss == str(ev.get("gang", ""))
		"visit":
			return o.map == ev.map and o.zone == ev.zone
		"extract":
			return not o.has("map") or o.map == ev.map
		"rescue":
			return str(o.get("captive", "")) == "" or o.captive == ev.captive
	return false


func _counts(q: Dictionary) -> Array:
	if not progress.has(q.id):
		var zeros := []
		zeros.resize(q.objectives.size())
		zeros.fill(0)
		progress[q.id] = zeros
	return progress[q.id]


## Hands over the goods, pays the ransom, and gives the reward. False if not ready.
## Items a quest that is active right now still wants: id -> true (starred in grids, and never
## sold off with the valuables).
func wanted(camp: Campaign) -> Dictionary:
	var out := {}
	for q in all_quests():
		if state(q, camp) != "active":
			continue
		for o in q.objectives:
			if o.kind == "hand":
				out[o.item] = true
	return out


## The zones of this map that an active quest still wants you to stand in.
func places_to_visit(camp: Campaign, map_id: String) -> Array[String]:
	var out: Array[String] = []
	for q in all_quests():
		if state(q, camp) != "active":
			continue
		for i in q.objectives.size():
			var o: Dictionary = q.objectives[i]
			if o.kind == "visit" and o.map == map_id and objective_progress(q, i, camp).x < 1 and not o.zone in out:
				out.append(o.zone)
	return out


func claim(quest_id: String, camp: Campaign) -> bool:
	var q := quest(quest_id)
	if q.is_empty() or state(q, camp) != "ready":
		return false
	for o in q.objectives:
		if o.kind == "hand":
			camp.stash.take(o.item, int(o.n), o.get("found", false))
		elif o.kind == "ransom":
			camp.coin -= int(o.coin)
	var r: Dictionary = q.reward
	camp.coin += int(r.get("coin", 0))
	for pair in r.get("items", []):
		camp.receive(Item.make(pair[0], int(pair[1])))

	if r.has("flag"):
		camp.flags[r.flag] = true
	done[quest_id] = true
	camp.note("%s — done." % q.name)
	for line in camp.progress.add_xp(Progress.QUEST_XP):
		camp.note(line)
	return true


## Two small contracts each morning: a hunt and an errand, from whoever is here.
func roll_daily(camp: Campaign, dice: Dice) -> void:
	for q in daily:
		progress.erase(q.id)
		done.erase(q.id)
	daily = DailyContracts.roll(camp, dice)


func to_dict() -> Dictionary:
	return {"done": done.duplicate(), "progress": progress.duplicate(true), "daily": daily.duplicate(true), "bounties": bounties.duplicate(true)}


func load_from(d: Dictionary) -> void:
	done = {}
	for k in d.get("done", {}):
		if QuestDb.find(k).size() > 0 or str(k).begins_with("d") or str(k).begins_with("b"):
			done[k] = true
	progress = {}
	var raw_progress: Dictionary = d.get("progress", {})
	for k in raw_progress:
		if raw_progress[k] is Array:
			progress[k] = raw_progress[k].map(func(v: Variant) -> int: return maxi(0, int(v)))
	daily = []
	for q in d.get("daily", []):
		if DailyContracts.is_valid(q):
			daily.append(q)
	bounties = []
	for q in d.get("bounties", []):
		if Bounties.is_valid(q):
			bounties.append(q)
