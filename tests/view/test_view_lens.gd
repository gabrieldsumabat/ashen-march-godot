extends TestCase

const GAME_FOV := 80.0


## Where a place shows on a screen seen through a field of view: 0,0 its middle, 1 its top edge.
func _on_screen(place: Vector3, fov: float) -> Vector2:
	return Vector2(place.x, place.y) / (-place.z * tan(deg_to_rad(fov * 0.5)))


func when_a_weapon_is_drawn_through_its_own_lens_then_a_blow_lands_where_it_is_seen() -> void:
	for place: Vector3 in [Vector3(0.2, -0.1, -0.4), Vector3(-0.5, 0.3, -1.1), Vector3(0.0, 0.0, -0.7)]:
		var seen := ViewHold.seen_at(place, GAME_FOV)
		expect(_on_screen(seen, GAME_FOV).is_equal_approx(_on_screen(place, ViewHold.VIEW_FOV)), "%s shows where it is drawn" % place)
		expect_near(seen.z, place.z, 0.0001, "and is as far off")


func when_the_games_view_is_as_narrow_as_the_lens_then_a_weapon_is_where_it_is_seen() -> void:
	var place := Vector3(0.3, -0.2, -0.6)
	expect(ViewHold.seen_at(place, ViewHold.VIEW_FOV).is_equal_approx(place))


func when_the_games_view_is_wider_than_the_lens_then_a_weapon_is_seen_larger_than_it_is() -> void:
	var place := Vector3(0.3, -0.2, -0.6)
	var seen := ViewHold.seen_at(place, GAME_FOV)
	expect(seen.x > place.x and seen.y < place.y, "it stands further from the middle of the view")


func when_a_blade_reaches_into_a_wall_you_stand_against_then_it_is_counted_nearer_than_the_wall() -> void:
	expect(ViewHold.COUNTED_WITHIN < Player.GIRTH, "no wall comes nearer the eye than your own side")
	for depth: float in [0.3, 0.6, 1.2, 2.8]:
		expect(ViewHold.counted_depth(depth) < ViewHold.COUNTED_WITHIN, "a thing %.1f m off" % depth)


func when_two_things_are_held_then_the_nearer_still_hides_the_further() -> void:
	expect(ViewHold.counted_depth(0.3) < ViewHold.counted_depth(0.35))
	expect(ViewHold.counted_depth(0.35) < ViewHold.counted_depth(1.5))


func when_a_thing_is_at_the_nearest_the_eye_sees_then_it_is_counted_where_it_is() -> void:
	expect_near(ViewHold.counted_depth(ViewHold.EYE_NEAR), ViewHold.EYE_NEAR, 0.0001)


func when_a_place_is_under_the_view_then_it_is_out_of_it_by_how_far_under() -> void:
	var half := deg_to_rad(ViewHold.VIEW_FOV * 0.5)
	var on_the_edge := Vector3(0.0, -tan(half) * 0.4, -0.4)
	var square_to_it := Vector3(0.0, -cos(half), sin(half))
	expect_near(ViewHold.out_of_view(on_the_edge), 0.0, 0.0001)
	expect_near(ViewHold.out_of_view(on_the_edge + square_to_it * 0.05), 0.05, 0.0001)
	expect_near(ViewHold.out_of_view(on_the_edge - square_to_it * 0.05), -0.05, 0.0001)


func when_a_place_is_seen_then_it_is_not_out_of_the_view() -> void:
	for place: Vector3 in [Vector3(0.0, 0.0, -0.5), Vector3(0.3, -0.1, -0.4), Vector3(0.6, 0.0, -0.4), Vector3(0.0, 0.4, -0.5), Vector3(0.1, -0.2, 0.1)]:
		expect_eq(ViewHold.in_view(place), ViewHold.out_of_view(place) < 0.0, str(place))


## A heavy blow is held back for as long as the attack is: the view must not be empty meanwhile.
## A thrust is drawn back with the hands below the view and the weapon still in it: a knife's
## blade by the hand, a spear's shaft and head further up.
func when_a_heavy_blow_is_held_back_then_a_hand_or_some_of_the_weapon_is_in_view() -> void:
	for id: String in Weapons.ALL:
		var moveset: Dictionary = Weapons.ALL[id]
		var hold := str(moveset.hold)
		for blow: Dictionary in moveset.heavy:
			var drawn: PlacedWeapon = ViewMoves.cut(hold, str(blow.cut))[0]
			var solved := ViewHold.arms_on(hold, drawn, ViewHold.USUAL, ViewMoves.arms())
			var shown := false
			for side: String in solved:
				shown = shown or ViewHold.in_view((solved[side].hand as Transform3D).origin)
			var tip: Vector3 = Sword.STRIKES[str(moveset.model)][1]
			for step in range(1, int(tip.y / 0.15) + 1):   # every 15 cm of it, from the hand to its tip
				shown = shown or ViewHold.in_view((drawn.at as Transform3D) * Vector3(0.0, step * 0.15, 0.0))
			expect(shown, "%s held back for its %s: nothing of it shows" % [id, blow.cut])
