extends TestCase
## Which parties stand in the world as men (BodyRange): those near a player, and those near a party
## they could fight, so every fight is fought in 3D; the rest the director walks alone.

const YOU: Array[Vector2] = [Vector2.ZERO]


func _band(faction: String, at: Vector2, band_no := -1) -> Warband:
	var b := Warband.of(faction, ["levy", "levy"])
	b.pos = at
	b.band_no = band_no
	return b


func _alone(b: Warband) -> Array[Warband]:
	var out: Array[Warband] = [b]
	return out


func when_a_party_comes_within_reach_of_a_player_then_it_gets_its_bodies() -> void:
	var b := _band(FactionDb.HOST, Vector2(BodyRange.GAIN - 1.0, 0.0))
	expect(BodyRange.wants_bodies(b, false, YOU, _alone(b)))


func when_a_party_is_far_from_every_player_and_every_foe_then_it_has_no_bodies() -> void:
	var b := _band(FactionDb.HOST, Vector2(BodyRange.GAIN + BodyRange.KEEP_MORE + 50.0, 0.0))
	expect_false(BodyRange.wants_bodies(b, true, YOU, _alone(b)))


func when_a_party_with_bodies_stands_between_the_two_ranges_then_it_keeps_them() -> void:
	var b := _band(FactionDb.HOST, Vector2(BodyRange.GAIN + BodyRange.KEEP_MORE / 2.0, 0.0))
	expect(BodyRange.wants_bodies(b, true, YOU, _alone(b)), "kept")
	expect_false(BodyRange.wants_bodies(b, false, YOU, _alone(b)), "not gained")


func when_any_player_of_several_is_near_then_the_party_gets_its_bodies() -> void:
	var b := _band(FactionDb.HOST, Vector2(500.0, 0.0))
	var players: Array[Vector2] = [Vector2.ZERO, Vector2(450.0, 0.0)]
	expect(BodyRange.wants_bodies(b, false, players, _alone(b)))


func when_two_hostile_parties_meet_far_from_everyone_then_both_get_bodies_to_fight() -> void:
	var a := _band(FactionDb.HOST, Vector2(600.0, 0.0))
	var b := _band(FactionDb.BANDITS, Vector2(600.0 + BodyRange.FOE_GAIN - 1.0, 0.0), 1)
	var both: Array[Warband] = [a, b]
	expect(BodyRange.wants_bodies(a, false, YOU, both), "the Host's")
	expect(BodyRange.wants_bodies(b, false, YOU, both), "the gang's")


func when_two_friendly_parties_meet_far_from_everyone_then_neither_gets_bodies() -> void:
	var a := _band(FactionDb.HOST, Vector2(600.0, 0.0))
	var b := _band(FactionDb.HOST, Vector2(610.0, 0.0))
	var both: Array[Warband] = [a, b]
	expect_false(BodyRange.wants_bodies(a, false, YOU, both))


func when_a_party_is_fighting_far_from_everyone_then_it_keeps_its_bodies() -> void:
	var b := _band(FactionDb.HOST, Vector2(900.0, 0.0))
	b.engaged = true
	expect(BodyRange.wants_bodies(b, true, YOU, _alone(b)))


func when_a_party_has_left_the_map_then_it_has_no_bodies() -> void:
	var b := _band(FactionDb.HOST, Vector2.ZERO)
	b.left = true
	expect_false(BodyRange.wants_bodies(b, true, YOU, _alone(b)))


func when_a_shorter_reach_is_asked_then_a_party_beyond_it_has_no_bodies() -> void:
	var b := _band(FactionDb.HOST, Vector2(80.0, 0.0))
	expect_false(BodyRange.wants_bodies(b, false, YOU, _alone(b), 65.0))
	expect(BodyRange.wants_bodies(b, false, YOU, _alone(b)))


## Open ground 40 m across with a wall across the middle, from the west edge to x = 4.
func _walled() -> NavGrid:
	var nav := NavGrid.blank(20.0)
	nav.draw_line(Vector2(-20, 0), Vector2(4, 0), 0.5, true)
	return nav


func when_the_director_walks_a_party_with_no_bodies_past_a_wall_then_it_goes_round_the_end() -> void:
	var nav := _walled()
	var b := _band(FactionDb.HOST, Vector2(0, -8))
	b.send(Vector2(0, 8), Warband.WALK)
	var t := 0.0
	var went_round := false
	while t < 60.0 and not b.arrived():
		b.walk_alone(nav, 1.0, t)
		expect(nav.open_at(b.pos), "never inside the wall: %s at %.0f s" % [str(b.pos), t])
		went_round = went_round or b.pos.x > 4.0
		t += 1.0
	expect(b.arrived(), "came there: %s" % str(b.pos))
	expect(went_round, "by the wall's end")


func when_there_is_no_walk_grid_then_the_party_walks_straight() -> void:
	var b := _band(FactionDb.HOST, Vector2.ZERO)
	b.send(Vector2(10, 0), 2.0)
	b.walk_alone(null, 1.0, 0.0)
	expect_eq(b.pos, Vector2(2, 0))


func when_two_hostile_parties_could_not_fall_on_each_other_then_neither_gets_bodies() -> void:
	var a := _band(FactionDb.HOST, Vector2(600.0, 0.0))
	var b := _band(FactionDb.BANDITS, Vector2(610.0, 0.0), 1)
	var both: Array[Warband] = [a, b]
	var never := func(_x: Warband, _y: Warband) -> bool: return false
	expect_eq(BodyRange.why(a, false, YOU, both, BodyRange.GAIN, never), "")


func when_a_party_has_bodies_then_it_says_why() -> void:
	var near := _band(FactionDb.HOST, Vector2(10.0, 0.0))
	expect_eq(BodyRange.why(near, false, YOU, _alone(near)), BodyRange.PLAYER)
	near.engaged = true
	expect_eq(BodyRange.why(near, false, YOU, _alone(near)), BodyRange.FIGHTING)
