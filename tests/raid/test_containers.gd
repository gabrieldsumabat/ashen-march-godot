extends TestCase

const NOBODY := {"coin": 0, "keys": [], "heavy": false}


func _raid() -> RaidState:
	return RaidSetup.create({"map_id": "dunmere", "seed": 4, "start_id": "south_ford"})


func when_one_member_is_searching_then_another_cannot_open_it() -> void:
	var r := _raid()
	expect(r.open_container("c2_sack", 0, NOBODY).ok)
	expect_false(r.open_container("c2_sack", 1, NOBODY).ok)


func when_the_searcher_releases_it_then_another_can_open_it() -> void:
	var r := _raid()
	r.open_container("c2_sack", 0, NOBODY)
	r.release_container("c2_sack", 0)
	expect(r.open_container("c2_sack", 1, NOBODY).ok)


func when_a_searcher_leaves_the_raid_then_whatever_they_held_is_free_for_the_rest() -> void:
	var r := _raid()
	r.open_container("c2_sack", 1, NOBODY)
	expect(r.open_container("hall_sack", 0, NOBODY).ok, "another holds the hall sack")
	expect_eq(r.release_all(1), ["c2_sack"] as Array[String], "what the one who left had in hand")
	expect(r.open_container("c2_sack", 2, NOBODY).ok, "the sack free again")
	expect_eq(r.container("hall_sack").claimed_by, 0, "another's claim untouched")


func when_locked_and_no_key_is_carried_then_it_will_not_open() -> void:
	var res := _raid().open_container("strongroom_coffer", 0, NOBODY)
	expect_false(res.ok)
	expect(str(res.reason).contains("Reeve's Key"))


func when_word_comes_that_a_key_turned_then_every_lock_of_it_here_opens() -> void:
	var r := _raid()
	var opened := r.turn_key("reeve_key")
	expect(opened.has("strongroom_coffer"), "the coffer it fits: %s" % str(opened))
	expect(r.open_container("strongroom_coffer", 1, NOBODY).ok, "open to a member with no key")
	expect(r.turned.has("reeve_key"), "and the key known to be in its lock")


func when_the_key_opens_a_lock_then_it_stays_open_for_everyone() -> void:
	var r := _raid()
	expect(r.open_container("strongroom_coffer", 0, {"coin": 0, "keys": ["reeve_key"], "heavy": false}).ok)
	r.release_container("strongroom_coffer", 0)
	expect(r.open_container("strongroom_coffer", 1, NOBODY).ok)


func when_someone_dies_then_a_body_can_be_searched_for_what_they_carried() -> void:
	var r := _raid()
	var body_id := r.add_body(Vector2(3, 3), [Item.make("falchion"), Item.make("coin", 12)], "Marauder")
	var res := r.open_container(body_id, 0, NOBODY)
	expect(res.ok)
	expect_eq((res.grid as ItemGrid).count("coin"), 12)


func when_a_captive_is_freed_twice_then_only_the_first_counts() -> void:
	var r := _raid()
	expect(r.free_captive("osric", 0))
	expect_false(r.free_captive("osric", 1))
	expect_eq(r.ledger(0).freed.size(), 1)


func when_a_member_dies_then_freed_captives_do_not_come_home() -> void:
	var r := _raid()
	r.free_captive("osric", 0)
	expect(r.result_for(0, RaidOutcome.DIED).freed.is_empty())
	expect_eq(r.result_for(0, RaidOutcome.EXTRACTED, "old_road").freed[0].id, "osric")


func when_a_zone_is_entered_again_then_it_is_recorded_once() -> void:
	var r := _raid()
	expect(r.record_visit(0, "smithy"))
	expect_false(r.record_visit(0, "smithy"))
	expect_eq(r.ledger(0).visited, ["smithy"])


func when_a_body_or_a_sack_is_searched_then_it_is_by_hand_and_a_chest_has_a_lid() -> void:
	for k in ["body", "courier", "remains", "sack"]:
		expect(RaidContainer.make("x", k, Vector2.ZERO).by_hand(), k)
	for k in ["chest", "coffer", "armoury"]:
		expect_false(RaidContainer.make("x", k, Vector2.ZERO).by_hand(), k)


func when_a_key_opens_a_lock_then_it_stays_in_the_lock() -> void:
	var r := _raid()
	var res := r.open_container("strongroom_coffer", 0, {"coin": 0, "keys": ["reeve_key"], "heavy": false})
	expect_eq(res.used_key, "reeve_key")
	r.release_container("strongroom_coffer", 0)
	expect_eq(r.open_container("strongroom_coffer", 0, NOBODY).used_key, "")


func when_a_key_turns_in_one_lock_then_every_lock_of_it_here_opens() -> void:
	var r := _raid()
	r.containers["test_box"] = RaidContainer.make("test_box", "chest", Vector2.ZERO, "reeve_key")
	r.open_container("strongroom_coffer", 0, {"coin": 0, "keys": ["reeve_key"], "heavy": false})
	expect_false(r.container("test_box").is_locked())
	expect_eq(r.open_container("test_box", 1, NOBODY).used_key, "")


func when_a_quest_item_is_spent_then_its_chest_no_longer_holds_it() -> void:
	expect_eq(_raid().container("strongroom_coffer").grid.count("company_colours"), 1)
	var r := RaidSetup.create({"map_id": "dunmere", "seed": 4, "start_id": "south_ford", "spent": {"company_colours": true}})
	expect_eq(r.container("strongroom_coffer").grid.count("company_colours"), 0)


func when_a_body_is_given_more_than_its_grid_holds_then_the_grid_is_made_deeper() -> void:
	var r := _raid()
	var carried: Array[Item] = []
	for i in 30:
		carried.append(Item.make("silver_ring"))
	var body := r.container(r.add_body(Vector2.ZERO, carried, "Levy"))
	expect_eq(body.grid.items().size(), 30, "nothing he carried is lost")
	expect(body.grid.height > RaidContainer.SIZES.body.y, "%d rows" % body.grid.height)


func when_a_body_is_given_no_more_than_a_mans_pockets_hold_then_its_grid_is_as_it_was() -> void:
	var r := _raid()
	var pockets: Array[Item] = [Item.make("bread"), Item.make("silver_ring")]
	expect_eq(r.container(r.add_body(Vector2.ZERO, pockets, "Levy")).grid.height, RaidContainer.SIZES.body.y)


func when_a_container_is_given_more_than_it_can_ever_hold_then_what_does_not_fit_comes_back() -> void:
	var c := RaidContainer.make("t", "body", Vector2.ZERO)
	var heap: Array[Item] = []
	for i in c.grid.width * RaidContainer.DEEPEST + 4:
		heap.append(Item.make("silver_ring"))
	expect_eq(c.hold(heap).size(), 4)
	expect_eq(c.grid.height, RaidContainer.DEEPEST)
