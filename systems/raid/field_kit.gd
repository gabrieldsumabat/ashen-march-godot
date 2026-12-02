class_name FieldKit
extends RefCounted
## What a man of the enemy carries to dress his own wounds, and what he reaches for once a fight is
## over (never in one): every man a bandage or two, some a pot of goose-grease salve, shared in the
## party (lend). A bleed first, as you would (Body.needs); then the salve for his hurts. A party
## whose knight or boss is hurt past what any of them can mend leaves the map (must_leave). What a
## man has not used is on his body for whoever searches it.

const BANDAGES := Vector2i(1, 2)
const SALVE_CHANCE := 0.35
const INJURED := 0.75   # a man with less than this share of his body left is hurt enough to see to


## A man's kit of dressings, rolled.
static func roll(dice: Dice) -> Array[Item]:
	var out: Array[Item] = []
	var bandage := Item.make("bandage")
	bandage.count = dice.range_i(BANDAGES.x, BANDAGES.y)
	out.append(bandage)
	if dice.chance(SALVE_CHANCE):
		out.append(Item.make("salve"))
	return out


## What he reaches for now, his most pressing wound first (Body.needs), or null: nothing he carries
## would help.
static func pick(meds: Array[Item], body: Body) -> Item:
	for need in body.needs():
		for it in meds:
			if it.count > 0 and (it.def().get("fx", {}) as Dictionary).has(need) and ItemUse.problem(it, body) == "":
				return it
	return null


## Whether a man is out of the fight, so that he may see to himself: his party has been called off
## (it beat its foes, or lost you and gave up the search). Never between two foes of one fight.
static func may_dress(engaged: bool) -> bool:
	return not engaged


## Whether a man is hurt enough to need seeing to: bleeding, or less than INJURED of him left.
static func injured(body: Body) -> bool:
	var b := body.bleeding()
	return b.x + b.y > 0 or body.total() < body.total_max() * INJURED


## What a man who has something for this body's wound hands over to its owner, taken out of his own
## (from): one bandage off a stack, or the whole pot of salve. Null if he has nothing for it.
static func lend(body: Body, from: Array[Item]) -> Item:
	var it := pick(from, body)
	if it == null:
		return null
	if it.count > 1:
		it.count -= 1
		var one := Item.make(it.id)
		one.count = 1
		return one
	from.erase(it)
	return it


## Whether a party must make for the way out: none of it is in a fight (party_engaged: the party, or
## any man of it, still set on someone), its knight or its boss (body) is hurt, and nothing any of
## them carries (party_meds) would help him.
static func must_leave(body: Body, party_meds: Array[Item], party_engaged := false) -> bool:
	return not party_engaged and injured(body) and pick(party_meds, body) == null
