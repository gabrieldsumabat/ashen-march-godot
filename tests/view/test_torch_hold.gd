extends TestCase

const HEAD := Vector3(0.0, 0.675, 0.0)   # the top of a torch up its shaft from the fist, as big as it is drawn in your hand (Torch.LONG, BELOW, HELD_SCALE)


func when_a_torch_is_held_up_then_its_head_is_in_view_and_to_the_left_of_the_middle() -> void:
	var held := ViewMoves.torch(1.0)
	var head := held * HEAD
	expect(ViewHold.in_view(head), "the head of it is seen: %s" % head)
	expect(head.x < -0.25, "and stands off to the left, out of the way of what is ahead")
	expect(absf(head.y) < 0.12, "at the middle of the view's height: %.2f" % head.y)


func when_a_torch_is_held_up_then_the_fist_that_holds_it_is_under_the_view() -> void:
	expect(not ViewHold.in_view(ViewMoves.torch(1.0).origin), "only the torch is drawn")


func when_a_torch_is_away_then_none_of_it_is_in_view() -> void:
	var away := ViewMoves.torch(0.0)
	expect(not ViewHold.in_view(away.origin), "the fist is under the view")
	expect(not ViewHold.in_view(away * HEAD), "and so is its head")


func when_a_torch_comes_up_then_it_rises_all_the_way() -> void:
	var last := -INF
	for step in 11:
		var at := ViewMoves.torch(step / 10.0).origin.y
		expect(at >= last, "it never dips on the way up")
		last = at

