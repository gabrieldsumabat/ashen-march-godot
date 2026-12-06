class_name GangBank
extends RefCounted
## What a gang's parties cost it and bring it (the user, 2026-12-03; docs/enemies-and-factions.md,
## "The gangs' economy"). A gang's bank, in silver, buys its parties; a party lives for one raid.
##   - a man costs a price for his rank and half the value of the kit his gang arms him with (on average,
##     by its kits' odds: a gang's kit is stolen or fenced, the user, 2026-12-04), so better men cost more
##   - a party carrying loot worth CASH_OUT of its own cost makes off with it (cashes_out): getting out
##     with its men alive is what pays
##   - a party that gets out by a way out brings its living men's cost back and twice what it looted;
##     one wiped out brings half what it had looted when its last man fell (never its own kit, and
##     what anyone strips from the bodies after changes nothing)
##   - a gang buys the best party it can afford with a third of its bank, never spending itself down
##     to its last two; with two left its lieutenant comes out with the cheapest, with one its boss
##   - a new gang starts with START_PARTIES of its cheapest; each night it pays UPKEEP of its bank, never
##     below that start; a gang that cannot pay for its cheapest party is broken

const RANK_PRICE := 50.0
const KIT_SHARE := 0.5         # a gang buys its kit stolen or fenced: at this share of its worth
const BASE_DISCOUNT := 0.3     # every gang buys its men this much under their price (the user, 2026-12-05); a style's own discount, if bigger, instead
const CASH_OUT := 0.3          # a party carrying this share of its own cost in loot makes off with it
const OUT_PAYS := 2.0          # times what a party looted, when it gets out
const WIPED_PAYS := 0.5        # and when it is wiped out
const START_PARTIES := 6       # a new gang's bank, in its cheapest parties
const KEEPS_BACK := 2          # parties it will not spend itself below by choice
const SPEND_SHARE := 1.0 / 3.0  # the most of its bank it spends on one party, by choice
const UPKEEP := 0.03           # of its bank a night
const BEST_WITHIN := 0.75      # it picks among the parties it can afford that cost at least this share of the dearest

const PARTY := "party"
const LIEUTENANT := "lieutenant"
const BOSS := "boss"

static var _parties := {}   # style -> its parties, cheapest first (parties)


## What one man of a gang of this style costs: his rank's price and his kit's worth on average, at
## the gang's price for it (KIT_SHARE). Every gang pays BASE_DISCOUNT less, a style with a bigger discount
## (GangStyles "discount": the brutes' half) that much less; full: the price before it.
static func man_price(unit: String, style_id: String, full := false) -> float:
	var kit: Dictionary = UnitKits.KITS.get(unit, {}).duplicate()
	kit.merge(GangStyles.kit_for(style_id, unit), true)
	var worth := 0.0
	for slot in kit:
		var total := 0.0
		var weights := 0.0
		for choice: Array in kit[slot]:
			var id := str(choice[0])
			weights += float(choice[1])
			if id != "":
				total += float(ItemDb.def(id).get("value", 0.0)) * float(choice[1])
		if weights > 0.0:
			worth += total / weights
	var price := RANK_PRICE * CombatRank.of(unit) + KIT_SHARE * worth
	return price if full else price * (1.0 - maxf(BASE_DISCOUNT, float(GangStyles.style(style_id).get("discount", 0.0))))


## What a party of these men costs a gang of this style.
static func party_cost(units: Array, style_id: String) -> float:
	var n := 0.0
	for u in units:
		n += man_price(str(u), style_id)
	return n


## Every party a gang of this style may field: each size it sends (one more for a style that grows,
## GangStyles.GROWS_BY), each mix of its roster within its cap on ranks. Cheapest first.
static func parties(style_id: String) -> Array:
	if _parties.has(style_id):
		return _parties[style_id]
	var s := GangStyles.style(style_id)
	var size: Array = s.size
	var most := int(size[1]) + (0 if int(size[0]) == int(size[1]) else GangStyles.GROWS_BY)
	var kinds: Array = (s.roster as Array).map(func(r: Array) -> String: return str(r[0]))
	var cap := int(s.get("ranks", 0))
	var out := []
	for n in range(int(size[0]), most + 1):
		_mixes(kinds, n, 0, [], cap, out)
	out.sort_custom(func(a: Array, b: Array) -> bool: return party_cost(a, style_id) < party_cost(b, style_id))
	_parties[style_id] = out
	return out


static func _mixes(kinds: Array, left: int, from: int, so_far: Array, cap: int, out: Array) -> void:
	if left == 0:
		var ranks := 0
		for u in so_far:
			ranks += CombatRank.of(str(u))
		if cap <= 0 or ranks <= cap:
			out.append(so_far.duplicate())
		return
	for i in range(from, kinds.size()):
		so_far.append(kinds[i])
		_mixes(kinds, left - 1, i, so_far, cap, out)
		so_far.pop_back()


## Its cheapest party's cost.
static func cheapest(style_id: String) -> float:
	var all := parties(style_id)
	return party_cost(all[0], style_id) if not all.is_empty() else INF


## A new gang's bank: START_PARTIES of its cheapest at the full price, so a gang with a discount
## starts with as much silver as without and its men go further.
static func start(style_id: String) -> float:
	var all := parties(style_id)
	if all.is_empty():
		return 0.0
	var n := 0.0
	for u in all[0]:
		n += man_price(str(u), style_id, true)
	return START_PARTIES * n


## How many of its cheapest parties a bank still buys.
static func parties_left(bank: float, style_id: String) -> int:
	return floori(bank / cheapest(style_id) + 0.0001)


## What a gang sends next: {"units", "cost", "lead": PARTY, LIEUTENANT or BOSS}, or {} if it cannot pay
## for a party. With KEEPS_BACK or fewer parties left its leaders come out with its cheapest (the
## lieutenant at two, the boss at one); before that it buys the best it can with SPEND_SHARE of its
## bank, never going below them.
static func choose(style_id: String, bank: float, dice: Dice) -> Dictionary:
	var all := parties(style_id)
	var left := parties_left(bank, style_id)
	if all.is_empty() or left < 1:
		return {}
	if left <= KEEPS_BACK:
		return {"units": all[0], "cost": party_cost(all[0], style_id), "lead": BOSS if left == 1 else LIEUTENANT}
	var spend := minf(bank * SPEND_SHARE, bank - KEEPS_BACK * cheapest(style_id))
	var fits := all.filter(func(p: Array) -> bool: return party_cost(p, style_id) <= spend + 0.0001)
	var dearest := party_cost(fits[-1], style_id)
	var best := fits.filter(func(p: Array) -> bool: return party_cost(p, style_id) >= dearest * BEST_WITHIN)
	var pick: Array = dice.pick(best)
	return {"units": pick, "cost": party_cost(pick, style_id), "lead": PARTY}


## What a party looted in the raid: its sacks, never the kit it came in.
static func haul(b: Warband) -> float:
	var n := 0.0
	for it in b.loot:
		n += it.value()
	return n


## What a party that got out brings its gang: its living men's cost and twice its haul.
static func got_out(b: Warband) -> float:
	var back := 0.0
	for i in mini(b.prices.size(), b.alive.size()):
		if b.alive[i]:
			back += b.prices[i]
	return back + OUT_PAYS * haul(b)


## What a party wiped out brings its gang: half its haul.
static func wiped_out(b: Warband) -> float:
	return WIPED_PAYS * haul(b)


## A night's upkeep: its bank after it, never below a new gang's.
static func after_upkeep(bank: float, style_id: String) -> float:
	return maxf(minf(bank, start(style_id)), bank * (1.0 - UPKEEP))


## Whether a bank can no longer pay for a party: the gang is broken.
static func broke(bank: float, style_id: String) -> bool:
	return parties_left(bank, style_id) < 1


## What a party cost its gang: the men it bought (0 for a party it did not buy).
static func cost_of(b: Warband) -> float:
	var n := 0.0
	for p in b.prices:
		n += p
	return n


## Whether a party carries enough to make off with it: loot worth CASH_OUT of what it cost.
static func cashes_out(b: Warband) -> bool:
	var cost := cost_of(b)
	return cost > 0.0 and haul(b) >= CASH_OUT * cost
