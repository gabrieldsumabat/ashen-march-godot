extends Node
## Autoload "Game": the campaign and the co-op party between scenes. Starts a raid (rolls it,
## sets up its director), finishes it (applies the result, passes the night) and saves.
## Options after --: --new-game  --raid-minutes=N (shorter raids for testing)  --seed=N  --no-save

const SAVE_PATH := "user://ashen_march.json"
const CAMP_SCENE := "res://scenes/camp.tscn"
const RAID_SCENE := "res://scenes/raid.tscn"
## The units the 3D raid can give bodies to (wolves have none yet).
const BUILT_UNITS := ["levy", "thrall", "marauder", "raider", "halberdier", "knight", "wolf", "hound"]

var campaign: Campaign
var party: Party
var raid: RaidState
var director: RaidDirector
var raid_seed := 0
var raid_minutes := -1.0
var fixed_seed := -1
var summary := {}          # what the camp shows after a raid: {"outcome", "lines", "morning"}
var saving := true         # --no-save: captures and checks never touch the real save


func _ready() -> void:
	var fresh := false
	for a in OS.get_cmdline_user_args():
		if a == "--new-game":
			fresh = true
		elif a.begins_with("--raid-minutes="):
			raid_minutes = float(a.substr(15))
		elif a.begins_with("--seed="):
			fixed_seed = int(a.substr(7))
		elif a == "--no-save":
			saving = false
	if fresh or not load_save():
		new_game()
	party = Party.solo("You")


func new_game() -> void:
	campaign = Campaign.new_game(fixed_seed if fixed_seed >= 0 else int(Time.get_unix_time_from_system()))
	summary = {}
	save()


func save() -> void:
	if not saving:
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
	return true


func begin_raid(map_id: String, start_id: String) -> void:
	raid_seed = fixed_seed if fixed_seed >= 0 else hash([campaign.day, map_id, Time.get_ticks_usec()])
	var opts := {"map_id": map_id, "seed": raid_seed, "day": campaign.day, "start_id": start_id,
		"abundance": campaign.world.abundance_of(map_id), "rescued": campaign.flags.rescued,
		"spent": campaign.quests.spent_items()}
	if raid_minutes > 0.0:
		opts.minutes = raid_minutes
	if not campaign.casket_in_play(map_id):
		opts.spent["gilded_casket"] = true   # the casket lies in the church only while they fight over it
	raid = RaidSetup.create(opts)
	party.start_raid(map_id, start_id)
	director = RaidDirector.new(raid, campaign.world.presence_for_raid(map_id, campaign.day), Dice.new(raid_seed).fork("director"), party.size(), BUILT_UNITS)
	director.gangs = campaign.world.gangs
	director.church_holder = campaign.world.church_holder(map_id)
	director.notice = campaign.world.notice
	director.witness_share = 0.5 if campaign.progress.mods().ghost else 1.0
	director.lets_be = Standing.SIDES.filter(func(s: String) -> bool: return campaign.standing.lets_be(s))
	director.sworn = Standing.SIDES.filter(func(s: String) -> bool: return campaign.standing.band(s) == "sworn")
	director.hostile = Standing.SIDES.filter(func(s: String) -> bool: return campaign.standing.band(s) == "hostile")
	director.populate()
	get_tree().change_scene_to_file(RAID_SCENE)


## outcome: "extracted" or "died". Applies the raid, passes the night, saves, goes home.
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
	var morning := campaign.end_day(Dice.new(raid_seed).fork("night"))
	summary = {"outcome": outcome, "map": raid.map.name, "exit": MapDb.exit_def(raid.map_id, exit_id).get("name", ""),
		"minutes": result.minutes, "kills": result.kills.size(), "freed": result.freed.size(), "lines": lines, "morning": morning}
	raid = null
	director = null
	save()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(CAMP_SCENE)


## Spend a day at camp without going up: everyone still eats.
func wait_a_day() -> Array[String]:
	var lines := campaign.end_day(Dice.new(hash([campaign.day, "wait"])))
	save()
	return lines
