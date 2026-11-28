extends Node
## Autoload "Game": the campaign and the co-op party between scenes. Loads the save, if there is
## one, for the main menu to continue; starts a raid (rolls it, sets up its director), finishes it
## (applies the result, passes the night) and saves.
## Options after --: --new-game  --raid-minutes=N (shorter raids for testing)  --seed=N  --no-save
##   --all-weapons (one of every weapon in the stash, once, for testing them)

const SAVE_PATH := "user://ashen_march.json"
const MENU_SCENE := "res://scenes/menu.tscn"
const CAMP_SCENE := "res://scenes/camp.tscn"
const RAID_SCENE := "res://scenes/raid.tscn"
## The units the 3D raid can give bodies to (wolves have none yet).
const BUILT_UNITS := ["levy", "thrall", "marauder", "raider", "halberdier", "knight", "wolf", "hound"]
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
var saving := true         # --no-save: captures and checks never touch the real save


func _ready() -> void:
	raid_minutes = Args.number("--raid-minutes")
	fixed_seed = Args.whole("--seed")
	saving = not Args.has("--no-save")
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


## From the main menu: back to the cellar of the campaign loaded.
func continue_campaign() -> void:
	get_tree().change_scene_to_file(CAMP_SCENE)


func to_menu() -> void:
	save()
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
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(campaign.to_dict()))


func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return false
	campaign = Campaign.from_dict(json.data)
	if campaign.in_raid:
		campaign.left_in_the_ruins()   # the game was closed mid-raid: a hardcore run fell there
		save()
	return true


## Going up from the camp. The campaign is saved as in the ruins first, so closing the game
## mid-raid is known when it is next loaded (RunMode).
func begin_raid(map_id: String, start_id: String) -> void:
	if campaign.is_over():
		return
	raid_seed = fixed_seed if fixed_seed >= 0 else hash([campaign.day, map_id, Time.get_ticks_usec()])
	launch(map_id, start_id)
	campaign.going_up()
	save()
	get_tree().change_scene_to_file(RAID_SCENE)


## Rolls the raid and its director (RaidLaunch) without leaving the scene: the raid scene run on its
## own uses it too. options: RaidLaunch's (church_holder for tests).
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
	result.killed_by = killed_by if outcome == "died" else ""
	if director:
		director.closing(exit_id, outcome)
		result.chronicle = director.chronicle.duplicate(true)
	var lines := campaign.apply_raid_result(result)
	campaign.take_wounds(wounds, outcome == "died")
	party.mark_out(host_id, outcome)
	party.end_raid()
	var over := campaign.is_over()
	var morning := [] if over else campaign.end_day(Dice.new(raid_seed).fork("night"))
	summary = {"outcome": outcome, "map": raid.map.name, "exit": MapDb.exit_def(raid.map_id, exit_id).get("name", ""),
		"minutes": result.minutes, "kills": result.kills.size(), "freed": result.freed.size(), "lines": lines, "morning": morning,
		"fallen": over}
	raid = null
	director = null
	save()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MENU_SCENE if over else CAMP_SCENE)


## Spend a day at camp without going up: everyone still eats.
func wait_a_day() -> Array[String]:
	var lines := campaign.end_day(Dice.new(hash([campaign.day, "wait"])))
	save()
	return lines
