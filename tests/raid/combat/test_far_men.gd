extends TestCase

const YOU := Vector3(0, 0, 0)


func _eyes(places: Array) -> PackedVector3Array:
	return PackedVector3Array(places)


func when_a_man_is_near_a_player_then_he_is_not_spared() -> void:
	expect_false(FarMen.spared(false, false, FarMen.NEAR - 1.0))


func when_a_man_is_far_from_every_player_then_he_is_spared() -> void:
	expect(FarMen.spared(false, false, FarMen.FAR + 1.0))


func when_a_man_stands_between_near_and_far_then_he_stays_as_he_was() -> void:
	var between := (FarMen.NEAR + FarMen.FAR) / 2.0
	expect_false(FarMen.spared(false, false, between), "a whole man stays whole")
	expect(FarMen.spared(true, false, between), "a spared man stays spared")


func when_a_far_man_fights_or_has_fallen_then_he_is_whole() -> void:
	expect_false(FarMen.spared(true, true, 500.0))
	expect_false(FarMen.spared(false, true, 500.0))


func when_there_is_no_player_then_nobody_is_spared() -> void:
	expect_eq(FarMen.nearest(Vector3(10, 0, 10), _eyes([])), INF)
	expect_false(FarMen.spared(false, false, INF))
	expect_false(FarMen.spared(true, false, INF))


func when_two_players_are_about_then_a_man_is_as_far_as_the_nearer_of_them() -> void:
	expect_near(FarMen.nearest(Vector3(50, 0, 0), _eyes([YOU, Vector3(60, 0, 0)])), 10.0, 0.001)


func when_a_man_is_whole_then_he_is_moved_every_frame() -> void:
	for frame in 12:
		expect(FarMen.due(false, frame), str(frame))


func when_a_man_is_spared_then_he_is_moved_once_in_every_stride_of_frames() -> void:
	var moved := 0
	for frame in FarMen.STRIDE * 20:
		if FarMen.due(true, frame):
			moved += 1
	expect_eq(moved, 20)


func when_a_spared_man_is_moved_then_it_is_at_least_fifteen_times_a_second() -> void:
	expect(60.0 / FarMen.STRIDE >= 15.0, "%.0f a second" % (60.0 / FarMen.STRIDE))


func when_two_men_roll_from_the_same_dice_then_their_beat_is_the_same() -> void:
	expect_eq(FarMen.beat(Dice.new(41)), FarMen.beat(Dice.new(41)))


func when_a_mans_beat_is_rolled_then_it_takes_no_roll_from_his_dice() -> void:
	var rolled := Dice.new(41)
	FarMen.beat(rolled)
	expect_eq(rolled.range_i(0, 1000), Dice.new(41).range_i(0, 1000))


func when_many_men_roll_their_beats_then_they_fall_on_different_frames_within_the_stride() -> void:
	var beats := {}
	for n in 200:
		var beat := FarMen.beat(Dice.new(n))
		expect(beat >= 0 and beat < FarMen.STRIDE * FarMen.LOOK_EVERY, "beat %d" % beat)
		beats[beat] = true
	expect(beats.size() > FarMen.STRIDE * FarMen.LOOK_EVERY / 2, "spread over the stride, %d of them" % beats.size())
