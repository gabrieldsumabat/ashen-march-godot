class_name AimTarget
extends RefCounted
## What E would act on: a door, a thing to search, a captive to cut loose, a man of the holy war to
## speak with or its stores to burn. The HUD shows its label in its colour (RaidInteraction).

var kind := ""          # "door", "container", "captive", "warman" or "burn"
var id := ""            # the container's id, the captive's key, the side, the stores' name
var label := ""
var colour := Color.WHITE
var door: Door          # a door's
var at := Vector3.ZERO  # where the holy war's are aimed at
var reach := 0.0        # and how near, metres, they are acted on from


func _init(of_kind: String, of_id: String, said: String, in_colour: Color) -> void:
	kind = of_kind
	id = of_id
	label = said
	colour = in_colour
