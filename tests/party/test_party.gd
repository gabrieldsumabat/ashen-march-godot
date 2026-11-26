extends TestCase


func when_a_session_starts_then_the_host_is_alone() -> void:
	var p := Party.solo("Gabe")
	expect_eq(p.size(), 1)
	expect(p.host().is_host)


func when_friends_join_at_camp_then_they_wait_to_go_up_together() -> void:
	var p := Party.solo("Host")
	var id := p.join("Wulf")
	expect(id >= 0)
	expect_false(p.member(id).in_raid)
	p.start_raid("dunmere", "south_ford")
	expect(p.member(id).in_raid)


func when_a_friend_drops_in_mid_raid_then_they_come_in_where_the_host_did() -> void:
	var p := Party.solo("Host")
	p.start_raid("dunmere", "mill_road")
	var id := p.join("Edric")
	var m := p.member(id)
	expect(m.in_raid)
	expect(m.dropped_in)
	expect_eq(m.start_id, "mill_road")


func when_four_are_in_the_party_then_a_fifth_cannot_join() -> void:
	var p := Party.solo("Host")
	for n in ["A", "B", "C"]:
		p.join(n)
	expect_eq(p.join("E"), -1)
	expect_eq(p.why_not_join(), "The party is full")


func when_a_guest_leaves_mid_raid_then_they_are_marked_left() -> void:
	var p := Party.solo("Host")
	var id := p.join("Wulf")
	p.start_raid("dunmere", "south_ford")
	var m := p.member(id)
	p.leave(id)
	expect_eq(m.outcome, "left")
	expect_eq(p.size(), 1)


func when_the_host_quits_then_every_guest_still_up_is_left() -> void:
	var p := Party.solo("Host")
	var guest := p.member(p.join("Wulf"))
	p.start_raid("dunmere", "south_ford")
	p.leave(p.host().id)
	expect_eq(guest.outcome, "left")
	expect_eq(p.size(), 0)


# The host's machine keeps running the world for guests still up after the host gets out.
func when_the_host_extracts_then_the_raid_goes_on_for_the_guests() -> void:
	var p := Party.solo("Host")
	var gid := p.join("Wulf")
	p.start_raid("dunmere", "south_ford")
	p.mark_out(p.host().id, "extracted")
	expect_false(p.everyone_out())
	p.mark_out(gid, "died")
	expect(p.everyone_out())


func when_marked_out_twice_then_the_first_outcome_stands() -> void:
	var p := Party.solo("Host")
	p.start_raid("dunmere", "south_ford")
	p.mark_out(0, "extracted")
	p.mark_out(0, "died")
	expect_eq(p.host().outcome, "extracted")


func when_more_players_are_in_the_party_then_it_is_harder() -> void:
	var p := Party.solo("Host")
	expect_near(p.difficulty(), 1.0, 0.0001)
	p.join("Wulf")
	expect(p.difficulty() > 1.0)


func when_a_name_has_markup_then_it_is_stripped() -> void:
	var p := Party.solo("<b>Host</b>")
	expect_eq(p.host().name, "bHostb")
	expect_eq(PartyWire.clean_name("   "), "Stranger")
