extends TestCase

const SWORD := 1.5       # a sword cut's reach, middle to middle
const HALBERD := 2.3
const TELL := 0.6        # seconds from the start of a blow to its landing
const RUN := 4.3         # a man's fastest
const WALK := 3.0        # yours, backing away


func when_his_weapon_is_longer_then_he_does_his_footwork_further_off() -> void:
	expect(Spacing.near(HALBERD, false) > Spacing.near(SWORD, false))
	expect_near(Spacing.near(HALBERD, false) - Spacing.near(SWORD, false), HALBERD - SWORD, 0.001, "by just as much as it is longer")


func when_he_does_his_footwork_then_it_is_outside_his_reach() -> void:
	expect(Spacing.near(SWORD, false) > SWORD)
	expect(Spacing.far(SWORD, false) > Spacing.near(SWORD, false))


func when_he_waits_his_turn_then_he_stands_further_out() -> void:
	expect(Spacing.near(SWORD, true) > Spacing.far(SWORD, false))


func when_his_man_stands_still_at_the_edge_of_his_footwork_then_he_commits() -> void:
	expect(Spacing.commits(Spacing.near(SWORD, false), SWORD, 0.0, TELL, RUN))


func when_his_man_stands_far_beyond_what_he_can_close_then_he_does_not_commit() -> void:
	expect_false(Spacing.commits(SWORD + 1.5, SWORD, 0.0, TELL, RUN))


func when_he_commits_on_a_standing_man_then_the_blow_arrives_with_reach_to_spare() -> void:
	var dist := SWORD + 0.6
	if Spacing.commits(dist, SWORD, 0.0, TELL, RUN):
		expect(Spacing.gap_when_it_lands(dist, 0.0, TELL, RUN) <= SWORD - Spacing.SPARE + 0.001)


func when_his_man_backs_away_then_he_must_be_nearer_before_he_commits() -> void:
	var dist := Spacing.near(SWORD, false)
	expect(Spacing.commits(dist, SWORD, 0.0, TELL, RUN), "standing: yes")
	expect_false(Spacing.commits(dist, SWORD, WALK, TELL, RUN), "backing away at a walk: the blow would fall short")
	expect(Spacing.commits(SWORD - 0.2, SWORD, WALK, TELL, RUN), "but from inside his reach it still arrives, coming on as he swings")


func when_his_man_backs_away_faster_than_he_can_run_then_he_does_not_swing_at_the_air() -> void:
	expect_false(Spacing.commits(SWORD, SWORD, 5.5, TELL, 2.4), "a man in plate after a man running")


func when_his_man_backs_away_then_he_follows_faster_than_his_footwork() -> void:
	var fight := 2.6
	expect_eq(Spacing.chase_speed(0.0, fight, RUN), fight, "a man standing: his footwork's pace")
	expect(Spacing.chase_speed(WALK, fight, RUN) > WALK, "a man backing away: fast enough to gain on him")
	expect(Spacing.chase_speed(WALK, fight, RUN) <= RUN, "never faster than he can run")


func when_he_is_too_heavy_to_gain_on_his_man_then_he_follows_as_fast_as_he_can() -> void:
	expect_near(Spacing.chase_speed(WALK, 2.0, 2.4), 2.4, 0.001)


func when_his_man_comes_at_him_then_he_keeps_to_his_footwork() -> void:
	expect_eq(Spacing.chase_speed(-2.0, 2.6, RUN), 2.6)
	expect_eq(Spacing.creep_speed(-2.0, RUN), Spacing.CREEP)


func when_his_man_steps_far_out_of_reach_during_the_wind_up_then_he_checks_the_blow() -> void:
	expect(Spacing.checks(SWORD + 2.0, SWORD, WALK, 0.3, RUN))
	expect_false(Spacing.checks(SWORD + 0.2, SWORD, 0.0, 0.3, RUN), "a man still in reach is swung at")


func when_his_man_dodges_just_out_of_reach_at_the_last_moment_then_the_blow_is_swung_and_misses() -> void:
	expect_false(Spacing.checks(SWORD + 0.4, SWORD, 0.0, 0.05, RUN), "a near miss is a miss, not a blow held back")


func when_a_blow_is_half_way_to_landing_then_half_its_time_is_left() -> void:
	expect_near(Spacing.time_left(0.6, 0.2, 0.4), 0.3, 0.001)
	expect_near(Spacing.time_left(0.6, 0.5, 0.4), 0.0, 0.001, "past its landing there is none")
