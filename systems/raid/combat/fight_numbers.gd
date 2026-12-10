class_name FightNumbers
extends RefCounted
## The numbers of a man's fighting that his rank gives him and his gang's style, his side's drill
## and his leader lean on (StyleStats, Muster), and the caps nothing leans them past.

const MOST_PARRY := 0.9       # no drill makes a parry surer than this
const MOST_SKILL := 0.95      # nor a guard that comes up more often than this

var heavy_chance := 0.0       # the share of his blows that are heavy
var feint := 0.0              # the share of his heavies he feints
var parry_skill := 0.0        # his chance to time a parry
var pace := 1.0               # how fast he swings
var skill := 0.0              # how often his guard comes up to a blow he sees coming


func _init(heavy := 0.0, feints := 0.0, parry := 0.0, swings := 1.0, guard := 0.0) -> void:
	heavy_chance = heavy
	feint = feints
	parry_skill = parry
	pace = swings
	skill = guard


func copy() -> FightNumbers:
	return FightNumbers.new(heavy_chance, feint, parry_skill, pace, skill)


## A guard's skill with more added, never past MOST_SKILL.
static func skill_with(guard: float, bonus: float) -> float:
	return minf(MOST_SKILL, guard + bonus)


## A parry's skill with more added, never past MOST_PARRY.
static func parry_with(parry: float, bonus: float) -> float:
	return minf(MOST_PARRY, parry + bonus)
