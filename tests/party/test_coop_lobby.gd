extends TestCase


func _kinds(out: Array[Dictionary]) -> Array:
	return out.map(func(m: Dictionary) -> String: return m.kind)


func when_a_guest_says_hello_then_they_are_welcomed_and_everyone_hears_the_roster() -> void:
	var lobby := CoopLobby.new("Hal")
	var out := lobby.on_hello(7, "Wat")
	expect_eq(_kinds(out), ["welcome", "roster"])
	expect_eq(out[0].to, 7)
	expect_eq(out[1].to, 0)
	expect_eq(lobby.member_of(7), out[0].p.member)
	expect_eq(lobby.party.size(), 2)
	expect_eq(lobby.guest_names(), PackedStringArray(["Wat"]))


func when_the_party_is_full_then_a_fifth_is_refused() -> void:
	var lobby := CoopLobby.new("Hal")
	for p in [2, 3, 4]:
		lobby.on_hello(p, "Guest %d" % p)
	var out := lobby.on_hello(5, "Late")
	expect_eq(_kinds(out), ["refused"])
	expect_eq(lobby.member_of(5), -1)


func when_the_same_peer_says_hello_twice_then_nothing_more_happens() -> void:
	var lobby := CoopLobby.new("Hal")
	lobby.on_hello(7, "Wat")
	expect(lobby.on_hello(7, "Wat").is_empty())
	expect_eq(lobby.party.size(), 2)


func when_a_guest_joins_mid_raid_then_they_drop_in_at_the_host_s_way_in() -> void:
	var lobby := CoopLobby.new("Hal")
	lobby.party.start_raid("dunmere", "south_ford")
	var member: int = lobby.on_hello(7, "Wat")[0].p.member
	var m := lobby.party.member(member)
	expect(m.dropped_in)
	expect_eq(m.start_id, "south_ford")
	expect(lobby.roster().members[1].up)


func when_a_guest_drops_mid_raid_then_they_have_left_and_the_rest_hear_it() -> void:
	var lobby := CoopLobby.new("Hal")
	var member: int = lobby.on_hello(7, "Wat")[0].p.member
	lobby.party.start_raid("dunmere", "south_ford")
	var out := lobby.on_left(7)
	expect_eq(_kinds(out), ["gone", "roster"])
	expect_eq(out[0].p.member, member)
	expect_eq(lobby.party.size(), 1)
	expect_eq(lobby.peer_of(member), 0)


func when_someone_unknown_leaves_then_nothing_happens() -> void:
	expect(CoopLobby.new("Hal").on_left(99).is_empty())
