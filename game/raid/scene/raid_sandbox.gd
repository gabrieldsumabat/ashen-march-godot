class_name RaidSandbox
extends ScenePart
## The arena (raid.tscn -- --arena): a raid like any other (your body, your kit, the HUD, the director,
## the parties fighting as they do in a raid) on an empty map where nobody comes but whom you call up
## (ArenaConsole, the ` key; or --spawn=order,mamluks from the command line). Parties come out ahead
## of you, by turns to your left and right, and hold where they stand until a hostile party comes near.
## By default no blow touches you, the parties let you be, and the gangs fight without weighing the odds.

const AHEAD := 14.0            # metres ahead of you parties come out, by default
const ASIDE := 7.0             # and to either side, by turns
const LOG_LINES := 8


## A party you called up.
class Called:
	var band: Warband
	var label: String
	var since: float   # raid seconds it came out at

var invincible := true
var let_be := true
var ahead := AHEAD
var called: Array[Called] = []
var log_lines: Array[String] = []
var _turn := 0
var _dice := Dice.new(11)


func _init(owner_scene: RaidScene) -> void:
	super(owner_scene)
	scene.director.weigh_odds = false
	scene.vitals.drain = 0.0
	set_invincible(true)
	set_let_be(true)


func set_invincible(on: bool) -> void:
	invincible = on
	player.invincible = on


## Whether the parties let you be: they watch you but do not set on you unless struck.
func set_let_be(on: bool) -> void:
	let_be = on
	scene.director.lets_be = HolyWar.SIDES.duplicate() if on else []
	for b in scene.director.bands:
		for r in scene.bridge.bodies.get(b.id, []):
			if r and is_instance_valid(r):
				(r as Raider).friendly = on


func set_weigh_odds(on: bool) -> void:
	scene.director.weigh_odds = on


## Call up a party (SandboxParties): where = "left", "right" or "" (by turns), ahead of you.
func call_up(id: String, where := "") -> void:
	var side := where
	if side == "":
		side = "left" if _turn % 2 == 0 else "right"
		_turn += 1
	var fwd := Basis(Vector3.UP, player.yaw) * Vector3(0, 0, -1)
	var right := Vector3.UP.cross(fwd) * -1.0
	var at3 := player.global_position + fwd * ahead + right * (ASIDE if side == "right" else -ASIDE)
	var b := SandboxParties.band(id, scene.director.clamp_to_map(Vector2(at3.x, at3.z)), scene.director.roller.new_band_no(), _dice)
	if b == null:
		return
	scene.director.add(b)
	scene.director.new_bands.append(b)
	var label := "%s (%s)" % [str(SandboxParties.choice(id).label), ", ".join(b.units.map(func(u: String) -> String: return FactionDb.unit_name(u)))]
	var party := Called.new()
	party.band = b
	party.label = label
	party.since = scene.raid.elapsed
	called.append(party)
	_say("Out come %s, on your %s" % [label, side])


## Two parties at once, one to your left and one to your right: a fight.
func call_fight(a: String, b: String) -> void:
	call_up(a, "left")
	call_up(b, "right")


## Every party you called up is taken off the field, the living and the dead.
func clear() -> void:
	for c in called:
		var b := c.band
		for r in scene.bridge.bodies.get(b.id, []):
			if r and is_instance_valid(r):
				(r as Node).queue_free()
		scene.bridge.bodies.erase(b.id)
		b.left = true
	called.clear()
	_say("The field is cleared")


## Once a second: a party with none left standing is gone from the field, said with how long it lasted.
func each_second() -> void:
	for c: Called in called.duplicate():
		var b := c.band
		if b.alive_count() > 0 and not b.left:
			continue
		called.erase(c)
		if b.left:
			continue
		var line := "%s fell after %.0f s" % [c.label, scene.raid.elapsed - c.since]
		print("ARENA ", line)
		_say(line)


func _say(line: String) -> void:
	log_lines.append(line)
	while log_lines.size() > LOG_LINES:
		log_lines.pop_front()


## The parties on the field, how many of each stand, and what befell.
func lines() -> Array[String]:
	var out: Array[String] = []
	for c in called:
		var b := c.band
		out.append("%s: %d of %d standing" % [c.label, b.alive_count(), b.units.size()])
	if not out.is_empty():
		out.append("")
	out.append_array(log_lines)
	return out
