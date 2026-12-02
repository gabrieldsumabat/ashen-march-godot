class_name QuestTalk
extends RefCounted
## The traders talking over the camp: a quest told by its giver, claimed with a word of thanks, and
## a trader just come home meeting you.

var screen: CampScreen
var camp: Campaign


func _init(s: CampScreen) -> void:
	screen = s
	camp = s.camp


## A trader talks to you over the camp (Conversation): their lines, then what follows them.
func talk(who: String, said: Array, after: Control = null) -> Conversation:
	return Conversation.open(screen, who, said, after)


## A quest told by its giver: what they ask (or, done, how it went), then its objectives and, when
## it is ready, the Claim button; a quest still waiting on its trader cannot be talked over.
func talk_quest(q: Dictionary) -> void:
	var state := camp.quests.state(q, camp)
	if not camp.trade.is_unlocked(q.by, camp):
		screen.toast(camp.quests.lock_reason(q, camp), Palette.COLD)
		return
	if state == "done":
		talk(q.by, Talk.quest(q, "done"))
		return
	var after := UiKit.vbox(UiSpace.GAP)
	if state == "locked":
		after.add_child(UiKit.label(camp.quests.lock_reason(q, camp), TextSize.COMPACT, Palette.COLD, true))
	else:
		after.add_child(QuestsTab.objectives(q, camp))
		if q.has("teaches"):
			after.add_child(UiKit.label(str(q.teaches), TextSize.SMALL, Palette.COLD, true))
	var begun := state == "active" and camp.quests.objective_progress(q, 0, camp).x > 0
	var said: Array = PeopleDb.person(q.by).greet.ready if state == "ready" else Talk.quest(q, "nudge" if begun else "offer")
	var c := talk(q.by, said, after)
	var row := UiKit.hbox(UiSpace.ROOMY)
	if state == "ready":
		var claim := UiKit.act("Claim", "", Palette.GOLD, TextSize.BODY)
		claim.pressed.connect(func() -> void:
			c.close()
			claim_quest(str(q.id)))
		row.add_child(claim)
	var leave := UiKit.button("I'll see to it" if state == "active" else "Leave it", Palette.BORDER, TextSize.COMPACT)
	leave.pressed.connect(c.close)
	row.add_child(leave)
	after.add_child(row)


## Claims a quest and hears its giver say how it went; a trader it brings home is met after.
func claim_quest(quest_id: String) -> void:
	var q := camp.quests.quest(quest_id)
	if not camp.quests.claim(quest_id, camp):
		return
	Sounds.flat(screen, "coin", -8.0)
	screen.toast("%s: done." % q.name, Palette.GOLD)
	Game.save()
	screen.refresh()
	talk(q.by, Talk.quest(q, "done")).finished.connect(introduce)


## A trader here you have not met yet introduces themself, once.
func introduce() -> void:
	for tid in TraderDb.ORDER:
		if camp.trade.is_unlocked(tid, camp) and not camp.flags.get("met", {}).has(tid):
			if not camp.flags.has("met"):
				camp.flags.met = {}
			camp.flags.met[tid] = true
			Game.save()
			talk(tid, PeopleDb.person(tid).greet.first).finished.connect(introduce)
			return
