class_name ProwlObjective
extends Objective
## A gang that lets others start the fights (the crows): it keeps to the dark, going quietly from one
## hiding place to the next and lying low at each, until the noise of a fight or a light near by draws
## it (RaidDirector.noises). Then it goes to fall on whoever is left standing (BanditNerve, Brawls) and
## strips the dead. With enough on it (LootObjective.done), it makes for a way out.

const KIND := "prowl"
const LIE_LOW := Vector2(25.0, 60.0)   # seconds it lies low at a hiding place
const HIDING_FROM := 30.0              # its hiding places are this far from any player
const SNEAK := 1.0                     # its pace between them: slower than a walk


func _init() -> void:
	kind = KIND


func step(band: Warband, dir: RaidDirector) -> void:
	band.looted_for += RaidDirector.STEP
	if LootObjective.done(band):
		band.set_objective(LeaveObjective.KIND)
		return
	var drawn := dir.noise_near(band.pos, band.faction)
	if drawn != Vector2.INF:
		if not band.has_dest or band.dest.distance_to(drawn) > Warband.ARRIVE:
			band.send(drawn, Warband.HURRY)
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
