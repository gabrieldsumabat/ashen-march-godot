extends TestCase


func when_the_same_man_is_looked_at_twice_then_he_looks_the_same() -> void:
	expect_eq(ManLook.of(41), ManLook.of(41))


func when_many_men_are_looked_at_then_some_are_bearded_and_their_hair_differs() -> void:
	var bearded := 0
	var shades := {}
	for who in 400:
		var look := ManLook.of(who)
		bearded += 1 if look.beard else 0
		shades[look.hair] = true
	expect(bearded > 110 and bearded < 210, "about four in ten, got %d of 400" % bearded)
	expect_eq(shades.size(), ManLook.HAIR.size())
