extends TestCase
## What the UI's shared vocabulary means: the colours, and the dimmed panel every overlay uses.


func when_a_modal_is_built_then_it_dims_with_the_given_shade_and_holds_a_panel_of_the_given_width() -> void:
	var modal := UiKit.Modal.new(Palette.DIM_DEEP, Palette.EMBER, 400.0, 250.0)
	expect_eq(modal.color, Palette.DIM_DEEP, "dim shade")
	expect_eq(modal.panel.custom_minimum_size, Vector2(400.0, 250.0), "panel size")
	expect(modal.panel.get_parent() is CenterContainer, "the panel sits in the middle of the screen")
	modal.free()


func when_a_modal_is_given_no_height_then_its_panel_is_as_tall_as_its_contents() -> void:
	var modal := UiKit.Modal.new(Palette.DIM_MODAL, Palette.GOOD, 620.0)
	expect_eq(modal.panel.custom_minimum_size.y, 0.0, "panel least height")
	modal.free()


func when_a_screen_is_dimmed_then_the_dim_covers_it_with_the_shade() -> void:
	var d := UiKit.dim(Palette.DIM_SCREEN)
	expect_eq(d.color, Palette.DIM_SCREEN)
	expect_eq(d.anchor_right, 1.0, "covers the width")
	expect_eq(d.anchor_bottom, 1.0, "covers the height")
	d.free()


func when_dims_are_compared_then_the_deeper_the_dim_the_more_it_hides() -> void:
	expect(Palette.DIM_LIGHT.a < Palette.DIM_MODAL.a, "light under modal")
	expect(Palette.DIM_MODAL.a < Palette.DIM_DEEP.a, "modal under deep")
	expect(Palette.DIM_DEEP.a < Palette.DIM_SCREEN.a, "deep under a full screen")


func when_an_item_is_worth_more_then_its_border_climbs_grey_green_blue_purple_gold() -> void:
	var worth := [5.0, 40.0, 100.0, 200.0, 1000.0]
	for i in worth.size():
		expect_eq(Palette.value_tier(worth[i]), Palette.VALUE_TIERS[i][1], "tier of %d silver" % int(worth[i]))


func when_an_item_is_worth_exactly_a_tier_limit_then_it_belongs_to_the_next_tier_up() -> void:
	expect_eq(Palette.value_tier(20.0), Palette.VALUE_TIERS[1][1], "20 silver")
	expect_eq(Palette.value_tier(350.0), Palette.VALUE_TIERS[4][1], "350 silver")


func when_a_way_out_is_open_then_it_is_green_at_a_price_amber_and_shut_red() -> void:
	expect_eq(Palette.EXIT_STATE.open, Palette.GOOD)
	expect_eq(Palette.EXIT_STATE.conditional, Palette.WARN)
	expect_eq(Palette.EXIT_STATE.closed, Palette.BAD)


func when_a_meter_is_full_then_it_is_green_when_low_amber_and_when_nearly_empty_red() -> void:
	expect_eq(Palette.meter(1.0), Palette.GOOD, "full")
	expect_eq(Palette.meter(0.5), Palette.WARN, "half")
	expect_eq(Palette.meter(0.1), Palette.BAD, "nearly empty")


func _with_own_settings(body: Callable) -> void:
	var saved: GameSettings = Options.settings
	Options.settings = GameSettings.defaults()
	body.call()
	Options.settings = saved
	Options.apply()


func when_the_keys_are_the_defaults_then_the_hud_legend_names_them_with_short_mouse_buttons() -> void:
	_with_own_settings(func() -> void:
		var hud := RaidHud.new()
		var legend := hud._keys_legend()
		expect(legend.contains("E search"), "search is on E: " + legend)
		expect(legend.contains("M map"), "map is on M: " + legend)
		expect(legend.contains("RMB+LMB shove"), "the mouse buttons are short: " + legend)
		expect(legend.contains("1-9 quick use"), "quick use spans its keys: " + legend)
		hud.free())


func when_a_key_is_rebound_then_the_hud_legend_follows_it() -> void:
	_with_own_settings(func() -> void:
		var hud := RaidHud.new()
		hud._keys_legend()
		Options.settings.bind("map", KEY_J)
		var legend := hud._keys_legend()
		expect(legend.contains("J map"), "map is on J now: " + legend)
		expect_false(legend.contains("M map"), "the old key is gone: " + legend)
		hud.free())
