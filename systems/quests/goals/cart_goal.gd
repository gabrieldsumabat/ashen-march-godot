class_name CartGoal
extends QuestGoal
## Build the journey's cart to a given stage (Journey).


func kind() -> String:
	return "cart"


func icon() -> String:
	return "wheel"


func have(_o: Dictionary, camp: Campaign, _tally: int) -> int:
	return camp.journey.cart_stage


func text(o: Dictionary) -> String:
	return "Build the cart (%d of %d)" % [need(o), Journey.CART_STAGES.size()]
