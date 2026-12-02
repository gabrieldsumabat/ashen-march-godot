extends TestCase


func when_any_item_is_listed_then_it_has_a_photograph_or_an_icon() -> void:
	for id: String in ItemDb.ITEMS:
		expect(ItemPictures.photograph(id) != null or ItemPictures.icon(id) != null, "%s has neither a photograph nor an icon" % id)


func when_an_icon_is_tinted_then_its_item_exists_and_has_no_photograph() -> void:
	for id: String in ItemPictures.TINTS:
		expect(ItemDb.has(id), "a tint for unknown item %s" % id)
		expect(ItemPictures.photograph(id) == null, "a tint for %s, which is shown by its photograph" % id)
