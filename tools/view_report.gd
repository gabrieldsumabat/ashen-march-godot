extends SceneTree
## Prints how every stance and cut of the first-person holds (ViewMoves) sits on the arms: how far
## each wrist is bent, where each wrist and elbow is and whether an elbow shows, and where the
## weapon lies across the view. Run it after changing a key or a hold:
##   godot --headless --path . -s res://tools/view_report.gd [-- --hold=pole] [--seats]
## A wrist marked ~ is out of the view. Places on the view are given as shares of it: 0,0 its
## middle, 1 its right and top edges. --seats also tries every turn of each off hand round the
## handle at the ready stance of the hold and prints the easiest, for setting ViewHold.HANDS.


func _init() -> void:
	var only := Args.text("--hold")
	for hold: String in ViewMoves.STANCES:
		if only != "" and hold != only:
			continue
		print("== ", hold)
		for called: String in ViewMoves.STANCES[hold]:
			_line(hold, called, ViewMoves.stance(hold, called))
		for called: String in ViewMoves.CUTS[hold]:
			if Args.given("--cut") and called != Args.text("--cut"):
				continue
			var keys := ViewMoves.cut(hold, called)
			for step in 5:
				var placed := ViewMoves.along(keys, step / 4.0, step / 4.0)
				_line(hold, "%s %d/4" % [called, step], placed)
			_line(hold, "%s settled" % called, keys[3])
			_midway(hold, called, keys)
		if Args.has("--seats"):
			_seats(hold)
	quit()


func _line(hold: String, called: String, placed: PlacedWeapon) -> void:
	var weapon: Transform3D = placed.at
	var text := "%-20s grip %s blade mid %s tip %s" % [called, _on_view(weapon.origin), _on_view(weapon * Vector3(0, 0.5, 0)), _on_view(weapon * Vector3(0, 0.95, 0))]
	var solved := ViewHold.arms_on(hold, placed, ViewHold.USUAL, ViewMoves.arms())
	for side: String in solved:
		var arm: Dictionary = solved[side]
		var hand: Transform3D = arm.hand
		var bend: Vector2 = arm.bend
		var elbow: Vector3 = arm.elbow
		text += " | %s%s bend %+3.0f %+3.0f strain %.2f wrist (%.2f %.2f %.2f)%s elbow (%.2f %.2f %.2f)%s" % [side, (" turn %+4.0f" % wrapf(float(placed.turn[side]), -180.0, 180.0)) if (placed.turn as Dictionary).has(side) else "", bend.x, bend.y,
			ViewArm.strain_of(bend), hand.origin.x, hand.origin.y, hand.origin.z, " " if ViewHold.in_view(hand.origin) else "~", elbow.x, elbow.y, elbow.z,
			" SEEN" if arm.seen else ""]
	print(text)


## A place as a share of the view, or how far behind the eye it is.
func _on_view(place: Vector3) -> String:
	if place.z > -0.03:
		return "(behind)"
	var half := -place.z * tan(deg_to_rad(ViewHold.VIEW_FOV * 0.5))
	return "(%+.2f %+.2f)" % [place.x / (half * ViewHold.VIEW_ASPECT), place.y / half]


## The most a wrist is bent between the keys of a cut, and how many of twenty steps show an elbow.
func _midway(hold: String, called: String, keys: Array) -> void:
	var worst := 0.0
	var seen := 0
	for step in 21:
		var placed := ViewMoves.along(keys, step / 20.0, step / 20.0)
		var solved := ViewHold.arms_on(hold, placed, ViewHold.USUAL, ViewMoves.arms())
		for side: String in solved:
			worst = maxf(worst, ViewArm.strain_of(solved[side].bend as Vector2))
			if solved[side].seen:
				seen += 1
	var ready: Transform3D = ViewMoves.stance(hold, "ready").at
	var out := ViewMoves.turning(ready, keys[0].at)
	var back := ViewMoves.turning(keys[3].at, ready)
	var over := ViewMoves.turning(keys[2].at, keys[3].at)
	print("%-20s strain %.2f, elbow seen %d/21; flat at worst %.0f; out: swing %.0f roll %+.0f; settling: roll %+.0f; back: swing %.0f roll %+.0f" % [called + " (whole)",
		worst, seen, ViewMoves.flat_most(keys), out.swing, out.roll, over.roll, back.swing, back.roll])


func _seats(hold: String) -> void:
	var ready: Transform3D = ViewMoves.stance(hold, "ready").at
	for side: String in ViewHold.hands(hold):
		if side == "r":
			continue
		var seat: Dictionary = ViewHold.hands(hold)[side]
		var arm := ViewMoves.arms()[side] as ArmBones
		var best := 0.0
		var least := INF
		for turn in range(-180, 180, 5):
			var hand := HandSeat.hand(arm, ready, float(seat.up), 0.019, float(seat.tilt), float(turn))
			var strain := ViewArm.strain_of(ViewArm.bend_toward(arm, hand, ViewHold.rest_elbow(side, hand.origin, arm) - hand.origin))
			if strain < least:
				least = strain
				best = turn
		print("   seat %s: easiest turn at the ready %+.0f, strain %.2f" % [side, best, least])
