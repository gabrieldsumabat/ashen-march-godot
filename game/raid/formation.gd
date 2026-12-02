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
	var foe: Fighter = (line[0] if not line.is_empty() else captain).target
	if foe == null or not is_instance_valid(foe):
		return
	var centre := Vector3.ZERO
	for r: Raider in line:
		centre += r.global_position
	centre = centre / line.size() if not line.is_empty() else captain.global_position
	var dir := foe.global_position - centre
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	dir = dir.normalized()
	var right := Vector3.UP.cross(dir)
	# each keeps the side of the line he is already on, so nobody walks through another
	line.sort_custom(func(a: Raider, b: Raider) -> bool: return (a.global_position - centre).dot(right) < (b.global_position - centre).dot(right))
	for k in line.size():
		var r: Raider = line[k]
		r.line_dir = dir
		r.line_slot = k - (line.size() - 1) * 0.5
		r.line_spacing = spacing
	if captain:
		captain.line_dir = dir
		captain.line_guards = line.size()
