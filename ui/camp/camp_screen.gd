class_name CampScreen
extends Control
## The cellar between raids: a top bar of meters (CampBar); yourself on the left and the stash
## beside you, always in view (KitTab); and on the right, tabs named for what you do there
## (CampTabs) and the page of the one open. A toast line for feedback; overlays (CampOverlays) and
## the traders talking (QuestTalk) stand over it.

const SIDE_WIDTH := 560.0
const MARGIN_SIDE := 16
const MARGIN_TOP := 12
const MARGIN_BOTTOM := 10

var camp: Campaign
var tab := "today"
var overlays: CampOverlays
var talks: QuestTalk
var _bar: CampBar
var _kit: Control
var _tabs: CampTabs
var _page: ScrollContainer
var _page_tab := ""
var _toast: Label
var _pause: PauseMenu


func _ready() -> void:
	Game.ensure_campaign()
	camp = Game.campaign
	overlays = CampOverlays.new(self)
	talks = QuestTalk.new(self)
	PortraitStudio.attach(self)   # the traders' faces live and die with the camp: none render in a raid
	_cellar_sound()
	if Args.given("--tab") and Args.text("--tab") != "kit":
		tab = Args.text("--tab")
	MarketTab.search = Args.text("--search", MarketTab.search)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Palette.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := UiKit.vbox(UiSpace.ROOMY)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = MARGIN_SIDE
	root.offset_right = -MARGIN_SIDE
	root.offset_top = MARGIN_TOP
	root.offset_bottom = -MARGIN_BOTTOM
	add_child(root)
	var bar_panel := UiKit.panel(Palette.PANEL)
	_bar = CampBar.new(self)
	bar_panel.add_child(_bar)
	root.add_child(bar_panel)
	var body := UiKit.hbox(UiSpace.APART)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	_kit = MarginContainer.new()
	body.add_child(_kit)
	var side := UiKit.vbox(UiSpace.ROOMY)
	side.custom_minimum_size.x = SIDE_WIDTH
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side)
	_tabs = CampTabs.new(self)
	side.add_child(_tabs)
	_page = ScrollContainer.new()
	_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_page)
	_toast = UiKit.label("", TextSize.BODY, Palette.TEXT_DIM)
	root.add_child(_toast)
	refresh()
	Net.changed.connect(func() -> void:
		if is_inside_tree():
			refresh())
	if Args.has("--go-up") and Net.hosting():
		Net.joined.connect(func(_m: int) -> void:
			get_tree().create_timer(1.5).timeout.connect(func() -> void: Game.begin_raid(RaidTab.map_id if RaidTab.map_id != "" else MapDb.built()[0], RaidTab.start_id if RaidTab.start_id != "" else str(MapDb.get_map(MapDb.built()[0]).starts[0].id))))
	if not Game.summary.is_empty():
		overlays.show_summary(Game.summary)
		Game.summary = {}
	elif not camp.has_seen_intro():
		if not Args.has("--no-intro"):
			overlays.show_intro()
	if Args.given("--talk"):
		var who := Args.text("--talk")
		talks.talk(who, PeopleDb.person(who).greet.first + PeopleDb.person(who).greet.morning)
	elif not overlays.is_open():
		talks.introduce()


func refresh() -> void:
	ItemArt.wearing = camp.loadout
	ItemArt.works = camp.works
	_bar.rebuild()
	UiKit.clear(_kit)
	_kit.add_child(KitTab.new(self))
	_tabs.rebuild()
	var keep := _page.scroll_vertical if tab == _page_tab else 0   # the same tab redrawn stays put
	_page_tab = tab
	UiKit.clear(_page)
	UiKit.restore_scroll(_page, keep)
	var page: Control
	match tab:
		"today":
			page = TodayTab.new(self)
		"market":
			page = MarketTab.new(self)
		"quests":
			page = QuestsTab.new(self)
		"build":
			page = BuildTab.new(self)
		"chronicle":
			page = ChronicleTab.new(self)
		"you":
			page = YouTab.new(self)
		_:
			page = RaidTab.new(self)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(page)


## Esc with nothing else open: the pause menu (carry on, settings, the main menu, quit).
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and not overlays.is_open() and _pause == null:
		get_viewport().set_input_as_handled()
		_pause = PauseMenu.open(self, false, false)
		_pause.resumed.connect(func() -> void: _pause = null)


func toast(text: String, col := Palette.TEXT_DIM) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", col)


## Something was done down here that changed the campaign: it is said (if there are words for it),
## the campaign is saved, so nothing done in the camp is lost when the game closes, and the camp is
## drawn again.
func done(text := "", col := Palette.TEXT_DIM) -> void:
	if text != "":
		toast(text, col)
	Game.save()
	refresh()


func offer_text(it: Item) -> String:
	var offer := camp.trade.best_offer(it, camp)
	if offer.is_empty():
		return "Nobody here will buy it"
	return "%s pays %d" % [TraderDb.get_trader(offer.trader).name, offer.price]


## Items a quest that is active right now still needs, to star them in grids.
func wanted_ids() -> Dictionary:
	return camp.quests.wanted(camp)


## The cellar: the hearth, the wind kept outside, and now and then somebody's lute.
func _cellar_sound() -> void:
	var amb := Ambience.new()
	amb.state_of = func() -> Dictionary: return {"hollow": 1.0, "shelter": 1.0, "fire": 0.8, "wind": 0.25}
	add_child(amb)
