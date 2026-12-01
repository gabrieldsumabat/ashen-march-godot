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


## A heavy blow is held back for as long as the attack is: the view must not be empty meanwhile.
## A thrust is drawn back with the hand below the view and the point still in it.
func when_a_heavy_blow_is_held_back_then_a_hand_or_the_weapon_by_it_is_in_view() -> void:
	for id: String in Weapons.ALL:
		var moveset: Dictionary = Weapons.ALL[id]
		var hold := str(moveset.hold)
		for blow: Dictionary in moveset.heavy:
			var drawn: Dictionary = ViewMoves.cut(hold, str(blow.cut))[0]
			var solved := ViewHold.arms_on(hold, drawn, ViewHold.USUAL, ViewMoves.arms())
			var shown := false
			for side: String in solved:
				shown = shown or ViewHold.in_view((solved[side].hand as Transform3D).origin)
			for along in [0.15, 0.3]:   # the shortest weapon is a knife
				shown = shown or ViewHold.in_view((drawn.at as Transform3D) * Vector3(0.0, along, 0.0))
			expect(shown, "%s held back for its %s: nothing of it shows" % [id, blow.cut])
