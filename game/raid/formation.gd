class_name Formation
extends RefCounted
## A line: the men of a party with the "line" part stand shoulder to shoulder across the way to
## their foe, each in his own place (Raider.line_slot), and walk in together; their captain stands
## behind the middle of it. Dealt out once a second, so the line turns as the foe moves round it.


## members: the party's living men in the fight. spacing: metres between men (the Order stands closer).
static func deal(members: Array, spacing := Raider.LINE_SPACING) -> void:
	var line: Array = members.filter(func(r: Raider) -> bool: return r.role == CombatRole.LINE)
	var captain: Raider = null
	for r: Raider in members:
		if r.role == CombatRole.CAPTAIN:
			captain = r
	if line.is_empty() and captain == null:
		return
	var leader: Raider = line[0] if not line.is_empty() else captain
	if not is_instance_valid(leader.target):
		return
	var foe := leader.target
	var places: Array[Vector3] = []
	for r: Raider in line:
		places.append(r.global_position)
	var centre := FormationSlots.middle(places) if not line.is_empty() else captain.global_position
	var dir := FormationSlots.facing(centre, foe.global_position)
	if dir == Vector3.ZERO:
		return
	var order := FormationSlots.across_the_line(places, centre, dir)
	for i in line.size():
		if FactionDb.trait_of((line[i] as Raider).kind, "centre", false):
			order = FormationSlots.into_the_middle(order, i)   # a knight or a bandit boss fights in the middle of his men
	for k in order.size():
		var r: Raider = line[order[k]]
		r.line_dir = dir
		r.line_slot = FormationSlots.line_slot(k, line.size())
		r.line_spacing = spacing
	if captain:
		captain.line_dir = dir
		captain.line_guards = line.size()
