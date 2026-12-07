class_name Journey
extends RefCounted
## The goal: enough supplies for everyone to survive the long road to safer lands.
## You need provisions for every mouth for the whole road, a cart, and a route past the Host's
## pickets. The cart is built from four parts (the user, 2026-12-06), each a thing you have to
## break into a place of the map to get: one for each kind of place, so building it takes you
## everywhere once. A part turns up where it lies ("from": MapDb "extras") until you have it.
## Once the cart is built and the rest is ready, the last mission is played (not made yet).

const DAYS_ON_ROAD := 10
const CART_STAGES := [
	{"name": "Frame", "need": {"cart_frame": 1}, "from": "the barn of St Osyth's Abbey"},
	{"name": "Axle", "need": {"cart_axle": 1}, "from": "the quarrymen's sheds at Rock Woods"},
	{"name": "Wheels", "need": {"cart_wheels": 1}, "from": "the Fortified Outpost"},
	{"name": "Ironwork", "need": {"cart_fittings": 1}, "from": "the smithy in Aldric's Hold"},
]

var cart_stage := 0


func provisions_needed(camp: Campaign) -> int:
	return camp.mouths() * DAYS_ON_ROAD


## Each requirement as [have, need]; the UI colours each line by whether it is met.
func readiness(camp: Campaign) -> Dictionary:
	return {
		"provisions": Vector2i(int(camp.larder), provisions_needed(camp)),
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


## The parts you need look for no longer, {item id: true}: those built into the cart, and those
## lying in the stash for their turn. They are not to be found up there again.
func parts_in_hand(camp: Campaign) -> Dictionary:
	var out := {}
	for i in CART_STAGES.size():
		for id: String in CART_STAGES[i].need:
			if i < cart_stage or camp.stash.count(id) > 0:
				out[id] = true
	return out


func why_not_build(camp: Campaign) -> String:
	var stage := next_stage()
	if stage.is_empty():
		return "The cart is finished"
	for id in stage.need:
		if camp.stash.count(id) < int(stage.need[id]):
			return "Needs the %s, from %s" % [ItemDb.display_name(id).to_lower(), stage.from]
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
