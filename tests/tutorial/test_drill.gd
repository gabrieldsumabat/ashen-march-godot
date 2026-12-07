extends TestCase
## The training ring's lessons (Drill): one at a time, in order, each passed by its own deed.


func _pass(d: Drill) -> void:
	var l := d.lesson()
	for i in int(l.times):
		d.did(str(l.deed))


func when_the_drill_begins_then_the_first_lesson_is_to_look_about() -> void:
	var d := Drill.new()
	expect_eq(str(d.lesson().id), "look")
	expect_false(d.finished())


func when_the_lessons_deed_is_done_often_enough_then_the_next_lesson_comes() -> void:
	var d := Drill.new()
	d.skip_to("dodge")
	expect(d.did(Drill.DODGED), "the first dodge is counted")
	expect_eq(str(d.lesson().id), "dodge", "one dodge of two is not enough")
	d.did(Drill.DODGED)
	expect_eq(str(d.lesson().id), "strike")
	expect_eq(d.count, 0, "the next lesson starts from nothing")


func when_another_lessons_deed_is_done_then_nothing_is_counted() -> void:
	var d := Drill.new()
	expect_false(d.did(Drill.JUMPED))
	expect_eq(str(d.lesson().id), "look")
	expect_eq(d.count, 0)


func when_a_blow_is_parried_in_the_guard_lesson_then_it_counts_as_stopped() -> void:
	var d := Drill.new()
	d.skip_to("guard")
	expect(d.did(Drill.PARRIED))
	expect_eq(d.count, 1)


func when_a_blow_is_only_blocked_in_the_parry_lesson_then_it_does_not_count() -> void:
	var d := Drill.new()
	d.skip_to("parry")
	expect_false(d.did(Drill.BLOCKED))


func when_the_point_lands_in_the_light_blow_lesson_then_it_counts_as_a_light_blow() -> void:
	var d := Drill.new()
	d.skip_to("strike")
	expect(d.did(Drill.THRUST))


func when_a_heavy_lands_in_the_light_blow_lesson_then_it_does_not_count() -> void:
	var d := Drill.new()
	d.skip_to("strike")
	expect_false(d.did(Drill.HEAVY))


func when_every_lesson_is_passed_then_the_drill_is_finished() -> void:
	var d := Drill.new()
	for i in Drill.LESSONS.size():
		_pass(d)
	expect(d.finished())
	expect(d.lesson().is_empty())
	expect_false(d.did(Drill.LOOKED), "nothing is counted after the last lesson")
	expect_eq(d.spar(), Drill.REST, "the sparring man rests once it is over")


func when_a_lesson_is_not_passed_in_time_then_the_captain_waves_it_on() -> void:
	var d := Drill.new()
	expect_false(d.wait(Drill.PATIENCE - 1.0))
	expect(d.wait(1.5))
	expect_eq(str(d.lesson().id), "walk")
	expect_false(d.wait(1.0), "the next lesson has its own time")


func when_a_lesson_is_passed_then_the_wait_begins_again() -> void:
	var d := Drill.new()
	d.wait(Drill.PATIENCE - 1.0)
	d.did(Drill.LOOKED)
	expect_false(d.wait(2.0))


func when_the_lessons_are_read_then_each_has_words_a_task_a_deed_and_a_sparring_way() -> void:
	var ids := {}
	for l: Dictionary in Drill.LESSONS:
		expect(str(l.says) != "" and str(l.task) != "", "%s has words" % l.id)
		expect(int(l.times) >= 1, "%s is passed by doing something" % l.id)
		expect_has([Drill.REST, Drill.TARGET, Drill.GUARDS, Drill.LIGHT, Drill.RED], l.spar, str(l.id))
		expect_false(ids.has(l.id), "%s is one lesson" % l.id)
		ids[l.id] = true


func when_a_lesson_wants_blows_landed_or_stopped_then_the_sparring_man_is_there_for_it() -> void:
	var needs := {Drill.STRUCK: Drill.TARGET, Drill.HEAVY: Drill.TARGET, Drill.THRUST: Drill.TARGET,
		Drill.BLOCKED: Drill.LIGHT, Drill.PARRIED: Drill.LIGHT, Drill.EVADED: Drill.RED}
	for l: Dictionary in Drill.LESSONS:
		if needs.has(l.deed):
			expect_eq(str(l.spar), str(needs[l.deed]), str(l.id))


func when_a_task_names_an_action_then_the_player_can_bind_it() -> void:
	var bound := {}
	for b in GameSettings.BINDINGS:
		bound[b[0]] = true
	for l: Dictionary in Drill.LESSONS:
		for action in Drill.actions_in(str(l.task)):
			expect(bound.has(action), "%s names %s" % [l.id, action])


func when_a_task_is_worded_then_its_actions_are_said_as_the_players_keys() -> void:
	var said := Drill.worded("Hold {guard} and press {attack}. Keep {attack} held.", {"guard": "Right mouse", "attack": "Left mouse"})
	expect_eq(said, "Hold [Right mouse] and press [Left mouse]. Keep [Left mouse] held.")


func when_a_task_names_an_action_twice_then_it_is_listed_once() -> void:
	expect_eq(Drill.actions_in("{guard} then {attack}, and {attack} again"), ["guard", "attack"] as Array[String])
