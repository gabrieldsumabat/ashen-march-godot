class_name PlayerLearning
extends PlayerPart
## What the player takes into a raid from Progress (levels, skills, talents) and what living teaches
## in turn: skills grow by use, hardiness from being hurt, fieldcraft from moving low and unseen
## near men who would kill you, and Hard to Kill keeps you alive once.

const SNEAK_NEAR := 10.0       # moving crouched this near a man who has not seen you teaches fieldcraft
const SNEAK_EVERY := 1.0       # seconds between looks for a man who has not seen you
const HARDINESS_PER_HEALTH := 0.08
const FIELDCRAFT_PER_SNEAK := 0.15
const SLIVER := 0.05           # the share of a part's health Hard to Kill leaves

var progress: Progress = null   # your levels, skills and talents (a raid sets it: take_up)
var cheated := false
var last_health := -1.0
var sneak_t := 0.0


## What you have learned, taken into a raid (Progress.mods): more breath and quicker breath back, a
## steadier stance on the guard, a longer riposte, strength that makes light of a load.
func take_up(p: Progress) -> void:
	progress = p
	you.mods = p.mods()
	you.full_breath = BreathRules.BREATH + float(you.mods.breath)
	you.max_stamina = you.full_breath
	you.stamina = you.max_stamina
	you.breath_back_mult = float(you.mods.breath_back)
	you.rocked_mult = float(you.mods.rocked)
	you.riposte_bonus = float(you.mods.riposte)
	you.free_kg = float(you.mods.free_kg)


## Points into a skill by use (Progress): you are told when it grows.
func gain(skill: String, pts: float) -> void:
	if progress == null:
		return
	var up := progress.add_skill(skill, pts)
	if up != "":
		you.say(up)


## Hard to Kill: once a raid, a blow that would kill you leaves you on a sliver of the part it hit.
func cheats_death() -> bool:
	if cheated or not you.mods.get("hard_to_kill", false) or you.body == null:
		return false
	cheated = true
	for p in ["head", "chest"]:
		if float(you.body.hp[p]) <= 0.0:
			you.body.hp[p] = float(you.body.max_hp[p]) * SLIVER
	you.say("You should be dead")
	return true


## Hardiness grows from being hurt and living; fieldcraft from moving low and unseen near men who
## would kill you (a second at a time, within SNEAK_NEAR of one who has not seen you).
func live(dt: float) -> void:
	if progress == null or you.dead:
		return
	if last_health >= 0.0 and you.health < last_health:
		gain("hardiness", (last_health - you.health) * HARDINESS_PER_HEALTH)
	last_health = you.health
	sneak_t += dt
	if sneak_t < SNEAK_EVERY:
		return
	sneak_t = 0.0
	if not you.crouching:
		return
	for f in you.get_tree().get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.dead and not r.engaged and not r.sees_target and r.global_position.distance_to(you.global_position) < SNEAK_NEAR:
			gain("fieldcraft", FIELDCRAFT_PER_SNEAK)
			return
