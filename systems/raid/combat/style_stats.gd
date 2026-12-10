class_name StyleStats
extends RefCounted
## How a gang's way of fighting (GangStyles) and a side's drill (FactionDb "guard_bonus") shift the
## numbers a man's rank gave him (FightNumbers): a style leans on what his rank lets him do, never
## past it.


## His numbers after his gang's style. Its heavies are his whatever his rank (the user, 2026-12-02: the
## brutes swing heavies though they are no better than levies); only a cunning man (one with feints
## and parries) takes a style's feints and parries.
static func styled(numbers: FightNumbers, style: Dictionary, cunning: bool) -> FightNumbers:
	var out := numbers.copy()
	out.heavy_chance = maxf(out.heavy_chance, float(style.heavy))
	if cunning:
		out.feint = maxf(out.feint, float(style.feint))
		out.parry_skill = FightNumbers.parry_with(out.parry_skill, float(style.parry))
	out.pace = out.pace * float(style.pace)
	return out


## His numbers after his side's drill: his guard comes up more often, and a cunning man parries
## better.
static func drilled(numbers: FightNumbers, bonus: float, cunning: bool) -> FightNumbers:
	var out := numbers.copy()
	if bonus <= 0.0:
		return out
	out.skill = FightNumbers.skill_with(out.skill, bonus)
	if cunning:
		out.parry_skill = FightNumbers.parry_with(out.parry_skill, bonus)
	return out
