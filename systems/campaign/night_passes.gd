class_name NightPasses
extends RefCounted
## The night at the cellar: everyone eats or goes hungry, wounds mend, the world moves on, and
## something happens at the door.

const HUNGRY_DAYS_BEFORE_LOSS := 3
const FOOD_SHORT_MOUTHS := 2          # days of food (in mouths) under which the larder is called short
const CAMP_RAID_CHANCE := 0.1
const CAMP_RAID_FOOD := 3.0
const CAMP_RAID_SILVER := 25
const RATS_CHANCE := 0.17
const RATS_NEED_LARDER := 1.0
const RATS_SPOIL := 1.0
const QUIET_NIGHTS := ["A quiet night. Rain on the trapdoor.", "Someone cried in their sleep. No one said who.",
	"Maud told the story of the miller's wife and the bishop. Even you laughed.", "Frost on the inside of the trapdoor by morning.",
	"Wind in the chimney stack all night, like a host passing.", "A fox barked on the green half the night."]


## Everyone eats, the world moves, and a new day starts. Returns the morning report.
static func pass_night(c: Campaign, dice: Dice) -> Array[String]:
	var lines: Array[String] = []
	c.day += 1
	_feed(c, lines)
	WoundCare.heal_overnight(c, c.hungry_days == 0, lines)
	for it in c.works.morning_yield(c.day):
		c.receive(it)
		lines.append("The herb bed gave a %s this morning." % it.display_name().to_lower())
	c.trade.new_day()
	c.quests.roll_daily(c, dice.fork("daily"))
	lines.append_array(c.world.advance_day(c.day, dice.fork("world"), c.war.gone))
	c.hear_the_world()
	lines.append_array(Bounties.update(c))
	_night_event(c, dice.fork("night"), lines)
	for arrival in TraderDb.arriving_on(c.day):
		lines.append(arrival)
		c.chronicle.add(c.day, arrival, "cellar", c)
	for l in lines:
		c.note(l)
	return lines


static func _feed(c: Campaign, lines: Array[String]) -> void:
	var need := c.mouths() * Campaign.PORTIONS_PER_MOUTH
	if c.larder >= need:
		c.larder -= need
		c.hungry_days = 0
		lines.append("Everyone ate. %d portions left: %.1f days." % [int(c.larder), c.days_of_food()])
	else:
		c.larder = 0.0
		c.hungry_days += 1
		lines.append("The larder ran out. Nobody ate their fill.")
		if c.hungry_days >= HUNGRY_DAYS_BEFORE_LOSS and c.survivors.size() > 1:
			var gone: Dictionary = c.survivors.pop_back()
			c.hungry_days = 0
			lines.append("%s left in the night, to take their chances on the road alone." % gone.name)
	if c.larder < c.mouths() * FOOD_SHORT_MOUTHS:
		lines.append("Food is short.")


static func _night_event(c: Campaign, dice: Dice, lines: Array[String]) -> void:
	var r := dice.range_f(0.0, 1.0)
	var raid_chance := CAMP_RAID_CHANCE * c.works.night_raid_mult()
	if r < raid_chance:
		var food := minf(c.larder, CAMP_RAID_FOOD)
		var silver := mini(c.coin, CAMP_RAID_SILVER)
		c.larder -= food
		c.coin -= silver
		lines.append("Men found the cellar door in the night. They took %d portions and %d silver before you drove them off." % [int(food), silver])
	elif r < raid_chance + RATS_CHANCE and c.larder >= RATS_NEED_LARDER:
		c.larder -= RATS_SPOIL
		lines.append("Rats in the larder. One portion spoiled.")
	else:
		lines.append(str(dice.pick(QUIET_NIGHTS)))
