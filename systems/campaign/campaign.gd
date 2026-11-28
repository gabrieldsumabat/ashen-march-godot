class_name Campaign
extends RefCounted
## The whole campaign between raids: you, the survivors in the cellar, the stash, the larder,
## the traders and quests, the factions, and the journey you are building toward.
## Story (decided 2026-11-26): you were a mercenary of the Grey Company. The company lost a battle
## and you fled into a ruined village being looted. Now you protect its survivors and forage, until
## there is enough to survive a long journey to safer lands.

const STASH_W := 10
const STASH_H := 24
const PORTIONS_PER_MOUTH := 1.0
const HUNGRY_DAYS_BEFORE_LOSS := 3
const STARTING_SURVIVORS := 4   # besides Maud
const CAMP_RAID_CHANCE := 0.1
const HEAL_PER_NIGHT := 0.35        # of each part's health, on a full belly
const HEAL_HUNGRY := 0.4            # how much of that heals on an empty one
const TENDING_PER_POINT := {"maud": 0.6, "anselm": 0.4}   # silver for each point of health mended at camp, by who tends you
const RANSOM_SHARE := 1.0 / 3.0     # of the purse, when the Order of the White Hart takes you

var day := 1
var coin := 150
var larder := 12.0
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
	# enough physic on you to walk away from a bad first fight or two
	for pair in [["bandage", 3], ["salve", 1], ["salve", 1], ["ligature", 1]]:
		c.loadout.add_carried(Item.make(pair[0], pair[1]))
	for pair in [["hatchet", 1], ["coif", 1], ["bandage", 3], ["ligature", 1], ["salve", 1], ["bread", 2], ["turnip", 2], ["ale", 1], ["waterskin", 1], ["willow", 2]]:
		c.stash.add(Item.make(pair[0], pair[1]))
	c.quests.roll_daily(c, dice.fork("daily1"))
	c.note("The Grey Company broke at the river. You ran with the rest, and stopped running in Dunmere.")
	return c


func mouths() -> int:
	return survivors.size() + 1


func days_of_food() -> float:
	return larder / (mouths() * PORTIONS_PER_MOUTH)


func note(text: String) -> void:
	journal.append("Day %d: %s" % [day, text])
	if journal.size() > 80:
		journal.pop_front()


## Puts an item in the stash, or in the overflow if there's no room, so nothing is ever lost.
func receive(item: Item) -> void:
	if not stash.add(item):
		overflow.append(item)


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


## What stays on you when you unload: what is for the ruins and of no use in the cellar.
const KEPT_ON_YOU := ["med", "key", "case"]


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

## Applies how a raid went: gear lost or brought home, silver banked, quest progress, a trader
## brought home. Returns lines for the summary screen.
func apply_raid_result(result: RaidResult) -> Array[String]:
	var lines: Array[String] = []
	in_raid = false
	if RunMode.ends_run(mode, result):
		fallen = {"day": day, "map": result.map_id, "by": result.killed_by, "how": "fell"}
	stats.raids += 1
	last_outcome = result.outcome
	stats.kills += result.kills.size()
	for k in result.kills:
		if str(k.get("boss", "")) != "":
			flags.bosses[k.boss] = true
			if FactionDb.BOSSES.has(k.boss):
				chronicle.add(day, "%s is dead. The hills are already saying who did it." % FactionDb.BOSSES[k.boss].name, "deeds", self)
	if result.outcome == "died" and result.killed_by == "order":
		stats.died += 1
		var ransom := ransomed()
		lines.append("The Order of the White Hart took you for ransom. They kept the silver you carried and %d from the purse, and sent you home in your own kit." % ransom)
		note("The White Hart sold me back to my own people.")
	elif result.outcome == "died" and is_over():
		stats.died += 1
		loadout.lose_all_but_pouch()
		lines.append("You fell in the ruins, and nobody carried you back. Your march ends here.")
	elif result.outcome == "died":
		stats.died += 1
		loadout.lose_all_but_pouch()
		lines.append("You fell. They carried you back, but everything you had on you is gone.")
		note("I did not come back on my own feet.")
	else:
		stats.extracted += 1
		var banked := bank_coins()
		if banked > 0:
			lines.append("%d silver counted into the purse." % banked)
		if result.toll > 0:
			coin = maxi(0, coin - result.toll)
			lines.append("Paid %d silver for the way out." % result.toll)
		if result.key_used != "" and loadout.use_key(result.key_used):
			lines.append("The %s stays in the lock of the way out." % ItemDb.display_name(result.key_used))
		for f in result.freed:
			stats.freed += 1
			flags.rescued[f.id] = true
			lines.append("%s is free and back at the cellar." % f.name)
			chronicle.add(day, "%s is home, and the cellar is the better for it." % f.name, "cellar", self)
		note("Came back alive from %s." % MapDb.get_map(result.map_id).get("name", result.map_id))
	lines.append_array(_church_deeds(result))
	lines.append_array(progress.after_raid(result))
	lines.append_array(quests.apply_raid(result, self))
	lines.append_array(world.on_raid(result, result.searched, Dice.new(hash([day, result.map_id, "gangs"]))))
	_hear_the_world()
	return lines


## What the raid did to your standing with the two sides at the church: the men of each you killed,
## the casket lifted from under their eyes, a fall to one of them (Standing).
func _church_deeds(result: RaidResult) -> Array[String]:
	var lines: Array[String] = []
	for side in Standing.SIDES:
		var n := result.kills.filter(func(k: Dictionary) -> bool: return k.faction == side).size()
		lines.append_array(standing.killed(side, n))
	for e: Dictionary in result.chronicle:
		if e.kind == "casket":
			standing.lifted_under_guard(str(e.from))
			lines.append("%s saw you take the casket. There is no making that good." % Wording.sentence(Standing.name_of(str(e.from))))
			chronicle.add(day, "%s are telling everyone who took the casket from under their noses." % Wording.sentence(Standing.name_of(str(e.from))), "church", self)
	if result.outcome == "died" and result.killed_by in Standing.SIDES:
		standing.deed(result.killed_by, Standing.FELL)
	return lines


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


## Taken by the Order of the White Hart: they keep the silver you carry and a third of the purse at
## home as your ransom, and leave you your kit. Returns what they took from the purse.
func ransomed() -> int:
	for g in loadout.all_grids():
		for it in g.items():
			if it.id == "coin":
				g.remove(it)
	var ransom := ceili(coin * RANSOM_SHARE)
	coin -= ransom
	return ransom


## Silver found in a raid goes into the purse.
func bank_coins() -> int:
	var got := 0
	for g in loadout.all_grids():
		got += g.count("coin")
		g.take("coin", g.count("coin"))
	coin += got
	return got


# ------------------------------------------------------------------ the night

const QUIET_NIGHTS := ["A quiet night. Rain on the trapdoor.", "Someone cried in their sleep. No one said who.",
	"Maud told the story of the miller's wife and the bishop. Even you laughed.", "Frost on the inside of the trapdoor by morning.",
	"Wind in the chimney stack all night, like a host passing.", "A fox barked on the green half the night."]


## Everyone eats, the world moves, and a new day starts. Returns the morning report.
func end_day(dice: Dice) -> Array[String]:
	var lines: Array[String] = []
	day += 1
	var need := mouths() * PORTIONS_PER_MOUTH
	if larder >= need:
		larder -= need
		hungry_days = 0
		lines.append("Everyone ate. %d portions left: %.1f days." % [int(larder), days_of_food()])
	else:
		larder = 0.0
		hungry_days += 1
		lines.append("The larder ran out. Nobody ate their fill.")
		if hungry_days >= HUNGRY_DAYS_BEFORE_LOSS and survivors.size() > 1:
			var gone: Dictionary = survivors.pop_back()
			hungry_days = 0
			lines.append("%s left in the night, to take their chances on the road alone." % gone.name)
	if larder < mouths() * 2:
		lines.append("Food is short.")
	_heal_overnight(hungry_days == 0, lines)
	for it in works.morning_yield(day):
		receive(it)
		lines.append("The herb bed gave a %s this morning." % it.display_name().to_lower())
	trade.new_day()
	quests.roll_daily(self, dice.fork("daily"))
	lines.append_array(world.advance_day(day, dice.fork("world")))
	_hear_the_world()
	lines.append_array(Bounties.update(self))
	_night_event(dice.fork("night"), lines)
	for arrival in TraderDb.arriving_on(day):
		lines.append(arrival)
		chronicle.add(day, arrival, "cellar", self)
	for l in lines:
		note(l)
	return lines


## What the world did, as the camp hears it: into the Chronicle, each piece told by whoever would know.
func _hear_the_world() -> void:
	for n in world.take_heard():
		chronicle.add(day, str(n.text), str(n.about), self)


# ------------------------------------------------------------------ wounds

## What the raid left you with. Falling costs you your kit, not your health: you wake in the cellar
## whole. Get out alive and you bring your wounds home, to mend by the nights or pay Brother Anselm.
func take_wounds(fractions: Dictionary, fell: bool) -> void:
	wounds = {}
	if fell:
		return
	for p in Body.PARTS:
		var f := clampf(float(fractions.get(p, 1.0)), 0.0, 1.0)
		if f < 0.995:
			wounds[p] = f


func is_hurt() -> bool:
	return not wounds.is_empty()


## Health still to mend, in points across all seven parts.
func hurt_points() -> int:
	var n := 0.0
	for p in wounds:
		n += (1.0 - float(wounds[p])) * float(Body.BASE[p])
	return roundi(n)


## Who tends your wounds in the cellar: Brother Anselm once he is home, and until then Maud, who
## binds what she can and charges more for the linen.
func tender() -> String:
	return "anselm" if trade.is_unlocked("anselm", self) else "maud"


func tending_cost() -> int:
	return ceili(hurt_points() * float(TENDING_PER_POINT[tender()]))


## Whoever tends you (tender) mends everything, for silver.
func tend_all() -> bool:
	var cost := tending_cost()
	if cost <= 0 or coin < cost:
		return false
	coin -= cost
	wounds = {}
	return true


## Sergeant Brand drills the habits out of you: every talent point back, for his price
## (Progress.retrain_cost). False if you have none to unlearn or not the silver.
func retrain() -> bool:
	var cost := progress.retrain_cost()
	if progress.spent() == 0 or coin < cost:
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


func _heal_overnight(fed: bool, lines: Array[String]) -> void:
	if wounds.is_empty():
		return
	var rate := HEAL_PER_NIGHT * (1.0 if fed else HEAL_HUNGRY)
	for p in wounds.keys():
		wounds[p] = float(wounds[p]) + rate
		if wounds[p] >= 0.995:
			wounds.erase(p)
	lines.append("Your wounds have closed." if wounds.is_empty() else "You are still hurt. Brother Anselm, a poultice, or another night would help.")


func _night_event(dice: Dice, lines: Array[String]) -> void:
	var r := dice.range_f(0.0, 1.0)
	var raid_chance := CAMP_RAID_CHANCE * works.night_raid_mult()
	if r < raid_chance:
		var food := minf(larder, 3.0)
		var silver := mini(coin, 25)
		larder -= food
		coin -= silver
		lines.append("Men found the cellar door in the night. They took %d portions and %d silver before you drove them off." % [int(food), silver])
	elif r < raid_chance + 0.17 and larder >= 1.0:
		larder -= 1.0
		lines.append("Rats in the larder. One portion spoiled.")
	else:
		lines.append(str(dice.pick(QUIET_NIGHTS)))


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
	fallen = {"day": day, "map": "", "by": "", "how": "quit"}
	return true


# ------------------------------------------------------------------ saving

func to_dict() -> Dictionary:
	var over := []
	for it in overflow:
		over.append(it.to_dict())
	return {"v": 1, "day": day, "coin": coin, "larder": larder, "hungry_days": hungry_days,
		"stash": stash.to_dict(), "overflow": over, "loadout": loadout.to_dict(), "survivors": survivors.duplicate(true),
		"trade": trade.to_dict(), "quests": quests.to_dict(), "world": world.to_dict(), "standing": standing.to_dict(), "progress": progress.to_dict(), "cart_stage": journey.cart_stage, "works": works.to_dict(),
		"flags": flags.duplicate(true), "stats": stats.duplicate(), "journal": journal.duplicate(), "departed": departed, "wounds": wounds.duplicate(), "chronicle": chronicle.to_list(), "last_outcome": last_outcome,
		"mode": mode, "in_raid": in_raid, "fallen": fallen.duplicate()}


## Rebuilds a campaign from a save. Every value is checked: a save file is outside data.
static func from_dict(d: Dictionary) -> Campaign:
	var c := Campaign.new()
	c.day = clampi(int(d.get("day", 1)), 1, 100000)
	c.coin = clampi(int(d.get("coin", 0)), 0, 10000000)
	c.larder = clampf(float(d.get("larder", 0.0)), 0.0, 100000.0)
	c.hungry_days = clampi(int(d.get("hungry_days", 0)), 0, 100)
	if d.get("works") is Dictionary:
		c.works.load_from(d.works)
	c.stash.height = STASH_H + c.works.extra_stash_rows()
	if d.get("stash") is Dictionary:
		c.stash.load_from(d.stash)
	for raw in d.get("overflow", []):
		var it := Item.from_dict(raw) if raw is Dictionary else null
		if it:
			c.overflow.append(it)
	if d.get("loadout") is Dictionary:
		c.loadout.load_from(d.loadout)
		var shield := c.loadout.free_hands()
		if shield:
			c.receive(shield)
	for s in d.get("survivors", []):
		if s is Dictionary and str(s.get("name", "")) != "":
			c.survivors.append({"name": str(s.name).left(24), "joined": int(s.get("joined", 1))})
	c.trade.load_from(d.get("trade", {}))
	c.quests.load_from(d.get("quests", {}))
	c.world.load_from(d.get("world", {}))
	c.standing.load_from(d.get("standing", {}))
	c.progress.load_from(d.get("progress", {}))
	if not (d.get("world", {}) as Dictionary).has("gangs") and (d.get("flags", {}) as Dictionary).get("bosses", {}).get("black_tom", false):
		c.world.gangs.fallen(Gangs.BLACK_TOM, "player", Dice.new(1))   # a save from before the gangs
	c.journey.cart_stage = clampi(int(d.get("cart_stage", 0)), 0, Journey.CART_STAGES.size())
	var raw_flags: Dictionary = d.get("flags", {})
	c.flags = {"rescued": raw_flags.get("rescued", {}), "bosses": raw_flags.get("bosses", {}), "met": {}}
	if raw_flags.get("met") is Dictionary:
		for tid in raw_flags.met:
			if TraderDb.TRADERS.has(str(tid)):
				c.flags.met[str(tid)] = true
	for flag in ["route_known", "intro_seen"]:
		if raw_flags.get(flag, false):
			c.flags[flag] = true
	for k in c.stats:
		c.stats[k] = maxi(0, int(d.get("stats", {}).get(k, 0)))
	for line in d.get("journal", []):
		c.journal.append(str(line).left(400))
	c.departed = bool(d.get("departed", false))
	c.chronicle.load_from(d.get("chronicle", []))
	c.last_outcome = str(d.get("last_outcome", "")) if str(d.get("last_outcome", "")) in ["", "extracted", "died", "left"] else ""
	c.quests.catch_up(c)
	if not raw_flags.has("met"):
		for tid in TraderDb.ORDER:   # a save from before the introductions: everyone here is known
			if c.trade.is_unlocked(tid, c):
				c.flags.met[tid] = true
	var raw_wounds: Variant = d.get("wounds", {})
	if raw_wounds is Dictionary:
		c.take_wounds(raw_wounds, false)
	c.mode = RunMode.valid(d.get("mode", RunMode.SOFTCORE))
	c.in_raid = d.get("in_raid", false) == true
	var raw_fallen: Variant = d.get("fallen", {})
	if c.mode == RunMode.HARDCORE and raw_fallen is Dictionary and not (raw_fallen as Dictionary).is_empty():
		c.fallen = {"day": clampi(int(raw_fallen.get("day", c.day)), 1, 100000), "map": str(raw_fallen.get("map", "")).left(40),
			"by": str(raw_fallen.get("by", "")).left(40), "how": "quit" if str(raw_fallen.get("how", "")) == "quit" else "fell"}
	return c
