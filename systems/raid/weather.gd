class_name Weather
extends RefCounted
## The sky over a raid and the day's word from the hills. Both come from the day and the map,
## so everyone in a party sees the same and can read them before choosing where to go.
##   sight: how far enemies see you (×)    fog: fog density in the 3D world (×)
##   sun, sky_light: direct sunlight and light from the whole sky (×): under cloud the light comes
##   from everywhere, so shadows are soft. cover: how much of the sky is cloud (greys it)

const KINDS := {
	"overcast": {"name": "Overcast", "sight": 1.0, "fog": 1.0, "sun": 0.45, "sky_light": 2.0, "cover": 0.86, "text": "A plain grey day."},
	"rain": {"name": "Rain", "sight": 0.85, "fog": 1.2, "sun": 0.3, "sky_light": 1.85, "cover": 0.95, "text": "Steps are muffled; men see and hear less."},
	"fog": {"name": "Fog", "sight": 0.6, "fog": 2.2, "sun": 0.25, "sky_light": 1.85, "cover": 0.9, "text": "Nobody sees far, you included."},
	"clear": {"name": "Clear", "sight": 1.2, "fog": 0.75, "sun": 1.25, "sky_light": 1.0, "cover": 0.42, "text": "Long sight. You will be seen from far off."},
}
const WEIGHTS := {"overcast": 3.0, "rain": 3.0, "fog": 1.5, "clear": 1.5}

const EVENTS := {
	"none": {"name": "", "text": ""},
	"muster": {"name": "A muster", "text": "More of the Host than usual, and newly paid: there is silver on them."},
	"fever": {"name": "Camp fever", "text": "Sickness among them. They are weaker for it."},
	"hunt": {"name": "A hunting party", "text": "A band is walking the ground end to end."},
	"taken": {"name": "Folk taken", "text": "More villagers were roped and marched in last night. They can be cut loose."},
	"wolves": {"name": "Wolves", "text": "A pack has come down out of the high wood. Expect them where you do not expect men."},
}
const EVENT_WEIGHTS := {"none": 32.0, "muster": 13.0, "fever": 13.0, "hunt": 13.0, "taken": 15.0, "wolves": 12.0}


static func for_day(map_id: String, day: int) -> String:
	var d := Dice.new(hash([map_id, day, "weather"]))
	return d.pick_weighted(WEIGHTS.keys(), WEIGHTS.values())


## Day one is always quiet: the player is still learning the ground.
static func event_for_day(map_id: String, day: int) -> String:
	if day < 2:
		return "none"
	var d := Dice.new(hash([map_id, day, "event"]))
	return d.pick_weighted(EVENT_WEIGHTS.keys(), EVENT_WEIGHTS.values())
