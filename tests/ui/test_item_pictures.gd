extends TestCase


func when_any_item_is_listed_then_it_has_a_picture() -> void:
	for id in ItemDb.ITEMS:
		expect(ItemPictures.PIC.has(id), "%s has no picture" % id)


func when_a_picture_names_an_item_then_the_item_exists() -> void:
	for id in ItemPictures.PIC:
		expect(ItemDb.has(id), "picture for unknown item %s" % id)
