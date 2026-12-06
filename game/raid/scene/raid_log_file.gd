class_name RaidLogFile
extends RefCounted
## Writes the raid's log (RaidLog) out as a page that plays it back on the map: every raid, to
## user://raid_logs/ (the newest also as latest.html), every half minute while it runs and once
## more when it ends. Each frame takes where the men's bodies stand.

const FOLDER := "user://raid_logs"
const VIEWER := "res://data/raid_log/viewer.html"
const SLOT := "/*RAID_LOG*/null"
const WRITE_EVERY := 30
const KEEP := 20

var scene: RaidScene
var path := ""


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	path = "%s/raid_%s_%s.html" % [FOLDER, stamp, scene.raid.map_id]
	if Args.given("--log-name"):   # a test run of several at once: its own file, and not latest.html
		path = "%s/run_%s.html" % [FOLDER, Args.text("--log-name")]


## Every second of the raid: a frame when one is due, and the page written out now and then.
func each_second() -> void:
	var director := scene.director
	if director == null or scene.bridge == null:
		return
	var t := scene.raid.elapsed
	if director.record.frame_due(t):
		var men := {}
		for b in director.bands:
			var at: Array[Vector2] = []
			for r in scene.bridge.members(b):
				at.append(Vector2(r.global_position.x, r.global_position.z))
			if not at.is_empty():
				men[b.id] = at
		director.record.frame(t, director.bands, men, director.players)
	if int(t) % WRITE_EVERY == 0:
		write("running")


## The page as it stands, to its file and to latest.html; nothing while no party has come.
func write(outcome: String) -> void:
	var director := scene.director
	if director == null or director.record.bands.is_empty():   # an arena nobody was called up in
		return
	var viewer := FileAccess.get_file_as_string(VIEWER)
	if viewer == "":
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var data := director.record.to_data(scene.raid.map, MapDb.village(scene.raid.map_id), outcome)
	var page := viewer.replace(SLOT, JSON.stringify(data))
	for p in ([path] if Args.given("--log-name") else [path, FOLDER + "/latest.html"]):
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f:
			f.store_string(page)
	if outcome != "running":
		print("RAID LOG ", ProjectSettings.globalize_path(path))
		_keep_the_newest()


func _keep_the_newest() -> void:
	var logs := Array(DirAccess.get_files_at(FOLDER)).filter(func(n: String) -> bool: return n.begins_with("raid_"))
	logs.sort()
	for i in maxi(0, logs.size() - KEEP):
		DirAccess.remove_absolute("%s/%s" % [FOLDER, logs[i]])
