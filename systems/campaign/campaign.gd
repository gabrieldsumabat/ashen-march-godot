class_name Campaign
extends RefCounted
## The whole campaign between raids: you, the survivors in the cellar, the stash, the larder,
## the traders and quests, the factions, and the journey you are building toward.
## Story (decided 2026-11-26, retold 2026-12-07: Prologue.PAGES): you were a mercenary of the Grey
## Company, hired to defend Dunmere against the Duke. The Company was wiped out and you went to
## ground in the town's ruins. Now you forage with the survivors in the cellar, until there is
## enough for the long road south to your homeland, out of the Duke's reach.

const STASH_W := 10
const STASH_H := 44   # 24 until the bags grew (the user, 2026-12-06): the bigger hauls need somewhere to go
const PORTIONS_PER_MOUTH := 1.0
const STARTING_SURVIVORS := 4   # besides Maud
const STARTING_COIN := 150
const STARTING_LARDER := 12.0
const JOURNAL_LIMIT := 80          # lines kept, the oldest dropped first
## What you carry on the first day: enough physic to walk away from a bad first fight or two.
const STARTING_CARRIED := [["bandage", 3], ["salve", 1], ["salve", 1], ["ligature", 1]]
const STARTING_STASH := [["hatchet", 1], ["coif", 1], ["bandage", 3], ["ligature", 1], ["salve", 1], ["bread", 2], ["turnip", 2], ["ale", 1], ["waterskin", 1], ["willow", 2]]

var day := 1
var coin := STARTING_COIN
var larder := STARTING_LARDER
var stash := ItemGrid.new(STASH_W, STASH_H)
var overflow: Array[Item] = []   # rewards that didn't fit, waiting for room
var loadout := Loadout.new()
var survivors: Array = []        # [{"name", "joined"}]
var hungry_days := 0
var trade := TradeBook.new()
var quests := QuestLog.new()
var world := CampaignDirector.new()
var standing := Standing.new()     # with the Order of the White Hart and the Sultan's men
var progress := Progress.new()     # your level, skills and talents
var journey := Journey.new()
var works := CampWorks.new()
var flags := {"rescued": {}, "bosses": {}, "met": {"maud": true}}   # met: the traders who have introduced themselves
var stats := {"raids": 0, "extracted": 0, "died": 0, "kills": 0, "freed": 0}
var journal: Array[String] = []
var chronicle := Chronicle.new()   # what the camp hears of the world, told by the traders
var departed := false
var wounds := {}                 # body part -> share of its health left (missing: whole)
var last_outcome := ""          # how the last raid ended ("extracted", "died"): the traders remark on it
var mode := RunMode.SOFTCORE    # chosen when the campaign begins (RunMode)
var in_raid := false            # gone up and not yet back: saved so, so closing the game mid-raid is known
var fallen := {}                # a hardcore run's end: {"day", "map", "by", "how": "fell" or "quit"}

## What stays on you when you unload: what is for the ruins and of no use in the cellar.
const KEPT_ON_YOU := ["med", "key", "case"]


static func new_game(seed_value := 1, run_mode := RunMode.SOFTCORE) -> Campaign:
	var c := Campaign.new()
	c.mode = RunMode.valid(run_mode)
	var dice := Dice.new(seed_value)
	c.world.setup(dice.fork("world"))
	c.survivors.append({"name": "Maud", "joined": 1})
	var names := dice.shuffled(VillagerNames.NAMES)
	for i in STARTING_SURVIVORS:
		c.survivors.append({"name": names[i], "joined": 1})
	c.loadout.equip(Item.make("arming_sword"), "weapon")
	c.loadout.equip(Item.make("gambeson"), "body")
	c.loadout.equip(Item.make("rope_belt"), "belt")
	c.loadout.equip(Item.make("sack"), "pack")
	for pair in STARTING_CARRIED:
		c.loadout.add_carried(Item.make(pair[0], pair[1]))
	for pair in STARTING_STASH:
		c.stash.add(Item.make(pair[0], pair[1]))
	c.quests.roll_daily(c, dice.fork("daily1"))
	c.note("The Grey Company was wiped out before Dunmere. You got away south, and went to ground under the alehouse.")
	return c


func mouths() -> int:
	return survivors.size() + 1


func days_of_food() -> float:
	return larder / (mouths() * PORTIONS_PER_MOUTH)


func note(text: String) -> void:
	journal.append("Day %d: %s" % [day, text])
	if journal.size() > JOURNAL_LIMIT:
		journal.pop_front()


## Puts an item in the stash, or in the overflow if there's no room, so nothing is ever lost.
func receive(item: Item) -> void:
	if not stash.add(item):
		overflow.append(item)


## The trader here whom you have not met yet and who should introduce themself next; "" for none.
func next_to_meet() -> String:
	for tid: String in TraderDb.ORDER:
		if trade.is_unlocked(tid, self) and not has_met(tid):
			return tid
	return ""


func has_met(trader_id: String) -> bool:
	return (flags.get("met", {}) as Dictionary).has(trader_id)


func meet(trader_id: String) -> void:
	if not flags.get("met") is Dictionary:
		flags.met = {}
	flags.met[trader_id] = true


func has_seen_intro() -> bool:
	return flags.get("intro_seen", false) == true


func see_intro() -> void:
	flags.intro_seen = true

## For testing the weapons: one of every weapon (but the cellar's rough hatchet) into the stash,
## once a campaign (Game's --all-weapons). Returns how many came.
func give_every_weapon() -> int:
	if flags.get("every_weapon", false):
		return 0
	flags.every_weapon = true
	var n := 0
	for id: String in ItemDb.ITEMS:
		var d := ItemDb.def(id)
		if str(d.get("cat", "")) == "weapon" and not d.get("no_sale", false):
			receive(Item.make(id))
			n += 1
	return n


## The edge in most need of a whetstone: the weapon you carry or any in the stash, the dullest
## first (the browser version's whetstone at home); never armour, which Osric mends. Null if
## every edge is good.
func dullest_edge() -> Item:
	var best: Item = null
	var edges: Array = stash.items()
	edges.append(loadout.item_in("weapon"))
	for it in edges:
		if ItemUse.has_edge(it) and it.condition < ItemUse.SHARP and (best == null or it.condition < best.condition):
			best = it
	return best


## Puts an edge back with a whetstone from a grid: {"ok", "text"}.
func sharpen(stone: Item, from: ItemGrid) -> Dictionary:
	var edge := dullest_edge()
	if edge == null:
		return {"ok": false, "text": "Every edge you own is good."}
	var res := ItemUse.use(stone, null, null, edge)
	if res.ok and res.used_up:
		from.remove(stone)
	return {"ok": res.ok, "text": "Your %s: %s" % [edge.display_name().to_lower(), res.text] if res.ok else res.text}


## Every valuable in the stash and in what you carry sold, each to whoever here pays most (the
## browser version's "Sell all valuables"): never food, tools, building stuff or arms, nor anything
## a quest asks for, nor what the barters open now would take (TradeBook.barter_reserve). Returns
## {"sold": how many, "silver": paid}.
func sell_valuables() -> Dictionary:
	var sold := 0
	var silver := 0
	for s in _valuables_for_sale():
		var it: Item = s.item
		var paid := 0
		if int(s.n) >= it.count:
			paid = trade.sell(s.trader, it, s.grid, self)
		else:
			it.count -= int(s.n)
			coin += int(s.price)
			paid = int(s.price)
		if paid > 0:
			sold += int(s.n)
			silver += paid
	return {"sold": sold, "silver": silver}


## What selling every valuable would fetch, before you do it: {"count", "silver"}.
func valuables_worth() -> Dictionary:
	var n := 0
	var silver := 0
	for s in _valuables_for_sale():
		n += int(s.n)
		silver += int(s.price)
	return {"count": n, "silver": silver}


## The valuables that would be sold: [{"item", "grid", "n" (how many of its stack), "trader",
## "price"}]. The stash is looked through first, so what is kept back stays there.
func _valuables_for_sale() -> Array:
	var wanted := quests.wanted(self)
	var keep := trade.barter_reserve(self)
	var grids: Array[ItemGrid] = [stash]
	grids.append_array(loadout.all_grids())
	var out := []
	for g in grids:
		for it in g.items():
			if it.category() != "valuable" or it.id == "coin" or wanted.has(it.id):
				continue
			var kept := mini(int(keep.get(it.id, 0)), it.count)
			keep[it.id] = int(keep.get(it.id, 0)) - kept
			var n := it.count - kept
			if n <= 0:
				continue
			var offer := trade.best_offer(it if n == it.count else Item.make(it.id, n), self)
			if not offer.is_empty():
				out.append({"item": it, "grid": g, "n": n, "trader": offer.trader, "price": int(offer.price)})
	return out


## Whether unloading leaves it on you: medicine, keys and the key ring, drink (it is not larder
## food), and the whetstone.
static func stays_on_you(item: Item) -> bool:
	if item.category() in KEPT_ON_YOU or item.id == "whetstone":
		return true
	return item.category() == "food" and portions_in(item) <= 0.0


## What the cellar can use, out of your belt, pack and secure pouch into the stash (the browser
## version's "Unload hands, belt and pack"): food, materials, tools, valuables, spare arms and the
## like. What you wear stays, and so does what is for the ruins (stays_on_you). Returns how many
## things moved.
func unload_carried() -> int:
	var moved := 0
	for pair in _unloadable():
		if (pair[0] as ItemGrid).remove(pair[1]):
			receive(pair[1])
			moved += 1
	return moved


## How many things unloading would move.
func carried_count() -> int:
	return _unloadable().size()


## What unloading would move: [grid, item] pairs.
func _unloadable() -> Array:
	var out := []
	for g in loadout.all_grids():
		for it in g.items():
			if not stays_on_you(it):
				out.append([g, it])
	return out


func clear_overflow() -> int:
	var placed := 0
	for it in overflow.duplicate():
		if stash.add(it):
			overflow.erase(it)
			placed += 1
	return placed


# ------------------------------------------------------------------ the larder

static func portions_in(item: Item) -> float:
	return float(item.def().get("portions", 0)) * item.count


## Portions an item gives once Maud's Pot (the kitchen) has had its way with it.
func portions_for(item: Item) -> float:
	return portions_in(item) * works.food_mult()


## Moves food from a grid into the larder. Returns portions added (0 if it is not food).
func store_food(item: Item, from: ItemGrid) -> float:
	var p := portions_for(item)
	if p <= 0.0 or not from.remove(item):
		return 0.0
	larder += p
	return p


## The portions the stash's food would add to the larder. Drink (ale, water) has none: it is for
## the ruins.
func stash_portions() -> float:
	var total := 0.0
	for it in stash.items():
		total += portions_for(it)
	return total


func store_all_food() -> float:
	var total := 0.0
	for it in stash.items():
		if portions_in(it) > 0.0:
			total += store_food(it, stash)
	return total


# ------------------------------------------------------------------ after a raid

## Applies how a raid went (RaidAftermath). Returns lines for the summary screen.
func apply_raid_result(result: RaidResult) -> Array[String]:
	return RaidAftermath.apply(self, result)


## Nobody has the casket yet: not you, and Brother Anselm has not seen it to either side. It lies in
## a church only while the two sides fight over it there (RaidLaunch).
func casket_loose() -> bool:
	return world.church.casket_with == "" and owned("gilded_casket") == 0


## How many of an item you have: the stash, what you wear and carry, what waits for room.
func owned(item_id: String) -> int:
	var n := 0
	for it in stash.items() + loadout.all_items() + overflow:
		if it.id == item_id:
			n += it.count
	return n


## Brother Anselm sends a relic of yours to one side: it is gone, and they think better of you.
func send_relic(item: Item, side: String) -> bool:
	var worth := int(item.def().get("relic", 0))
	if worth <= 0 or not _give_up(item):
		return false
	standing.deed(side, worth)
	note("Sent %s to %s by Brother Anselm's hand." % [item.display_name(), Standing.name_of(side)])
	return true


## Brother Anselm sees the casket to one side: they owe you much, the other turns on you; the
## Sultan's men, their errand done, go home; the Order, the Sultan's men come on harder (ChurchWar).
func give_casket(side: String) -> bool:
	for it in stash.items() + loadout.all_items():
		if it.id == "gilded_casket" and _give_up(it):
			standing.casket_given(side)
			world.church.casket_with = side
			note("The casket went to %s. Brother Anselm took it there himself." % Standing.name_of(side))
			return true
	return false


## Takes an item out of the stash or your kit for good. False if it is in neither.
func _give_up(item: Item) -> bool:
	if stash.items().has(item):
		stash.remove(item)
		return true
	for g in loadout.all_grids():
		if g.items().has(item):
			g.remove(item)
			return true
	return false


# ------------------------------------------------------------------ the night

## Everyone eats, the world moves, and a new day starts (NightPasses). Returns the morning report.
func end_day(dice: Dice) -> Array[String]:
	return NightPasses.pass_night(self, dice)


## What the world did, as the camp hears it: into the Chronicle, each piece told by whoever would know.
func hear_the_world() -> void:
	for n in world.take_heard():
		chronicle.add(day, str(n.text), str(n.about), self)


# ------------------------------------------------------------------ wounds

func take_wounds(fractions: Dictionary, fell: bool) -> void:
	WoundCare.take(self, fractions, fell)


func is_hurt() -> bool:
	return not wounds.is_empty()


func hurt_points() -> int:
	return WoundCare.hurt_points(self)


func tender() -> String:
	return WoundCare.tender(self)


func tending_cost() -> int:
	return WoundCare.tending_cost(self)


func tend_all() -> bool:
	return WoundCare.tend_all(self)


## "" when you can pay this now, else what is short. A cost is {"silver": n, "stuff": {item id: n}}
## with either part optional; stuff comes out of the stash.
func can_afford(cost: Dictionary) -> String:
	var silver := int(cost.get("silver", 0))
	if coin < silver:
		return "Needs %d silver" % silver
	var stuff: Dictionary = cost.get("stuff", {})
	for id in stuff:
		if stash.count(id) < int(stuff[id]):
			return "Needs %d %s" % [int(stuff[id]), ItemDb.display_name(id)]
	return ""


## Sergeant Brand drills the habits out of you: every talent point back, for his price
## (Progress.retrain_cost). False if you have none to unlearn or not the silver.
func retrain() -> bool:
	var cost := progress.retrain_cost()
	if progress.spent() == 0 or can_afford({"silver": cost}) != "":
		return false
	coin -= cost
	progress.retrain()
	return true


## You lead them south, once the journey's needs are met (Journey.can_depart). False if not yet.
func set_out() -> bool:
	if departed or not journey.can_depart(self):
		return false
	departed = true
	return true


# ------------------------------------------------------------------ the run

## A hardcore run that has fallen is over: no more raids or days, only its memorial.
func is_over() -> bool:
	return not fallen.is_empty()


## Gone up into the ruins: saved so before the raid begins.
func going_up() -> void:
	in_raid = true


## The game was closed with you still in the ruins (found on loading): a hardcore run fell there;
## a softcore one loses nothing but that raid. Returns true if the run ended.
func left_in_the_ruins() -> bool:
	if not in_raid:
		return false
	in_raid = false
	if mode != RunMode.HARDCORE or is_over():
		return false
	stats.raids += 1
	stats.died += 1
	fallen = {"day": day, "map": "", "by": "", "how": RaidOutcome.QUIT}
	return true


# ------------------------------------------------------------------ saving

func to_dict() -> Dictionary:
	return CampaignSave.to_dict(self)


static func from_dict(d: Dictionary) -> Campaign:
	return CampaignSave.from_dict(d)
