class_name CampaignSave
extends RefCounted
## A campaign to and from the dictionary the save file holds.

const MAX_DAY := 100000
const MAX_COIN := 10000000
const MAX_LARDER := 100000.0
const MAX_HUNGRY_DAYS := 100
const MAX_NAME_LENGTH := 24
const MAX_JOURNAL_LINE := 400
const MAX_FALLEN_TEXT := 40
const OUTCOMES := ["", RaidOutcome.EXTRACTED, RaidOutcome.DIED, RaidOutcome.LEFT]
const KEPT_FLAGS := ["route_known", "intro_seen", "every_weapon"]


static func to_dict(c: Campaign) -> Dictionary:
	var over := []
	for it in c.overflow:
		over.append(it.to_dict())
	return {"day": c.day, "coin": c.coin, "larder": c.larder, "hungry_days": c.hungry_days,
		"stash": c.stash.to_dict(), "overflow": over, "loadout": c.loadout.to_dict(), "survivors": c.survivors.duplicate(true),
		"trade": c.trade.to_dict(), "quests": c.quests.to_dict(), "world": c.world.to_dict(), "standing": c.standing.to_dict(), "progress": c.progress.to_dict(), "cart_stage": c.journey.cart_stage, "works": c.works.to_dict(),
		"flags": c.flags.duplicate(true), "stats": c.stats.duplicate(), "journal": c.journal.duplicate(), "departed": c.departed, "wounds": c.wounds.duplicate(), "chronicle": c.chronicle.to_list(), "last_outcome": c.last_outcome,
		"mode": c.mode, "in_raid": c.in_raid, "fallen": c.fallen.duplicate()}


## Rebuilds a campaign from a save. Every value is checked: a save file is outside data. Saves from
## before something was added lack its key, and the steps that migrate them run on that.
static func from_dict(d: Dictionary) -> Campaign:
	var c := Campaign.new()
	_read_counts(c, d)
	_read_belongings(c, d)
	_read_survivors(c, d)
	_read_systems(c, d)
	_read_flags(c, d)
	_read_record(c, d)
	c.quests.catch_up(c)
	_introduce_everyone_here(c, d)
	_read_wounds(c, d)
	_read_run(c, d)
	return c


static func _read_counts(c: Campaign, d: Dictionary) -> void:
	c.day = clampi(int(d.get("day", 1)), 1, MAX_DAY)
	c.coin = clampi(int(d.get("coin", 0)), 0, MAX_COIN)
	c.larder = clampf(float(d.get("larder", 0.0)), 0.0, MAX_LARDER)
	c.hungry_days = clampi(int(d.get("hungry_days", 0)), 0, MAX_HUNGRY_DAYS)
	c.journey.cart_stage = clampi(int(d.get("cart_stage", 0)), 0, Journey.CART_STAGES.size())


static func _read_belongings(c: Campaign, d: Dictionary) -> void:
	if d.get("works") is Dictionary:
		c.works.load_from(d.works)
	c.stash.height = Campaign.STASH_H + c.works.extra_stash_rows()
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


static func _read_survivors(c: Campaign, d: Dictionary) -> void:
	for s in d.get("survivors", []):
		if s is Dictionary and str(s.get("name", "")) != "":
			c.survivors.append({"name": str(s.name).left(MAX_NAME_LENGTH), "joined": int(s.get("joined", 1))})


static func _read_systems(c: Campaign, d: Dictionary) -> void:
	c.trade.load_from(d.get("trade", {}))
	c.quests.load_from(d.get("quests", {}))
	c.world.load_from(d.get("world", {}))
	c.standing.load_from(d.get("standing", {}))
	c.progress.load_from(d.get("progress", {}))
	var before_the_gangs := not (d.get("world", {}) as Dictionary).has("gangs")
	if before_the_gangs and (d.get("flags", {}) as Dictionary).get("bosses", {}).get("black_tom", false):
		c.world.gangs.fallen(Gangs.BLACK_TOM, "player", Dice.new(1))


static func _read_flags(c: Campaign, d: Dictionary) -> void:
	var raw_flags: Dictionary = d.get("flags", {})
	c.flags = {"rescued": raw_flags.get("rescued", {}), "bosses": raw_flags.get("bosses", {}), "met": {}}
	if raw_flags.get("met") is Dictionary:
		for tid in raw_flags.met:
			if TraderDb.TRADERS.has(str(tid)):
				c.flags.met[str(tid)] = true
	for flag in KEPT_FLAGS:
		if raw_flags.get(flag, false):
			c.flags[flag] = true


static func _read_record(c: Campaign, d: Dictionary) -> void:
	for k in c.stats:
		c.stats[k] = maxi(0, int(d.get("stats", {}).get(k, 0)))
	for line in d.get("journal", []):
		c.journal.append(str(line).left(MAX_JOURNAL_LINE))
	c.departed = bool(d.get("departed", false))
	c.chronicle.load_from(d.get("chronicle", []))
	var last := str(d.get("last_outcome", ""))
	c.last_outcome = last if last in OUTCOMES else ""


## A save from before the introductions: everyone here is known.
static func _introduce_everyone_here(c: Campaign, d: Dictionary) -> void:
	if (d.get("flags", {}) as Dictionary).has("met"):
		return
	for tid in TraderDb.ORDER:
		if c.trade.is_unlocked(tid, c):
			c.flags.met[tid] = true


static func _read_wounds(c: Campaign, d: Dictionary) -> void:
	var raw_wounds: Variant = d.get("wounds", {})
	if raw_wounds is Dictionary:
		c.take_wounds(raw_wounds, false)


static func _read_run(c: Campaign, d: Dictionary) -> void:
	c.mode = RunMode.valid(d.get("mode", RunMode.SOFTCORE))
	c.in_raid = d.get("in_raid", false) == true
	var raw_fallen: Variant = d.get("fallen", {})
	if c.mode == RunMode.HARDCORE and raw_fallen is Dictionary and not (raw_fallen as Dictionary).is_empty():
		var how := str(raw_fallen.get("how", ""))
		c.fallen = {"day": clampi(int(raw_fallen.get("day", c.day)), 1, MAX_DAY), "map": str(raw_fallen.get("map", "")).left(MAX_FALLEN_TEXT),
			"by": str(raw_fallen.get("by", "")).left(MAX_FALLEN_TEXT), "how": RaidOutcome.QUIT if how == RaidOutcome.QUIT else RaidOutcome.FELL}
