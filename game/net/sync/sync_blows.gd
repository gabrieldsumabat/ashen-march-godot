class_name SyncBlows
extends RefCounted
## Blows and shoves between machines. A blow on a puppet goes where its mind is: a guest's on the
## host's man ("hit"), the enemy's on a guest's body (on the host) to that guest ("struck"), whose
## own guard answers it ("struck_back"). The host tells the guests of every blow that lands so they
## see the blood or hear the steel, and of every cry a man makes.

const HIT_REACH := 6.0         # metres: nobody reaches further than this; a stale or made-up blow
const SHOVE_REACH := 4.0
const PARRY_REEL := Vector2(0.8, 2.0)   # a man whose blow is parried: seconds he reels, and how hard
const BLOW_HEIGHT := 1.3
const BLOW_PARTICLES := 14
const BLOOD_LIFT := 0.4
const DAMAGE_MAX := 500.0
const DRAIN_MAX := 60.0
const SHIELD_WEAR_MAX := 3.0
const STAGGER_RANGE := Vector2(-1.0, 5.0)
const KINDS := ["cut", "pierce", "blunt"]

var sync: RaidSync


func _init(owner_sync: RaidSync) -> void:
	sync = owner_sync


func on_puppet_struck(target: Raider, blow: Blow) -> void:
	var p := {"man": 0, "zone": blow.zone, "dmg": blow.damage, "heavy": blow.heavy, "crushing": blow.crushing,
		"unblockable": blow.unblockable, "kind": blow.kind, "stagger": blow.stagger_power, "pen": blow.pen, "part": blow.part, "cleave": blow.cleave,
		"mix": BlowRules.mix_to_list(blow.mix), "crush": blow.crush, "drain": blow.drain, "shield_wear": blow.shield_wear}
	if target.avatar_of >= 0:
		if sync.host and blow.from is Raider:
			p.man = (blow.from as Raider).net_id
			Net.send(target.avatar_of, "struck", p)
		return
	p.man = target.net_id
	Net.to_host("hit", p)


func on_puppet_shoved(target: Raider, by: Fighter, dir: Vector3) -> void:
	if target.avatar_of >= 0:
		if sync.host and by is Raider:
			Net.send(target.avatar_of, "shoved", {"man": (by as Raider).net_id, "x": dir.x, "z": dir.z})
		return
	Net.to_host("shoved", {"man": target.net_id, "x": dir.x, "z": dir.z})


## The Blow a message describes, struck by `from`.
static func blow_from(from: Fighter, p: Dictionary) -> Blow:
	var blow := Blow.new(from, clampf(float(p.dmg), 0.0, DAMAGE_MAX), str(p.zone) if str(p.zone) in Fighter.ZONE_MULT else "chest")
	blow.heavy = bool(p.heavy)
	blow.crushing = bool(p.crushing)
	blow.unblockable = bool(p.unblockable)
	blow.part = str(p.get("part", "")) if str(p.get("part", "")) in Body.PARTS else ""
	blow.cleave = bool(p.get("cleave", false))
	blow.mix = BlowRules.mix_from_list(p.get("mix", []))
	blow.crush = bool(p.get("crush", false))
	blow.drain = clampf(float(p.get("drain", 0.0)), 0.0, DRAIN_MAX)
	blow.shield_wear = clampf(float(p.get("shield_wear", 1.0)), 0.0, SHIELD_WEAR_MAX)
	blow.kind = str(p.kind) if str(p.kind) in KINDS else "cut"
	blow.stagger_power = clampf(float(p.stagger), STAGGER_RANGE.x, STAGGER_RANGE.y)
	blow.pen = clampf(float(p.pen), 0.0, 1.0)
	return blow


## Host: a guest's blade crossed one of the men; he takes it as he would yours.
func on_hit(member: int, p: Dictionary) -> void:
	var r: Raider = RaidSync.living(sync.men.get(int(p.man)))
	var by: Raider = RaidSync.living(sync.avatars.get(member))
	if r == null or not is_instance_valid(r) or r.dead or by == null or not is_instance_valid(by):
		return
	if r.global_position.distance_to(by.global_position) > HIT_REACH:
		return   # nobody reaches that far: a stale or made-up blow
	var blow := blow_from(by, p)
	if blow.cleave:
		r.cleave_through(blow)   # a guest's blow going on through another part of him
	else:
		r.receive_blow(blow)


## Guest: a man's blow reached you on the host's machine; your own guard answers it.
func on_struck(p: Dictionary) -> void:
	var from: Raider = RaidSync.living(sync.men.get(int(p.man)))
	if from == null or not is_instance_valid(from) or sync.scene.player.dead:
		return
	var result := sync.scene.player.receive_blow(blow_from(from, p))
	Net.to_host("struck_back", {"man": int(p.man), "result": result})


## Host: how a guest's guard took a man's blow: parried, he reels.
func on_struck_back(p: Dictionary) -> void:
	var r: Raider = RaidSync.living(sync.men.get(int(p.man)))
	if r == null or not is_instance_valid(r) or r.dead:
		return
	if str(p.result) == BlowResult.PARRY:
		r.say("Parried")
		r.stagger(PARRY_REEL.x, PARRY_REEL.y)


func on_shoved(member: int, p: Dictionary) -> void:
	var dir := Vector3(float(p.x), 0.0, float(p.z)).normalized()
	if sync.host:
		var r: Raider = RaidSync.living(sync.men.get(int(p.man)))
		var by: Raider = RaidSync.living(sync.avatars.get(member))
		if r and is_instance_valid(r) and by and is_instance_valid(by) and r.global_position.distance_to(by.global_position) < SHOVE_REACH:
			r.take_shove(by, dir)
	else:
		var from: Raider = RaidSync.living(sync.men.get(int(p.man)))
		if from and is_instance_valid(from):
			sync.scene.player.take_shove(from, dir)


## Host: a blow landed on someone here; the guests see the blood or hear the steel.
func on_blow_heard(f: Fighter, _blow: Blow, result: String) -> void:
	var id := 0
	if f == sync.scene.player:
		id = -(Net.me + 1)
	elif f is Raider and sync.men.has((f as Raider).net_id) and sync.men[(f as Raider).net_id] == f:
		id = (f as Raider).net_id
	else:
		return
	var at := f.global_position + Vector3.UP * BLOW_HEIGHT
	Net.to_guests("blow", {"id": id, "result": result, "x": at.x, "y": at.y, "z": at.z}, false)


func on_voiced(f: Fighter, kind: String) -> void:
	if f is Raider and not (f as Raider).puppet and sync.men.get((f as Raider).net_id) == f:
		Net.to_guests("voice", {"id": (f as Raider).net_id, "line": kind}, false)
	elif f == sync.scene.player:
		Net.to_guests("voice", {"id": -(Net.me + 1), "line": kind}, false)


## Guest: blood or steel where the host says a blow landed.
func show_blow(p: Dictionary) -> void:
	var scene := sync.scene
	var at := Vector3(float(p.x), float(p.y), float(p.z))
	var who := sync.fighter(int(p.id))
	var result := str(p.result)
	if BlowResult.is_through(result):
		Fx.blood(scene, at, Vector3.UP * BLOOD_LIFT, BLOW_PARTICLES)
		Fx.sound(scene, Fx.blow_on(who.armor if who else "none"), at, 0.0)
	elif BlowResult.is_stopped(result):
		Fx.sound(scene, "clang", at, 0.0)
		Fx.sparks(scene, at, Vector3.UP, BLOW_PARTICLES)
