extends Node
## Autoload "Game": the campaign and the co-op party between scenes. Loads the save, if there is
## one, for the main menu to continue; starts a raid (rolls it, sets up its director), finishes it
## (applies the result, passes the night) and saves.
## Options after --: --new-game  --raid-minutes=N (shorter raids for testing)  --seed=N  --no-save
##   --all-weapons (one of every weapon in the stash, once, for testing them)
##   --save=<name> (a save of that name: a second copy of the game on one machine, for co-op)

const SAVE_PATH := "user://ashen_march.json"
const NAMED_SAVE := "user://ashen_march_%s.json"
const MENU_SCENE := "res://scenes/menu.tscn"
const CAMP_SCENE := "res://scenes/camp.tscn"
const RAID_SCENE := "res://scenes/raid.tscn"
const TUTORIAL_SCENE := "res://scenes/tutorial.tscn"
const EXPECTS_FOR := 60.0   # seconds a guest's loading screen waits for the raid its host said was coming
## The units the 3D raid can give bodies to.
const BUILT_UNITS := ["levy", "thrall", "marauder", "raider", "halberdier", "knight", "bandit_levy", "bandit_thrall", "bandit_marauder", "bandit_raider", "bandit_lieutenant", "bandit_boss",
	"order_man_at_arms", "order_halberdier", "order_knight", "halqa", "royal_mamluk",
	"host_levy", "host_footman", "host_sergeant", "host_man_at_arms", "host_halberdier", "host_captain", "host_knight"]
## For testing the weapons: every new game starts with one of each in the stash. Turn off for a
## real start.
const ALL_WEAPONS_AT_START := true

var campaign: Campaign     # null until a save is loaded or a new game begun
var party: Party
var raid: RaidState
var director: RaidDirector
var raid_seed := 0
var raid_minutes := -1.0
var fixed_seed := -1
var summary := {}          # what the camp shows after a raid: {"outcome", "lines", "morning"}
var loading: LoadingScreen # the screen over a raid being built (loading_for), or null
var saving := true         # --no-save: captures and checks never touch the real save
var save_path := SAVE_PATH
var guest_men: Array = []  # a guest going up: the host's men already standing (PartyWire.MAN)
var guest_fallen: Array = []   # and the bodies already lying there ({"man", "pose"})
var arena := false         # in the arena from the main menu (start_arena): nothing of it is kept
var _set_aside: Campaign = null   # your own campaign while you are in the arena
var tutorial := false      # in the tutorial before a new campaign (start_tutorial): the campaign begins when it ends
var _tutorial_mode := RunMode.SOFTCORE   # the run that campaign will be
var tutorial_begins := false   # the tutorial is the start of a new game; false: played on its own from the main menu
var _saving_before := true


func _ready() -> void:
	raid_minutes = Args.number("--raid-minutes")
	fixed_seed = Args.whole("--seed")
	saving = not Args.has("--no-save")
	var named: Variant = PartyWire._clean_id(Args.text("--save"), false)
	if named != null and str(named) != "":
		save_path = NAMED_SAVE % named
	if Args.has("--new-game"):
		new_game()
	else:
		load_save()
	if Args.has("--all-weapons") and campaign and campaign.give_every_weapon() > 0:
		save()
	party = Party.solo("You")


## The camp or the raid run on its own (captures, checks) with no save to go on: a new campaign.
func ensure_campaign() -> void:
	if campaign == null:
		new_game()


## From the main menu: a fresh campaign (softcore or hardcore, RunMode), and into the cellar.
func start_new_game(mode := RunMode.SOFTCORE) -> void:
	new_game(mode)
	get_tree().change_scene_to_file(CAMP_SCENE)


## From the main menu: a new game by way of the tutorial (TutorialScene), the day the Duke came.
## Nothing is begun or lost until it ends: the campaign you have stays as it is meanwhile.
func start_tutorial(mode := RunMode.SOFTCORE) -> void:
	tutorial = true
	tutorial_begins = true
	_tutorial_mode = mode
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


## From the main menu: the tutorial on its own, to learn or practise. It begins nothing and
## touches no campaign: when it ends you are back at the main menu.
func play_tutorial() -> void:
	tutorial = true
	tutorial_begins = false
	get_tree().change_scene_to_file(TUTORIAL_SCENE)


## The tutorial is over, played through, cut short by a fall or skipped from its pause menu: the
## campaign begins, or, played on its own, you are back at the main menu.
func end_tutorial() -> void:
	if not tutorial_begins and tutorial:
		leave_tutorial()
		return
	tutorial = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	start_new_game(_tutorial_mode)


## Out of the tutorial to the main menu: no campaign was begun.
func leave_tutorial() -> void:
	tutorial = false
	tutorial_begins = false
	get_tree().paused = false
	_go_to(MENU_SCENE)


## From the main menu: the arena (the user, 2026-12-03), to try fighting. It is played with a
## campaign of its own, fresh and never saved; yours is set aside and comes back untouched when you
## leave (leave_arena).
func start_arena() -> void:
	_set_aside = campaign
	_saving_before = saving
	saving = false
	arena = true
	campaign = Campaign.new_game(int(Time.get_unix_time_from_system()))
	campaign.give_every_weapon()
	raid_seed = hash(["arena", Time.get_ticks_usec()])
	var map_id: String = MapDb.built()[0]
	launch(map_id, str(MapDb.get_map(map_id).starts[0].id), {"sandbox": true, "minutes": RaidScene.ARENA_MINUTES})
	get_tree().change_scene_to_file(RAID_SCENE)


## Out of the arena, however you left it: nothing of it is kept, and your own campaign is back.
func leave_arena() -> void:
	campaign = _set_aside
	saving = _saving_before
	arena = false
	_set_aside = null
	raid = null
	director = null
	party.end_raid()
	get_tree().paused = false
	_go_to(MENU_SCENE)


## From the main menu: back to the cellar of the campaign loaded.
func continue_campaign() -> void:
	get_tree().change_scene_to_file(CAMP_SCENE)


## Back to the main menu (out of the party, if you were in one).
func to_menu() -> void:
	save()
	if Net.is_on():
		Net.leave()
	get_tree().change_scene_to_file(MENU_SCENE)


func new_game(mode := RunMode.SOFTCORE) -> void:
	campaign = Campaign.new_game(fixed_seed if fixed_seed >= 0 else int(Time.get_unix_time_from_system()), mode)
	if ALL_WEAPONS_AT_START:
		campaign.give_every_weapon()
	summary = {}
	save()


func save() -> void:
	if not saving or campaign == null:
		return
	SaveFile.write(save_path, JSON.stringify(campaign.to_dict()))


func load_save() -> bool:
	var data: Variant = SaveFile.read(save_path)
	if data == null:
		return false
	campaign = Campaign.from_dict(data)
	if campaign.in_raid:
		campaign.left_in_the_ruins()   # the game was closed mid-raid: a hardcore run fell there
		save()
	return true


## Going up from the camp. The campaign is saved as in the ruins first, so closing the game
## mid-raid is known when it is next loaded (RunMode).
func begin_raid(map_id: String, start_id: String) -> void:
	if campaign.is_over() or is_instance_valid(loading):
		return
	var screen := loading_for(str(MapDb.MAPS[map_id].name))
	if Net.hosting():
		Net.to_guests("loading", {"map": map_id})   # their screens come up with yours, and they read what a raid reads while you build it
	await screen.step(RaidLoading.SOUNDS, str(MapDb.MAPS[map_id].name))
	raid_seed = fixed_seed if fixed_seed >= 0 else hash([campaign.day, map_id, Time.get_ticks_usec()])
	launch(map_id, start_id)
	campaign.going_up()
	save()
	get_tree().change_scene_to_file(RAID_SCENE)


## The loading screen for a raid on a place, put up if it is not up already: it stands over the
## camp, the change of scene and the raid's building until the raid begins (RaidScene).
func loading_for(place: String) -> LoadingScreen:
	if not is_instance_valid(loading):
		loading = LoadingScreen.new(place)
		add_child(loading)
	return loading


## A guest is told its host is going up (Net "loading"): its loading screen comes up now, and what
## a raid reads from the disk is read while the host builds its own. If the raid never comes
## (EXPECTS_FOR), the screen lifts again.
func expect_raid(map_id: String) -> void:
	if not MapDb.MAPS.has(map_id) or raid != null or is_instance_valid(loading):
		return
	var place := str(MapDb.MAPS[map_id].name)
	var screen := loading_for(place)
	await WarmUp.behind(screen, place)
	await get_tree().create_timer(EXPECTS_FOR).timeout
	if raid == null and loading == screen and is_instance_valid(screen):
		screen.lift()
		loading = null


## Rolls the raid and its director (RaidLaunch) without leaving the scene: the raid scene run on its
## own uses it too. options: RaidLaunch's.
func launch(map_id: String, start_id: String, options := {}) -> void:
	var opts := options.duplicate()
	opts.party = party.size()
	opts.units = BUILT_UNITS
	if raid_minutes > 0.0:
		opts.minutes = raid_minutes
	var l := RaidLaunch.begin(campaign, map_id, start_id, raid_seed, opts)
	raid = l.raid
	director = l.director
	party.start_raid(map_id, start_id)


## outcome: "extracted" or "died". Applies the raid, passes the night, saves, goes home; a hardcore
## run that fell goes to the main menu instead, which tells how the march ended.
## wounds: the body as you left the raid (Body.fractions). killed_by: who killed you (Warband.who()).
func finish_raid(outcome: String, exit_id := "", wounds := {}, killed_by := "") -> void:
	var host_id := party.host().id
	var result := raid.result_for(host_id, outcome, exit_id)
	if director:
		director.closing(exit_id, outcome)
		result.chronicle = director.chronicle.duplicate(true)
	var lines := _take_in(result, outcome, wounds, killed_by)
	party.mark_out(host_id, outcome)
	party.end_raid()
	var morning: Array = [] if campaign.is_over() else campaign.end_day(Dice.new(raid_seed).fork("night"))
	director = null
	_come_home(result, outcome, str(MapDb.exit_def(raid.map_id, exit_id).get("name", "")), lines, morning)


## A guest going up with the host's party (Net, RaidSync): the raid as the host sent it (a decoded
## PartyWire "raid"), with no director here; the host's men come as puppets. Saved as in the ruins
## first, as going up alone is.
func join_raid(p: Dictionary) -> bool:
	ensure_campaign()
	if campaign.is_over():
		return false
	raid = RaidSnapshot.build(p)
	director = null
	raid_seed = raid.seed_value
	guest_men = p.men
	guest_fallen = p.fallen
	campaign.loadout.arm_if_bare()
	campaign.going_up()
	save()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().change_scene_to_file(RAID_SCENE)
	return true


## A guest out of the host's raid: their own campaign takes it (what they carry, their kills and
## quests, their wounds), but no night passes for them: the day was their host's. Back to their camp,
## still in the party; a hardcore run that fell goes to the main menu.
func finish_guest_raid(member: int, outcome: String, exit_id := "", wounds := {}, killed_by := "") -> void:
	var result := raid.result_for(member, outcome, exit_id)
	var lines := _take_in(result, outcome, wounds, killed_by)
	var morning: Array = [] if campaign.is_over() else ["No night passes for you: the day was %s's." % Net.name_of(0)]
	guest_men = []
	guest_fallen = []
	_come_home(result, outcome, str(MapDb.exit_def(raid.map_id, exit_id).get("name", "your host's way")), lines, morning)


## A raid taken into your campaign: who killed you if you fell, what you brought out and did, and
## your wounds. Returns what it came to (Campaign.apply_raid_result).
func _take_in(result: RaidResult, outcome: String, wounds: Dictionary, killed_by: String) -> Array[String]:
	result.killed_by = killed_by if outcome == "died" else ""
	var lines := campaign.apply_raid_result(result)
	campaign.take_wounds(wounds, outcome == "died")
	return lines


## Home from a raid: what the camp shows of it (summary), the save, and the camp, or the main menu
## for a hardcore run that fell. exit_name: the way you came out.
func _come_home(result: RaidResult, outcome: String, exit_name: String, lines: Array[String], morning: Array) -> void:
	var over := campaign.is_over()
	summary = {"outcome": outcome, "map": raid.map.name, "exit": exit_name, "minutes": result.minutes, "kills": result.kills.size(),
		"freed": result.freed.size(), "lines": lines, "morning": morning, "fallen": over}
	raid = null
	save()
	_go_to(MENU_SCENE if over else CAMP_SCENE)


## Out of this scene into another, the mouse free for its menus.
func _go_to(scene: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(scene)


## Spend a day at camp without going up: everyone still eats.
func wait_a_day() -> Array[String]:
	var lines := campaign.end_day(Dice.new(hash([campaign.day, "wait"])))
	save()
	return lines
