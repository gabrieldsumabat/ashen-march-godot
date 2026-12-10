class_name RaidCaptives
extends ScenePart
## The captives held in the ruins: their place on the map, and what happens when a party member cuts
## one loose: he runs for the nearest way out, and the others on the host or a guest are told.

var props := {}   # captive key -> CaptiveProp


func place() -> void:
	var quests_want := scene.camp.quests.captives_wanted(scene.camp)
	for c in scene.raid.captives.values():
		var p := CaptiveProp.new()
		scene.add_child(p)
		p.build(c, quests_want.has(str(c.id)))
		p.global_position = scene.ground(c.pos.x, c.pos.y)
		props[c.key] = p


## A captive cut loose by a party member (you, or on the host a guest), if he was still held: he
## runs for the nearest way out, and on the host the guests are told.
func free_for(key: String, member: int) -> void:
	var c: Dictionary = scene.raid.captives.get(key, {})
	if c.is_empty() or not scene.raid.free_captive(key, member):
		return
	_runs_for_it(key, member)
	if scene.sync:
		Net.to_guests("freed", {"captive": key, "by": member})


## A guest hears that a captive was cut loose (by them, or by another).
func freed(key: String, by: int) -> void:
	if scene.raid.captives.has(key) and scene.raid.free_captive(key, by):
		_runs_for_it(key, by)


func _runs_for_it(key: String, by: int) -> void:
	var c: Dictionary = scene.raid.captives.get(key, {})
	if not props.has(key) or not is_instance_valid(props[key]):
		return
	var cp: CaptiveProp = props[key]
	var exit := scene.way_out.nearest_pos(cp.global_position)
	var route: Array[Vector3] = []
	for p in MapDb.layout(scene.raid.map_id).path(Vector2(cp.global_position.x, cp.global_position.z), Vector2(exit.x, exit.z)):
		route.append(scene.ground(p.x, p.y))
	cp.free_and_run(route)
	if by == scene.me:
		scene.hud.notice("%s is free and running for the way out. Get out alive yourself to bring them home." % c.name, "quest")
	else:
		scene.hud.notice("%s cut %s loose." % [Net.name_of(by), c.name], "quest")
