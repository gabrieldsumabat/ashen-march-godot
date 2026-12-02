class_name Talk
extends RefCounted
## Which line of the traders' comes when (PeopleDb, QuestStory). Every line is [mood, words].
##   greeting   who speaks to you today and what they say: whoever has most reason to (a quest of
##              theirs ready to claim, your fall, your wounds, the larder, your talents, the road
##              nearly ready), else one of those here, by the day
##   quest      a quest's lines at a stage: "offer", "nudge" or "done"
##   rumour     a piece of news in its teller's own way of putting it
##   trade      a word as you buy or sell

const SHORT_OF_FOOD := 2.0   # days of food: below this the larder is short


## {"who", "mood", "text"} for today, the same all day.
static func greeting(camp: Campaign) -> Dictionary:
	var said := _reason_to_speak(camp)
	var lines: Array = PeopleDb.person(said[0]).greet.get(said[1], PeopleDb.person(said[0]).greet.morning)
	var line: Array = lines[posmod(hash([camp.day, said[0], said[1]]), lines.size())]
	return {"who": said[0], "mood": line[0], "text": line[1]}


## [who, situation]: the first reason anybody here has to speak, else the morning, by the day.
static func _reason_to_speak(camp: Campaign) -> Array:
	var here: Array = TraderDb.ORDER.filter(func(t: String) -> bool: return camp.trade.is_unlocked(t, camp))
	var healer := "anselm" if "anselm" in here else "maud"
	for id: String in QuestDb.PATH:
		var q := QuestDb.find(id)
		if camp.quests.state(q, camp) == QuestState.READY:
			return [q.by, "ready"]
	for q in camp.quests.all_quests():
		if camp.quests.state(q, camp) == QuestState.READY:
			return [q.by, "ready"]
	if camp.last_outcome == RaidOutcome.DIED:
		return [healer, "fell"]
	if camp.is_hurt():
		return [healer, "hurt"]
	if camp.days_of_food() < SHORT_OF_FOOD:
		return ["maud", "hungry"]
	if camp.progress.points_free() > 0 and "brand" in here:
		return ["brand", "talent"]
	var r := camp.journey.readiness(camp)
	if r.values().filter(func(v: Vector2i) -> bool: return v.x >= v.y).size() >= r.size() - 1:
		return ["maud", "nearly"]
	return [here[posmod(camp.day, here.size())], "morning"]


## A quest's lines at a stage ("offer", "nudge", "done"). The day's contracts and the bounties are
## told by their giver's word for their kind, then their own words.
static func quest(q: Dictionary, stage: String) -> Array:
	var story: Dictionary = QuestStory.STORIES.get(str(q.id), {})
	if story.has(stage):
		return story[stage]
	if stage == "done":
		return PeopleDb.person(q.by).greet.ready
	var out := []
	var kind := "bounty" if q.get("bounty", false) else ("hunt" if str(q.id).ends_with("_hunt") else "errand")
	var word: Variant = QuestStory.DAILY.get(kind, {}).get(q.by)
	if word is Array:
		out.append(word)
	out.append(["plain", str(q.text)])
	return out


## A piece of news as its teller puts it: one of their ways, the same each time for the same news.
static func rumour(entry: Dictionary) -> String:
	var ways: Array = PeopleDb.person(str(entry.teller)).get("rumour", ["%s"])
	return str(ways[posmod(hash(str(entry.text)), ways.size())]) % str(entry.text)


## A word from a trader as you deal: "buy" or "sell", varied by n.
static func trade(trader_id: String, kind: String, n: int) -> Array:
	var lines: Array = PeopleDb.person(trader_id).trade.get(kind, [["plain", ""]])
	return lines[posmod(n, lines.size())]
