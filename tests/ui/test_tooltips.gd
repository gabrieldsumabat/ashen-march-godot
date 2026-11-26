extends TestCase


func _wearing(weapon: String, body: String) -> Loadout:
	var l := Loadout.new()
	l.equip(Item.make(weapon), "weapon")
	l.equip(Item.make(body), "body")
	ItemArt.wearing = l
	return l


func when_a_weapon_is_hovered_then_its_harm_reach_and_pace_are_shown() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("arming_sword"))
	expect(text.contains("Cut 27 · reach 1.9 m · a blow every 0.67s"), text)


func when_a_heavier_weapon_is_compared_then_its_gains_are_green_and_losses_red() -> void:
	_wearing("hatchet", "gambeson")
	var text := ItemArt.versus(Item.make("arming_sword"))
	expect(text.begins_with("Against your hatchet:"), text)
	expect(text.contains("[color=#%s]+5 harm[/color]" % Palette.GOOD.to_html(false)), "more harm is better: " + text)
	expect(text.contains("[color=#%s]−1 stamina[/color]" % Palette.GOOD.to_html(false)), "less stamina is better: " + text)
	ItemArt.wearing = null


func when_armour_is_compared_then_each_kind_of_blow_is_weighed() -> void:
	_wearing("hatchet", "gambeson")
	var text := ItemArt.versus(Item.make("mail_hauberk"))
	expect(text.contains("+40% cut"), text)
	expect(text.contains("−10% blunt"), text)
	ItemArt.wearing = null


func when_the_same_thing_you_wear_is_hovered_then_there_is_nothing_to_compare() -> void:
	var l := _wearing("hatchet", "gambeson")
	expect_eq(ItemArt.versus(l.item_in("weapon")), "")
	ItemArt.wearing = null


func when_a_poultice_is_hovered_then_its_pot_and_effect_are_shown() -> void:
	ItemArt.wearing = null
	var text := ItemArt.tooltip_text(Item.make("poultice"))
	expect(text.contains("70 of 70 health left in the pot"), text)
	expect(text.contains("key 3"), text)


func when_a_great_helm_takes_a_cut_to_the_head_then_almost_nothing_gets_through() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	f.worn = {"head": Item.make("great_helm")}
	expect_near(f._through_armour("head", 20.0, "cut", true), 1.0, 0.01)
	f.free()


## A coat without sleeves leaves the arms bare.
func when_a_brigandine_is_worn_then_a_cut_to_the_arm_lands_in_full() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	f.worn = {"body": Item.make("brigandine")}
	expect_near(f._through_armour("left_arm", 20.0, "cut", true), 20.0, 0.01)
	f.free()


func when_armour_stops_a_blow_then_it_wears() -> void:
	var f := Fighter.new()
	f.body = Body.new()
	var mail := Item.make("mail_hauberk")
	f.worn = {"body": mail}
	f._through_armour("chest", 50.0, "cut", true)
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
