class_name RaidLaunch
extends RefCounted
## The one way a raid begins: rolls it for the campaign (what is left on the map, who has been
## rescued, which quest items are spent, whether the casket lies in the church) and sets up its
## director with everything the campaign knows (the gangs, who holds the church, how well the Host
## knows you, the sides that let you be, Ghost). The camp starts raids through it, and so does the
## raid scene run on its own for testing.

var raid: RaidState
var director: RaidDirector


## options:
##   minutes        a shorter raid (tests and demo runs)
##   church_holder  who holds the church, over the campaign's ChurchWar (tests)
##   party          how many players (default 1)
##   units          the unit ids the 3D raid can give bodies to (default: any)
##   sandbox        the arena: no parties on the map, none coming in (RaidSandbox calls them up)
static func begin(camp: Campaign, map_id: String, start_id: String, seed_value: int, options := {}) -> RaidLaunch:
	camp.loadout.arm_if_bare()
	var holder := str(options.get("church_holder", camp.world.church_holder(map_id)))
	var opts := {"map_id": map_id, "seed": seed_value, "day": camp.day, "start_id": start_id,
		"abundance": camp.world.abundance_of(map_id), "rescued": camp.flags.rescued,
		"spent": camp.quests.spent_items()}
	if float(options.get("minutes", -1.0)) > 0.0:
		opts.minutes = float(options.minutes)
	if holder == "" or not camp.casket_loose():
		opts.spent["gilded_casket"] = true   # the casket lies in the church only while they fight over it
	opts.spent.merge(camp.journey.parts_in_hand(camp))   # a part of the cart you have is not to be found again
	var out := RaidLaunch.new()
	out.raid = RaidSetup.create(opts)
	var d := RaidDirector.new(out.raid, camp.world.presence_for_raid(map_id, camp.day), Dice.new(seed_value).fork("director"),
		int(options.get("party", 1)), options.get("units", []))
	d.bandits.gangs = camp.world.gangs
	d.bandits.hall_boss = HallBosses.holder(camp.flags.bosses)
	d.church.holder = holder
	d.host.notice = camp.world.notice
	d.host.witness_share = 0.5 if camp.progress.mods().ghost else 1.0
	d.lets_be = Standing.SIDES.filter(func(s: String) -> bool: return camp.standing.lets_be(s))
	d.sworn = Standing.SIDES.filter(func(s: String) -> bool: return camp.standing.band(s) == "sworn")
	d.hostile = Standing.SIDES.filter(func(s: String) -> bool: return camp.standing.band(s) == "hostile")
	if options.get("sandbox", false):
		d.sandbox = true   # the arena: an empty map, and nobody comes but whom you call up
		d.church.holder = ""
	else:
		d.populate()
	out.director = d
	return out
