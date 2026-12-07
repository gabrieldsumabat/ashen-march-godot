extends TestCase


func when_no_guest_has_said_it_is_ready_then_all_of_them_are_still_loading() -> void:
	expect_eq(PartyReady.still_loading([1, 2], {}), [1, 2])


func when_a_guest_has_said_it_is_ready_then_only_the_others_are_still_loading() -> void:
	expect_eq(PartyReady.still_loading([1, 2, 3], {2: true}), [1, 3])


func when_you_go_up_alone_then_the_raid_may_begin_at_once() -> void:
	expect(PartyReady.host_may_begin([], {}, 0.0))


func when_a_guest_is_still_building_then_the_host_waits_for_it() -> void:
	expect_false(PartyReady.host_may_begin([1, 2], {1: true}, 5.0))


func when_every_guest_is_ready_then_the_host_begins() -> void:
	expect(PartyReady.host_may_begin([1, 2], {1: true, 2: true}, 5.0))


func when_a_guest_takes_too_long_then_the_host_begins_without_it() -> void:
	expect(PartyReady.host_may_begin([1, 2], {1: true}, PartyReady.HOST_WAITS))


func when_a_guest_leaves_while_the_host_waits_then_it_is_waited_for_no_longer() -> void:
	expect(PartyReady.host_may_begin([1], {1: true}, 5.0), "the one who left is no longer among the guests")


func when_the_host_has_not_given_the_word_then_a_guest_waits() -> void:
	expect_false(PartyReady.guest_may_begin(false, true, 10.0))


func when_the_host_gives_the_word_then_a_guest_begins() -> void:
	expect(PartyReady.guest_may_begin(true, true, 10.0))


func when_the_host_is_gone_or_silent_too_long_then_a_guest_begins_anyway() -> void:
	expect(PartyReady.guest_may_begin(false, false, 1.0))
	expect(PartyReady.guest_may_begin(false, true, PartyReady.GUEST_WAITS))
