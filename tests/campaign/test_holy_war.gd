extends TestCase

const ORDER := FactionDb.THE_ORDER
const SULTAN := FactionDb.MAMLUKS


## A war in which you have done a side's quests up to (not including) the one at this place.
func _war_at(side: String, index: int) -> HolyWar:
	var w := HolyWar.new()
	w.setup(Dice.new(3))
	for i in index:
		w.take(side)
		w.hand_in(side)
	return w


func when_the_war_begins_then_both_sides_deal_with_you() -> void:
	var w := HolyWar.new()
	w.setup(Dice.new(1))
	for side: String in HolyWar.SIDES:
		expect_eq(w.stance(side), HolyWar.OPEN)
		expect(w.deals(side))
		expect_eq(w.quest(side).id, WarQuests.at(side, 0).id, "its man offers the first of its chain")
	expect(w.hiding_place in HolyWar.HIDING_PLACES, "the casket was hidden somewhere before you came")


func when_a_first_quest_is_done_for_each_side_then_neither_turns_on_you() -> void:
	var w := HolyWar.new()
	for side: String in HolyWar.SIDES:
		expect(w.take(side))
		w.hand_in(side)
	expect_eq(w.side, "", "a gift chooses nothing")
	expect_eq(w.stance(ORDER), HolyWar.OPEN)
	expect_eq(w.stance(SULTAN), HolyWar.OPEN)


func when_the_kill_quest_is_taken_then_the_other_side_is_your_enemy_before_a_blow_is_struck() -> void:
	var w := _war_at(ORDER, WarQuests.KILL_QUEST)
	expect(w.chooses(ORDER), "its popup has to say what taking it costs")
	w.take(ORDER)
	expect_eq(w.side, ORDER)
	expect_eq(w.stance(ORDER), HolyWar.YOURS)
	expect_eq(w.stance(SULTAN), HolyWar.ENEMY)
	expect(not w.deals(SULTAN), "and its trader is closed to you")
	expect(w.quest(SULTAN).is_empty())
	expect(not w.take(SULTAN))


func when_a_side_is_chosen_then_it_stays_chosen() -> void:
	var w := _war_at(SULTAN, WarQuests.KILL_QUEST)
	w.take(SULTAN)
	w.hand_in(SULTAN)
	expect_eq(w.stance(ORDER), HolyWar.ENEMY, "handing the kill quest in mends nothing")
	expect(not w.chooses(SULTAN), "nothing is left to choose")


func when_a_side_is_struck_before_choosing_then_it_turns_and_anselm_mends_it_once() -> void:
	var w := HolyWar.new()
	w.struck(ORDER)
	expect_eq(w.stance(ORDER), HolyWar.ENEMY)
	expect(w.can_mend(ORDER))
	expect(w.mend(ORDER))
	expect_eq(w.stance(ORDER), HolyWar.OPEN)
	w.struck(ORDER)
	expect(not w.can_mend(ORDER), "a second brawl is not mended")
	expect(not w.mend(ORDER))


func when_a_side_is_your_enemy_by_its_kill_quest_then_no_blood_price_mends_it() -> void:
	var w := _war_at(ORDER, WarQuests.KILL_QUEST)
	w.take(ORDER)
	expect(not w.can_mend(SULTAN))


func when_men_of_the_other_side_fall_then_the_kill_quest_counts_them() -> void:
	var w := _war_at(ORDER, WarQuests.KILL_QUEST)
	w.take(ORDER)
	var kill: Dictionary = w.quest(ORDER).objectives[0]
	for i in 3:
		w.killed(SULTAN)
	w.killed(ORDER)
	w.killed(FactionDb.BANDITS)
	expect_eq(w.progress(ORDER, kill, {}, {}, 0), [3, 4] as Array[int])
	expect(not w.ready(ORDER, {}, {}, 0))
	w.killed(SULTAN)
	expect(w.ready(ORDER, {}, {}, 0))


func when_kills_come_before_the_quest_is_taken_then_they_do_not_count() -> void:
	var w := _war_at(ORDER, WarQuests.KILL_QUEST)
	w.killed(SULTAN)
	w.take(ORDER)
	expect_eq(w.progress(ORDER, w.quest(ORDER).objectives[0], {}, {}, 0)[0], 0)


func when_food_is_asked_for_then_the_portions_in_your_pack_are_counted() -> void:
	var w := HolyWar.new()
	w.take(ORDER)
	expect(not w.ready(ORDER, {}, {}, 5))
	expect(w.ready(ORDER, {}, {}, 6))
	expect_eq(w.takes(ORDER), {"food": 6})


func when_a_thing_must_be_found_then_only_what_was_found_this_raid_counts() -> void:
	var w := _war_at(ORDER, 2)
	w.take(ORDER)
	expect(not w.ready(ORDER, {"emir_standard": 1}, {}, 0), "one brought up from the cellar is not found")
	expect(w.ready(ORDER, {"emir_standard": 1}, {"emir_standard": 1}, 0))


func when_the_store_tent_burns_then_the_fire_quest_is_done() -> void:
	var w := _war_at(ORDER, 3)
	w.take(ORDER)
	expect(not w.ready(ORDER, {}, {}, 0))
	w.burned("somewhere_else")
	expect(not w.ready(ORDER, {}, {}, 0))
	w.burned("sultan_stores")
	expect(w.ready(ORDER, {}, {}, 0))


func when_the_named_man_falls_then_his_quest_is_done() -> void:
	var w := _war_at(SULTAN, 4)
	w.take(SULTAN)
	w.killed(ORDER)
	expect(not w.ready(SULTAN, {}, {}, 0), "any brother is not the marshal")
	w.killed(ORDER, "order_marshal")
	expect(w.ready(SULTAN, {}, {}, 0))


func when_a_quest_is_handed_in_then_its_man_pays_and_has_the_next() -> void:
	var w := HolyWar.new()
	w.take(ORDER)
	var got := w.hand_in(ORDER)
	expect_eq(got.gives, WarQuests.at(ORDER, 0).gives)
	expect(not got.casket)
	expect_eq(w.quest(ORDER).id, WarQuests.at(ORDER, 1).id)
	expect(not w.has_taken(ORDER), "the next has to be taken from him too")


func when_the_casket_quest_is_not_in_your_hand_then_the_casket_is_nowhere() -> void:
	var w := _war_at(ORDER, WarQuests.CASKET_QUEST)
	expect(not w.casket_sought())
	w.take(ORDER)
	expect(w.casket_sought())


func when_the_casket_is_handed_in_then_the_other_side_comes_once() -> void:
	var w := _war_at(SULTAN, WarQuests.CASKET_QUEST)
	w.take(SULTAN)
	expect(not w.assault_due())
	expect(w.hand_in(SULTAN).casket)
	expect_eq(w.casket_with, SULTAN)
	expect(not w.casket_sought(), "it is in the Emir's hands")
	expect(w.assault_due())
	w.assault_over()
	expect(not w.assault_due())


func when_you_fall_in_the_assault_then_it_does_not_come_again() -> void:
	var w := _war_at(ORDER, WarQuests.CASKET_QUEST)
	w.take(ORDER)
	w.hand_in(ORDER)
	w.after_raid()
	expect(not w.assault_due(), "fought once, whether you saw its end or not")
	expect(w.owes_gear(), "and the Preceptor still pays what he owes")


func when_the_raid_of_the_assault_is_over_then_the_other_side_is_gone() -> void:
	var w := _war_at(ORDER, WarQuests.CASKET_QUEST)
	w.take(ORDER)
	w.hand_in(ORDER)
	w.assault_over()
	var news := w.after_raid()
	expect_eq(w.stance(SULTAN), HolyWar.GONE)
	expect_eq(w.here(), [ORDER] as Array[String], "your side waits for you")
	expect_eq(news.size(), 1)
	expect(w.after_raid().is_empty(), "and it stays, raid after raid")
	expect_eq(w.here(), [ORDER] as Array[String])


func when_the_assault_is_beaten_then_your_side_gives_its_kit_once() -> void:
	var w := _war_at(SULTAN, WarQuests.CASKET_QUEST)
	w.take(SULTAN)
	w.hand_in(SULTAN)
	expect(not w.owes_gear(), "not before the fight")
	w.assault_over()
	expect(w.owes_gear())
	expect_eq(w.give_gear(), WarQuests.GEAR[SULTAN])
	expect(not w.owes_gear())


func when_the_other_side_has_gone_then_your_side_offers_to_go_up_against_the_castle() -> void:
	var w := _war_at(ORDER, WarQuests.CASKET_QUEST)
	w.take(ORDER)
	w.hand_in(ORDER)
	w.assault_over()
	w.give_gear()
	expect(not w.castle_offered(), "not in the raid of the assault")
	w.after_raid()
	expect(w.castle_offered())
	for i in 5:
		w.after_raid()
	expect(w.castle_offered(), "it waits on you for as long as you like")
	expect(w.agree_to_castle())
	expect(w.marching_on_castle())
	expect(w.at_war_with_duke(ORDER), "the Duke's men and your side are enemies from then")
	expect(not w.at_war_with_duke(SULTAN))


func when_the_castle_has_been_raided_then_your_side_goes_and_the_war_is_over() -> void:
	var w := _war_at(ORDER, WarQuests.CASKET_QUEST)
	w.take(ORDER)
	w.hand_in(ORDER)
	w.assault_over()
	w.give_gear()
	w.after_raid()
	expect(not w.over())
	w.agree_to_castle()
	w.after_raid()
	expect(w.over(), "however the raid went")
	expect(not w.marching_on_castle())
	expect(not w.agree_to_castle(), "it is one raid's help")


func when_the_war_is_saved_and_loaded_then_it_is_where_you_left_it() -> void:
	var w := _war_at(ORDER, 2)
	w.take(ORDER)
	w.killed(SULTAN)
	var back := HolyWar.new()
	back.load_from(JSON.parse_string(JSON.stringify(w.to_dict())))
	expect_eq(back.to_dict(), w.to_dict())
	expect_eq(back.stance(SULTAN), HolyWar.ENEMY)
	expect_eq(back.quest(ORDER).id, w.quest(ORDER).id)
	expect(back.has_taken(ORDER))


func when_a_save_is_nonsense_then_the_war_begins_anew_and_whole() -> void:
	var w := HolyWar.new()
	w.load_from({"side": "wolves", "next": {"order": 99, "mamluks": "x"}, "gone": ["order", "order", "nobody"], "castle": 7, "hiding_place": "the moon"})
	expect_eq(w.side, "")
	expect_eq(int(w.next[ORDER]), WarQuests.chain(ORDER).size(), "past the end is the end")
	expect_eq(w.gone, [ORDER] as Array[String])
	expect_eq(w.castle, "")
	expect(w.hiding_place in HolyWar.HIDING_PLACES)
