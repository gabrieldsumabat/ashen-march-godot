class_name Fx
extends RefCounted
## Impact effects: blood spurts, the sounds of blows (laid together from the bank: Sounds), and
## the flare along an enemy's weapon that tells you a heavy is coming.

const POOL_PIECE := "bloodstain"    # forge/goods.py
const POOL_ACROSS := [0.85, 1.25]   # metres, the least and the most
const POOL_BEGINS := 0.25           # of its full size, as he hits the ground
const POOL_SPREADS := 6.0           # seconds to spread
const POOL_BEHIND := 0.6            # metres behind where a man stood that his body comes to lie
const GRAVITY := Vector3(0, -9.8, 0)   # m/s² on a drop of blood or a spark
const BLOOD_DROP := 0.012              # metres across a drop of blood
const BLOOD_RED := Color(0.38, 0.02, 0.02)
const BLOOD_SHINE := 0.4               # the roughness of fresh blood
const BLOOD_LIFE := 0.5                # seconds a drop flies
const BLOOD_BURST := 0.95              # how much at once the drops come (1: all together)
const BLOOD_SPREAD := 35.0             # degrees they fan out from the way they are thrown
const BLOOD_SPEED := Vector2(1.0, 2.6) # m/s, the least and the most
const BLOOD_SIZE := Vector2(0.6, 1.6)  # times a drop, the least and the most
const BLOOD_GONE := 1.2                # seconds before the spray is freed
const SPARK_SHAPE := Vector3(0.005, 0.005, 0.028)   # metres: a hot streak, long along its flight
const SPARK_HOT := Color(1.0, 0.75, 0.35)
const SPARK_GLOW := Color(1.0, 0.6, 0.2)
const SPARK_GLOW_ENERGY := 6.0
const SPARK_LIFE := 0.45
const SPARK_BURST := 1.0
const SPARK_SPREAD := 60.0
const SPARK_SPEED := Vector2(2.5, 6.0)
const SPARK_SIZE := Vector2(0.5, 1.2)
const SPARK_GONE := 0.8
const SPARK_LIGHT := 5.0     # the flash a blow on a guard throws: its energy,
const SPARK_REACH := 7.0     # how far it carries, metres,
const SPARK_LASTS := 0.22    # and how long it takes to die, seconds
const SPARK_FULL := 22       # sparks that throw the flash at its full energy (fewer, less)
const FLASH_COLOUR := Color(1.0, 0.7, 0.35)
const FLASH_FALLOFF := 1.4   # the flash's attenuation
## What each kind of sound is made of, from the bank (Sounds): [[name, dB], ...], laid over each
## other. The swish takes its weight from the pitch asked for.
const BANK := {
	"swoosh": [["swing", 0.0]],
	"flesh": [["punch", 0.0], ["hit", -4.0]],
	"on_mail": [["mail_hit", 0.0], ["mail", -3.0], ["punch", -7.0]],
	"on_plate": [["metal_ring", 0.0], ["clang", -6.0], ["punch", -9.0]],
	"clang": [["metal_hit", 0.0], ["clang", -3.0]],
	"knock": [["wood_hit", 0.0], ["thud", -6.0]],
	"thud": [["thump", 0.0], ["thud", -4.0]],
	"grunt": [["v_warrior_effort", 0.0]],
}
## Blows that men near by hear, and come to look (RaiderSenses.hear).
const NOISY := ["flesh", "on_mail", "on_plate", "clang", "knock"]
const FIGHT_REACH := 50.0      # metres a fight is heard (falling away with distance: Sounds.UNIT_SHARE)

static var _drop: BoxMesh     # a drop of blood, shared by every spray of it
static var _spark: BoxMesh    # and a spark


## The blood that runs out of a man where he falls: a pool on the ground at his feet, spreading
## for a few seconds, turned and sized by where he lies so no two are alike.
static func pool(parent: Node, at: Vector3) -> void:
	var stain := ForgedPiece.make(POOL_PIECE)
	parent.add_child(stain)
	var roll := absi(hash(at))
	stain.global_position = at
	stain.rotation.y = TAU * float(roll % 360) / 360.0
	var full := Vector3.ONE * (POOL_ACROSS[0] + (POOL_ACROSS[1] - POOL_ACROSS[0]) * float(roll % 7) / 6.0)
	stain.scale = full * POOL_BEGINS
	stain.create_tween().tween_property(stain, "scale", full, POOL_SPREADS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## A spurt of blood from a wound, thrown the way dir points.
static func blood(parent: Node, at: Vector3, dir: Vector3, amount := 18) -> void:
	if _drop == null:
		_drop = BoxMesh.new()
		_drop.size = Vector3.ONE * BLOOD_DROP
		var mat := StandardMaterial3D.new()
		mat.albedo_color = BLOOD_RED
		mat.roughness = BLOOD_SHINE
		_drop.material = mat
	var p := _burst(_drop, amount, BLOOD_LIFE, BLOOD_BURST, dir, BLOOD_SPREAD, BLOOD_SPEED, BLOOD_SIZE)
	_throw(parent, p, at, BLOOD_GONE)


## Steel on steel: a spray of hot sparks, and a flash that lights the two men and the ground
## about them for a moment: in the dark, a guard that holds is seen from across the street. The
## user (2026-12-01): "add sparks which produce some light when blocking and a clang sound".
static func sparks(parent: Node, at: Vector3, dir: Vector3, amount := 22) -> void:
	if _spark == null:
		_spark = BoxMesh.new()
		_spark.size = SPARK_SHAPE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = SPARK_HOT
		mat.emission_enabled = true
		mat.emission = SPARK_GLOW
		mat.emission_energy_multiplier = SPARK_GLOW_ENERGY
		_spark.material = mat
	var p := _burst(_spark, amount, SPARK_LIFE, SPARK_BURST, dir, SPARK_SPREAD, SPARK_SPEED, SPARK_SIZE)
	p.particle_flag_align_y = true
	_throw(parent, p, at, SPARK_GONE)
	var flash := OmniLight3D.new()
	flash.light_color = FLASH_COLOUR
	flash.light_energy = SPARK_LIGHT * float(amount) / float(SPARK_FULL)
	flash.omni_range = SPARK_REACH
	flash.omni_attenuation = FLASH_FALLOFF
	parent.add_child(flash)
	flash.global_position = at
	var tw := flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, SPARK_LASTS)
	tw.tween_callback(flash.queue_free)


## A one-shot spray of so many of a mesh, thrown the way dir points (straight up if it points
## nowhere): each lives so long, they come so much at once, fan out so far (degrees), fly so fast
## (m/s) and are drawn so big (times the mesh), each pair the least and the most.
static func _burst(mesh: Mesh, amount: int, life: float, burst: float, dir: Vector3, spread: float, speed: Vector2, size: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = burst
	p.mesh = mesh
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = GRAVITY
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	return p


## Sets a spray going at a place, and frees it once it is spent (gone_after, seconds).
static func _throw(parent: Node, p: CPUParticles3D, at: Vector3, gone_after: float) -> void:
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(gone_after).timeout.connect(p.queue_free)


## A blow stopped by a guard, at a place: steel on steel rings and throws sparks (amount of
## them, flying the way dir points), and a blow on wood (a shield, a haft, a cudgel: Contact)
## knocks and throws none. heard_from: whose blow or guard it is.
static func stopped(heard_from: Node3D, at: Vector3, dir: Vector3, rings: bool, amount := 22, volume_db := 0.0, pitch := 1.0) -> void:
	if rings:
		sparks(heard_from.get_parent(), at, dir, amount)
		sound(heard_from, "clang", at, volume_db, pitch)
	else:
		sound(heard_from, "knock", at, volume_db + 2.0, pitch)


## A blow landing on a man: on his flesh, or on the mail or plate he wears.
static func blow_on(armour: String) -> String:
	return {"mail": "on_mail", "plate": "on_plate"}.get(Sounds.kit_of(armour), "flesh")


static func sound(parent: Node3D, kind: String, at: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if NOISY.has(kind):
		RaiderSenses.hear(parent.get_tree(), at, RaiderSenses.NOISE_REACH, (parent as Raider).side if parent is Raider else "")
	var where := parent.get_parent() if parent.get_parent() else parent
	for layer: Array in BANK.get(kind, []):
		var name: String = layer[0]
		var p := pitch
		if kind == "swoosh":
			name = "swing_light" if pitch > 1.1 else ("swing_heavy" if pitch < 0.85 else "swing")
			p = 1.0
		Sounds.at(where, name, at, volume_db + float(layer[1]), FIGHT_REACH, p)


## A heavy's tell: the weapon flares at its head, gold for a blow you can block or parry, red for
## one no guard stops (dodge it). Returns the light, which the swinger frees once the blow falls.
static func heavy_glint(weapon: Sword, unblockable: bool) -> OmniLight3D:
	var glint := OmniLight3D.new()
	glint.light_color = Color(1.0, 0.12, 0.06) if unblockable else Color(1.0, 0.72, 0.3)
	glint.light_energy = 7.0 if unblockable else 5.0
	glint.omni_range = 2.5
	glint.light_volumetric_fog_energy = 3.0
	weapon.add_child(glint)
	glint.position = (weapon.get_node("Tip") as Node3D).position * 0.92
	var flare := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.09
	fm.height = 0.18
	flare.mesh = fm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = glint.light_color
	mat.emission_enabled = true
	mat.emission = glint.light_color
	mat.emission_energy_multiplier = 8.0
	flare.material_override = mat
	glint.add_child(flare)
	var tw := glint.create_tween().set_loops(4)
	tw.tween_property(flare, "scale", Vector3.ONE * 1.8, 0.12)
	tw.tween_property(flare, "scale", Vector3.ONE * 0.8, 0.12)
	return glint
