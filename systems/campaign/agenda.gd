class_name CampAgenda
extends RefCounted
## What there is to do at the camp, gathered from everywhere so the camp can say it in one place:
## what you can do right now, what you are nearly able to do (and what is missing), and what to
## bring back from the ruins: every thing a quest, the cart or a work still wants, and the quests'
## errands up there.
##   ready:  {"kind": "claim", "cart", "work", "talent" or "tend", "id", "text"}
##   nearly: {"kind": "cart" or "work", "id", "text", "missing": {item id: n}}
##   bring:  {"item": id, "have", "need", "for": [what wants it], "found": only found in a raid}
##           or {"errand": what to do up there, "icon", "have", "need", "for": [the quest]}

const NEARLY := 2   # this many things short, or fewer: nearly ready


## The guided path's current step: the first of QuestDb.PATH not done and open to you, or, if every
## step left is locked, the first of them and why: {"quest", "state", "why"}. Empty when the path is
## walked to its end.
static func next_step(camp: Campaign) -> Dictionary:
	var waiting := {}
	for id: String in QuestDb.PATH:
		var q := QuestDb.find(id)
		var state := camp.quests.state(q, camp)
		if state == QuestState.DONE:
			continue
		if state != QuestState.LOCKED:
			return {"quest": q, "state": state, "why": ""}
		if waiting.is_empty():
			waiting = {"quest": q, "state": state, "why": camp.quests.lock_reason(q, camp)}
	return waiting


## What you can do right now, each a single act: quests to claim first.
static func ready_now(camp: Campaign) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for q in camp.quests.all_quests():
		if camp.quests.state(q, camp) == QuestState.READY:
			out.append({"kind": "claim", "id": str(q.id), "text": "Claim: %s" % q.name})
	if camp.journey.why_not_build(camp) == "":
		out.append({"kind": "cart", "id": str(camp.journey.cart_stage), "text": "Build the cart's %s" % _stage_name(camp)})
	for m in CampWorks.ORDER:
		if not camp.works.next_level(m).is_empty() and camp.works.missing(m, camp).is_empty():
			out.append({"kind": "work", "id": m, "text": CampWorks.build_to(m, camp.works.level(m) + 1)})
	var points := camp.progress.points_free()
	if points > 0:
		out.append({"kind": "talent", "id": "", "text": "Spend a talent point" if points == 1 else "Spend %d talent points" % points})
	if camp.is_hurt() and camp.coin >= camp.tending_cost():
		out.append({"kind": "tend", "id": "", "text": "Have %s tend your wounds for %d silver" % [TraderDb.get_trader(camp.tender()).name, camp.tending_cost()]})
	return out


## What you could build with a little more: the cart's next stage and works' next levels short of
## NEARLY things or fewer.
static func nearly(camp: Campaign) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var stage := camp.journey.next_stage()
	if not stage.is_empty():
		var short := _short(stage.need, camp)
		if _count(short) in range(1, NEARLY + 1):
			out.append({"kind": "cart", "id": str(camp.journey.cart_stage), "text": "The cart's %s" % _stage_name(camp), "missing": short})
	for m in CampWorks.ORDER:
		if camp.works.next_level(m).is_empty():
			continue
		var miss := camp.works.missing(m, camp)
		if _count(miss) in range(1, NEARLY + 1):
			out.append({"kind": "work", "id": m, "text": CampWorks.build_to(m, camp.works.level(m) + 1), "missing": miss})
	return out


## What to bring back from the ruins, and what to do up there: active quests' wants and errands
## first, then the cart's next stage and the works' next levels. An item wanted by several is one
## line, its needs added up, unless a quest wants it found in a raid.
static func to_bring_back(camp: Campaign) -> Array[Dictionary]:
	var items := {}
	var errands: Array[Dictionary] = []
	for q in camp.quests.all_quests():
		if camp.quests.state(q, camp) != QuestState.ACTIVE:
			continue
		for i in q.objectives.size():
			var o: Dictionary = q.objectives[i]
			var p := camp.quests.objective_progress(q, i, camp)
			if p.x >= p.y:
				continue
			var item := QuestGoal.of(o.kind).wants(o)
			if item != "":
				var found: bool = o.get("found", false)
				_want(items, item + ("@found" if found else ""), item, p.x, p.y, q.name, found)
			elif QuestGoal.of(o.kind).counted():
				errands.append({"errand": camp.quests.objective_text(o), "icon": QuestLog.icon_for(o), "have": p.x, "need": p.y, "for": [q.name]})
	var stage := camp.journey.next_stage()
	if not stage.is_empty():
		for id in stage.need:
			_want(items, id, id, camp.stash.count(id), int(stage.need[id]), "the cart's %s" % _stage_name(camp), false)
	for m in CampWorks.ORDER:
		var left := camp.works.still_needs(m)
		for id in left:
			_want(items, id, id, camp.stash.count(id), int(left[id]), CampWorks.MODULES[m].name, false)
	var out: Array[Dictionary] = []
	out.append_array(errands)
	for key in items:
		var e: Dictionary = items[key]
		if int(e.have) < int(e.need):
			out.append(e)
	return out


## Adds what one thing wants of an item: its needs are added up, and the stash is counted once.
static func _want(items: Dictionary, key: String, item: String, have: int, need: int, wanted_by: String, found: bool) -> void:
	if not items.has(key):
		items[key] = {"item": item, "have": have, "need": 0, "for": [], "found": found, "where": LootTables.found_at(item)}
	items[key].need = int(items[key].need) + need
	(items[key]["for"] as Array).append(wanted_by)


static func _short(need: Dictionary, camp: Campaign) -> Dictionary:
	var out := {}
	for id in need:
		var short := int(need[id]) - camp.stash.count(id)
		if short > 0:
			out[id] = short
	return out


static func _count(missing: Dictionary) -> int:
	var n := 0
	for id in missing:
		n += int(missing[id])
	return n


static func _stage_name(camp: Campaign) -> String:
	return str(camp.journey.next_stage().get("name", "")).to_lower()
