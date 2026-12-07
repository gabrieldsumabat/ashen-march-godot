class_name RaidGates
extends DirectorAide
## The ways out that parties hold: which one a party takes, where it stands, which are held now.

const INSIDE := 5.0           # metres inside a way out that a party holding it stands
const HOLD_RANGE := 9.0       # how near its post a party must be for the gate to be held
const CLEAR_OF_START := 30.0  # no party holds a gate this near the road you came in by
const CELLAR := "cellar"      # the exit rule of your own cellar (MapDb)


## A way out for a party to hold: the nearest one nobody else holds, never the road you came in by
## (you would walk into them). "" if there is none.
func free_gate(b: Warband) -> String:
	var taken := {}
	for o in d.bands:
		if o != b and not o.is_gone() and o.gate != "":
			taken[o.gate] = true
	var start_pos := Vector2.INF
	for s in d.raid.map.get("starts", []):
		if s.id == d.raid.start_id:
			start_pos = s.pos
	var best := ""
	var best_d := INF
	for e in d.raid.map.get("exits", []):
		if str(e.get("rule", "")) == CELLAR:
			continue   # nobody holds your cellar
		if taken.has(e.id) or e.id == d.raid.start_id or (start_pos != Vector2.INF and e.pos.distance_to(start_pos) < CLEAR_OF_START):
			continue
		var dist: float = e.pos.distance_to(b.pos)
		if dist < best_d:
			best_d = dist
			best = e.id
	return best


## Where a party holding a gate stands: a few metres inside it.
func gate_post(exit_id: String) -> Vector2:
	for e in d.raid.map.get("exits", []):
		if e.id == exit_id:
			return d.clamp_to_map(e.pos + (d.hub() - e.pos).normalized() * INSIDE)
	return d.hub()


## Which ways out are held this second: by whom, for the exits' lights (RaidState.exit_state).
func update_held() -> void:
	d.raid.held_exits = {}
	for b in d.bands:
		if not b.is_gone() and b.gate != "" and b.objective_kind() == HoldGateObjective.KIND and b.pos.distance_to(b.post) <= HOLD_RANGE:
			d.raid.held_exits[b.gate] = b.faction
