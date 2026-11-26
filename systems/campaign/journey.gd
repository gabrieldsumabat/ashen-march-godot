class_name Journey
extends RefCounted
## The goal: enough supplies for everyone to survive the long road to safer lands.
## You need provisions for every mouth for the whole road, a medicine chest, a cart, and a route
## past the Host's pickets.

const DAYS_ON_ROAD := 10
const MEDICINE_BASE := 6
const CART_STAGES := [
	{"name": "Frame", "need": {"timber": 8, "nails": 6}},
	{"name": "Wheels", "need": {"wheel": 2, "iron_ingot": 2}},
	{"name": "Cover", "need": {"cloth": 6, "rope": 2, "leather": 2}},
]

var cart_stage := 0


func provisions_needed(camp: Campaign) -> int:
	return camp.mouths() * DAYS_ON_ROAD


func medicine_needed(camp: Campaign) -> int:
	return MEDICINE_BASE + camp.mouths()


## Each requirement as [have, need]; the UI colours each line by whether it is met.
func readiness(camp: Campaign) -> Dictionary:
	return {
		"provisions": Vector2i(int(camp.larder), provisions_needed(camp)),
		"medicine": Vector2i(int(camp.medicine), medicine_needed(camp)),
		"cart": Vector2i(cart_stage, CART_STAGES.size()),
		"route": Vector2i(1 if camp.flags.get("route_known", false) else 0, 1),
	}


func can_depart(camp: Campaign) -> bool:
	for v in readiness(camp).values():
		if v.x < v.y:
			return false
	return true


func next_stage() -> Dictionary:
	return CART_STAGES[cart_stage] if cart_stage < CART_STAGES.size() else {}


func why_not_build(camp: Campaign) -> String:
	var stage := next_stage()
	if stage.is_empty():
		return "The cart is finished"
	for id in stage.need:
		if camp.stash.count(id) < int(stage.need[id]):
			return "Needs %d %s" % [int(stage.need[id]), ItemDb.display_name(id)]
	return ""


func build_next(camp: Campaign) -> bool:
	if why_not_build(camp) != "":
		return false
	var stage := next_stage()
	for id in stage.need:
		camp.stash.take(id, int(stage.need[id]))
	cart_stage += 1
	camp.note("The cart's %s is built." % str(stage.name).to_lower())
	return true
