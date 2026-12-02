class_name QuestLog
extends RefCounted
## Quest progress and claiming. A quest's state is one of QuestState: locked (its trader isn't here
## yet or it follows another), active, ready (every objective met: claim it) or done.
## What each kind of objective counts, says and takes is its QuestGoal: counted kinds (kill, visit,
## extract, rescue) tally raid events as they happen, but only while the quest is active; the rest
## (hand, ransom, larder, day, cart) are read live from the camp.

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
		return TradeBook.arrival(q.by)
	if q.has("after") and not done.has(q.after):
		return "Finish the quest %s first" % QuestDb.find(q.after).get("name", q.after)
	return ""


## The quests you can work at now.
func active_quests(camp: Campaign) -> Array:
	return all_quests().filter(func(q: Dictionary) -> bool: return state(q, camp) == QuestState.ACTIVE)


## (have, need) for one objective.
func objective_progress(q: Dictionary, i: int, camp: Campaign) -> Vector2i:
	var o: Dictionary = q.objectives[i]
	var goal := QuestGoal.of(o.kind)
	var need := goal.need(o)
	return Vector2i(mini(goal.have(o, camp, int(_counts(q)[i])), need), need)


func objective_text(o: Dictionary) -> String:
	return QuestGoal.of(o.kind).text(o)


static func icon_for(o: Dictionary) -> String:
	var goal := QuestGoal.of(str(o.kind))
	return goal.icon() if goal else "dot"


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
	if result.outcome == RaidOutcome.EXTRACTED:
		_count(camp, "extract", {"map": result.map_id}, lines)
		for f in result.freed:
			_count(camp, "rescue", {"captive": f.id}, lines)
	return lines


## Something done at camp that a counted kind tallies (a barter at the Market: BarterGoal).
func count_at_camp(kind: String, camp: Campaign) -> void:
	var lines: Array[String] = []
	_count(camp, kind, {}, lines)


func _count(camp: Campaign, kind: String, event: Dictionary, lines: Array[String]) -> void:
	var goal := QuestGoal.of(kind)
	for q in active_quests(camp):
		var counts := _counts(q)
		for i in q.objectives.size():
			var o: Dictionary = q.objectives[i]
			if o.kind != kind or counts[i] >= goal.need(o) or not goal.matches(o, event):
				continue
			counts[i] += 1
			lines.append("%s: %d of %d" % [q.name, counts[i], goal.need(o)])


## A quest's counts, one an objective. A save from before the quest gained or lost an objective
## is fitted to it, the new ones at nothing.
func _counts(q: Dictionary) -> Array:
	var counts: Array = progress.get(q.id, [])
	var was := counts.size()
	counts.resize(q.objectives.size())
	for i in range(was, counts.size()):
		counts[i] = 0
	progress[q.id] = counts
	return counts


## Items a quest that is active right now still wants: id -> true (starred in grids, and never
## sold off with the valuables).
func wanted(camp: Campaign) -> Dictionary:
	var out := {}
	for q in active_quests(camp):
		for o in q.objectives:
			var item := QuestGoal.of(o.kind).wants(o)
			if item != "":
				out[item] = true
	return out


## The captives an active quest wants brought home: id -> true.
func captives_wanted(camp: Campaign) -> Dictionary:
	var out := {}
	for q in active_quests(camp):
		for o in q.objectives:
			if o.kind == "rescue" and str(o.get("captive", "")) != "":
				out[str(o.captive)] = true
	return out


## The zones of this map that an active quest still wants you to stand in.
func places_to_visit(camp: Campaign, map_id: String) -> Array[String]:
	var out: Array[String] = []
	for q in active_quests(camp):
		for i in q.objectives.size():
			var o: Dictionary = q.objectives[i]
			if o.kind == "visit" and o.map == map_id and objective_progress(q, i, camp).x < 1 and not o.zone in out:
				out.append(o.zone)
	return out


## Takes what each objective asks for (the goods, the ransom) and gives the reward. False if not
## ready.
func claim(quest_id: String, camp: Campaign) -> bool:
	var q := quest(quest_id)
	if q.is_empty() or state(q, camp) != QuestState.READY:
		return false
	for o in q.objectives:
		QuestGoal.of(o.kind).pay(o, camp)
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


## A save made before some of the path's steps existed counts the steps it is already past as done
## (QuestDb.ADDED_STEPS): any later step of the path done, or, for First Light, a raid got out of.
func catch_up(camp: Campaign) -> void:
	for id: String in QuestDb.ADDED_STEPS:
		if done.has(id):
			continue
		var later: Array = QuestDb.PATH.slice(QuestDb.PATH.find(id) + 1)
		if later.any(func(l: String) -> bool: return done.has(l)) or (id == QuestDb.FIRST_STEP and int(camp.stats.extracted) > 0):
			done[id] = true


## Two small contracts each morning: a hunt and an errand, from whoever is here.
func roll_daily(camp: Campaign, dice: Dice) -> void:
	for q in daily:
		progress.erase(q.id)
		done.erase(q.id)
	daily = DailyContracts.roll(camp, dice)


func to_dict() -> Dictionary:
	return {"done": done.duplicate(), "progress": progress.duplicate(true), "daily": daily.duplicate(true), "bounties": bounties.duplicate(true)}


## A save's quests: done ones only if they are a story quest, a day's contract or a bounty.
func load_from(d: Dictionary) -> void:
	done = {}
	for k in SaveRead.dict_at(d, "done"):
		var id := str(k)
		if not QuestDb.find(id).is_empty() or DailyContracts.is_id(id) or Bounties.is_id(id):
			done[id] = true
	progress = {}
	var raw_progress := SaveRead.dict_at(d, "progress")
	for k in raw_progress:
		if raw_progress[k] is Array:
			progress[k] = raw_progress[k].map(func(v: Variant) -> int: return maxi(0, SaveRead.whole(v)))
	daily = []
	for q in SaveRead.array_at(d, "daily"):
		if DailyContracts.is_valid(q):
			daily.append(q)
	bounties = []
	for q in SaveRead.array_at(d, "bounties"):
		if Bounties.is_valid(q):
			bounties.append(q)
