class_name StyleStats
extends RefCounted
## How a gang's way of fighting (GangStyles) and a side's drill (FactionDb "guard_bonus") shift the
## numbers a man's rank gave him: a style leans on what his rank lets him do, never past it.
## A man's numbers are a dictionary of heavy_chance, feint, parry_skill, pace and skill.

const MOST_PARRY := 0.9       # no drill makes a parry surer than this
const MOST_SKILL := 0.95      # nor a guard that comes up more often than this


## His numbers after his gang's style. Its heavies are his whatever his rank (the user, 2026-12-02: the
## brutes swing heavies though they are no better than levies); only a cunning man (one with feints
## and parries) takes a style's feints and parries.
static func styled(numbers: Dictionary, style: Dictionary, cunning: bool) -> Dictionary:
	var out := numbers.duplicate()
	out.heavy_chance = maxf(float(out.heavy_chance), float(style.heavy))
	if cunning:
		out.feint = maxf(float(out.feint), float(style.feint))
		out.parry_skill = minf(MOST_PARRY, float(out.parry_skill) + float(style.parry))
	out.pace = float(out.pace) * float(style.pace)
	return out


## His numbers after his side's drill: his guard comes up more often, and a cunning man parries
## better.
static func drilled(numbers: Dictionary, bonus: float, cunning: bool) -> Dictionary:
	var out := numbers.duplicate()
	if bonus <= 0.0:
		return out
	out.skill = minf(MOST_SKILL, float(out.skill) + bonus)
	if cunning:
		out.parry_skill = minf(MOST_PARRY, float(out.parry_skill) + bonus)
	return out
