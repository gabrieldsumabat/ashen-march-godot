class_name RoadGoal
extends QuestGoal
## One of the road south's needs met, or all of them (Journey.readiness): "need" is "provisions",
## "medicine", "cart", "route" or "all".

const SAYS := {"provisions": "Provisions in the larder for everyone, ten days on the road",
	"medicine": "A medicine chest for the road", "cart": "The cart finished", "route": "A route past the Host's pickets",
	"all": "Everything the road south needs"}


func kind() -> String:
	return "road"


func icon() -> String:
	return "flag"


func have(o: Dictionary, camp: Campaign, _tally: int) -> int:
	if str(o.need) == "all":
		return 1 if camp.journey.can_depart(camp) else 0
	var v: Vector2i = camp.journey.readiness(camp)[str(o.need)]
	return 1 if v.x >= v.y else 0


func text(o: Dictionary) -> String:
	return str(SAYS.get(str(o.need), o.need))
