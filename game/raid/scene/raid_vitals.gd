class_name RaidVitals
extends RefCounted
## Hunger and thirst in a running raid: they drain with the seconds (faster at a run), slow your
## breath and weaken your limbs as they empty, and you are told the moment each runs out.

const SPRINT_HUNGER := 2.0         # how much faster a run empties you of food and water
const STARVING := "You are starving: your breath is half what it was, and slow to come back. Eat something."
const PARCHED := "You are parched, and your limbs are weakening. Drink something."

var scene: RaidScene
var _empty := {}          # "energy" / "water" -> run out (told once each time it happens)


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


func tick(dt: float) -> void:
	var player := scene.player
	var vitals := scene.vitals
	vitals.tick(dt * (SPRINT_HUNGER if player.sprinting else 1.0), player.body.ruined("belly"))
	player.stamina_regen_mult = vitals.breath_recovery_mult()   # hunger and thirst slow it; a load slows only your feet (Burden)
	player.max_stamina = player.full_breath * vitals.breath_cap_mult()   # starving: half your breath
	player.stamina = minf(player.stamina, player.max_stamina)
	var thirst := vitals.thirst_per_second() * dt
	if thirst > 0.0 and not player.dead:
		for limb in Body.LIMBS:
			player.body.hurt(limb, thirst)


## The moment you run out of food or water, what it costs you, once each time.
func tell() -> void:
	for which: String in ["energy", "water"]:
		var empty := scene.vitals.level(which) == "empty"
		if empty and not _empty.get(which, false):
			scene.hud.notice(STARVING if which == "energy" else PARCHED, "bad")
		_empty[which] = empty
