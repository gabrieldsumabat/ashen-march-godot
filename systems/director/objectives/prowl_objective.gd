class_name ProwlObjective
extends Objective
## A gang that lets others start the fights (the crows): it keeps to the dark, going quietly from one
## house to the next, through each for what its kind comes for (LootObjective.go_on) and lying low
## there after, until the noise of a fight or a light near by draws it (RaidDirector.noises). Then
## it goes to fall on whoever is left standing (BanditNerve, Brawls) and strips the dead. With
## enough on it (LootObjective.done), it makes for a way out. With no house left to it, it goes
## from one hiding place to the next, as it did all raid until 2026-12-07, when a prowling party
## never went through a house and came home, or died, with nothing.

const KIND := "prowl"
const LIE_LOW := Vector2(25.0, 60.0)   # seconds it lies low at a hiding place
const HIDING_FROM := 30.0              # its hiding places are this far from any player
const SNEAK := 1.0                     # its pace between them: slower than a walk


var _houses := LootObjective.new()


func _init() -> void:
	kind = KIND
	_houses.pace = SNEAK


func step(band: Warband, dir: RaidDirector) -> void:
	band.looted_for += RaidDirector.STEP
	if LootObjective.done(band):
		band.set_objective(LeaveObjective.KIND)
		return
	var drawn := dir.noise_near(band.pos, band.faction)
	if drawn != Vector2.INF:
		band.target_container = ""   # the house it was making for can wait
		if not band.has_dest or band.dest.distance_to(drawn) > Warband.ARRIVE:
			band.send(drawn, Warband.HURRY)
		return
	if _goes_through_a_house(band, dir):
		return
	if band.has_dest and not band.arrived():
		return
	if band.has_dest:
		band.has_dest = false
		band.wait = dir.dice.range_f(LIE_LOW.x, LIE_LOW.y)
	if band.wait > 0.0:
		band.wait -= RaidDirector.STEP
		return
	var hides := dir.post_points().filter(func(p: Vector2) -> bool: return not dir.near_player(p, HIDING_FROM))
	band.send(dir.dice.pick(hides if not hides.is_empty() else dir.patrol_points()), SNEAK)


## It makes quietly for the nearest house that keeps what it came for, goes through it and lies low
## there (LIE_LOW) before the next. False when there is no house left it may go through.
func _goes_through_a_house(band: Warband, dir: RaidDirector) -> bool:
	var was_at := band.target_container
	if not _houses.go_on(band, dir):
		return false
	if was_at != "" and band.target_container == "":
		band.wait = dir.dice.range_f(LIE_LOW.x, LIE_LOW.y)
	return true
