extends TestCase


## The tooltip as read, its colour tags taken out.
func _plain(text: String) -> String:
	var tags := RegEx.create_from_string("\\[[^\\]]*\\]")
	return tags.sub(text, "", true)


func _wearing(weapon: String, body: String) -> Loadout:
	var l := Loadout.new()
	l.equip(Item.make(weapon), "weapon")
	l.equip(Item.make(body), "body")
	ItemArt.wearing = l
	return l


func when_a_weapon_is_hovered_then_its_damage_reach_and_pace_are_shown() -> void:
	ItemArt.wearing = null
	var raw := ItemArt.tooltip_text(Item.make("arming_sword"))
	var text := _plain(raw)
	expect(text.contains("23 cut · 8 pierce"), text)
	expect(text.contains("Reach 1.9 m · Speed 0.67 s"), text)
	expect(text.contains("Free parries"), text)
	expect(raw.contains("[color=#%s]23 cut[/color]" % Palette.BAD.to_html(false)), "cut in its colour: " + raw)


func when_a_weapon_is_hovered_then_it_is_short() -> void:
	ItemArt.wearing = null
	var text := _plain(ItemArt.tooltip_text(Item.make("arming_sword")))
	expect(text.split("
").size() <= 7, text)
	expect(text.length() < 360, "%d characters: %s" % [text.length(), text])


func when_a_heavier_weapon_is_compared_then_its_gains_are_green_and_losses_red() -> void:
	_wearing("hatchet", "gambeson")
	var text := ItemArt.versus(Item.make("arming_sword"))
	expect(text.begins_with("vs your hatchet:"), text)
	expect(text.contains("[color=#%s]+7 dmg[/color]" % Palette.GOOD.to_html(false)), "more damage is better: " + text)
	expect(text.contains("[color=#%s]−0.7 stamina[/color]" % Palette.GOOD.to_html(false)), "less stamina a swing is better: " + text)
	ItemArt.wearing = null


func when_armour_is_compared_then_each_kind_of_blow_is_weighed() -> void:
	_wearing("hatchet", "gambeson")
	var text := ItemArt.versus(Item.make("mail_hauberk"))
	expect(text.contains("+40% cut"), text)
	expect(text.contains("+60% pierce"), "mail stops a point that goes through cloth: " + text)
	expect_false(text.contains("blunt"), "neither stops a club: " + text)
	ItemArt.wearing = null


func when_the_same_thing_you_wear_is_hovered_then_there_is_nothing_to_compare() -> void:
	var l := _wearing("hatchet", "gambeson")
	expect_eq(ItemArt.versus(l.item_in("weapon")), "")
	ItemArt.wearing = null


func when_a_poultice_is_hovered_then_its_pot_and_effect_are_shown() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("poultice"))
	expect(text.contains("70 of 70 health left in the pot"), text)
	expect(text.contains("quick use 3"), text)


func when_a_great_helm_takes_a_cut_to_the_head_then_almost_nothing_gets_through() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	f.worn = {"head": Item.make("great_helm")}
	expect_near(BlowRules.total(f._through_armour("head", 20.0, {"cut": 1.0}, true)), 1.0, 0.01)
	f.free()


## A coat without sleeves leaves the arms bare.
func when_a_brigandine_is_worn_then_a_cut_to_the_arm_lands_in_full() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	f.worn = {"body": Item.make("brigandine")}
	expect_near(BlowRules.total(f._through_armour("left_arm", 20.0, {"cut": 1.0}, true)), 20.0, 0.01)
	f.free()


func when_armour_stops_a_blow_then_it_wears() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	var mail := Item.make("mail_hauberk")
	f.worn = {"body": mail}
	f._through_armour("chest", 50.0, {"cut": 1.0}, true)
	expect(mail.condition < 1.0)
	f.free()


func when_the_mouse_moves_from_one_item_to_another_then_the_tooltip_changes_with_it() -> void:
	var g := ItemGrid.new(6, 4)
	var a := Item.make("bandage")
	var b := Item.make("bread")
	g.place(a, 0, 0, false)
	g.place(b, 3, 0, false)
	var gv := GridView.new().setup(g, 40)
	var over_a := gv._get_tooltip(Vector2(10, 10))
	var over_b := gv._get_tooltip(Vector2(3 * 40 + 10, 10))
	expect(over_a != "" and over_b != "", "both items have a tooltip")
	expect_ne(over_a, over_b)
	expect_eq(gv._get_tooltip(Vector2(5 * 40 + 10, 3 * 40 + 10)), "", "none over an empty cell")
	expect(gv._make_custom_tooltip(over_b) != null, "it is made for the item under the mouse")
	gv.free()


func when_a_key_is_hovered_then_it_says_it_turns_once() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("reeve_key"))
	expect(text.contains("Turns once"), text)
	expect_false(text.contains("not used up"), text)


func when_worn_armour_is_hovered_then_it_says_what_it_stops_and_what_osric_takes_to_mend_it() -> void:
	ItemArt.wearing = null
	var mail := Item.make("mail_hauberk")
	mail.condition = 0.5
	var text := ItemArt.tooltip_text(mail)
	expect(text.contains("it stops 68% of the above"), text)
	expect(text.contains("Osric mends it at his bench for 1 Iron Bloom, 2 Handful of Nails"), text)


func when_a_weapon_is_hovered_then_it_says_what_its_swings_cost_and_how_it_blocks() -> void:
	ItemArt.wearing = null
	var text := _plain(ItemArt.tooltip_text(Item.make("arming_sword")))
	expect(text.contains("Stamina 8 / 18"), text)
	expect(text.contains("Block ×0.70"), text)


func when_a_quest_item_is_hovered_then_it_names_its_quest() -> void:
	ItemArt.wearing = null
	expect(ItemArt.tooltip_text(Item.make("tom_seal")).contains("For the quest Black Tom"))


func when_a_barter_good_is_hovered_then_it_says_who_barters_for_it_and_who_sells_it() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("iron_ingot"))
	expect(text.contains("barter for it"), text)
	expect(text.contains("Sold for silver by Osric"), text)


func when_ale_is_hovered_then_it_says_it_is_not_larder_food() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("ale"))
	expect(text.contains("It is not larder food"), text)
	expect_false(text.contains("goes in the larder"), text)


func when_a_shield_is_hovered_then_its_guard_and_parry_window_are_shown() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("buckler"))
	expect(text.contains("Parry window 0.35s"), text)
	expect(text.contains("Too small to hold a flared heavy"), text)
	var kite := ItemArt.tooltip_text(Item.make("kite_shield"))
	expect(kite.contains("Covers your left side"), kite)
	expect(kite.contains("Holds even a flared heavy"), kite)
	expect(kite.contains("two-handed weapon"), kite)
