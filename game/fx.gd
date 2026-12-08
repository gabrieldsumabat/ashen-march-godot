class_name Fx
extends RefCounted
## Impact effects: blood spurts, the sounds of blows (laid together from the bank: Sounds), and
## the flare along an enemy's weapon that tells you a heavy is coming.

const POOL_PIECE := "bloodstain"    # forge/goods.py
const POOL_ACROSS := [0.85, 1.25]   # metres, the least and the most
const POOL_BEGINS := 0.25           # of its full size, as he hits the ground
const POOL_SPREADS := 6.0           # seconds to spread
const POOL_BEHIND := 0.6            # metres behind where a man stood that his body comes to lie
const SPARK_LIGHT := 5.0     # the flash a blow on a guard throws: its energy,
const SPARK_REACH := 7.0     # how far it carries, metres,
const SPARK_LASTS := 0.22    # and how long it takes to die, seconds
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


static func blood(parent: Node, at: Vector3, dir: Vector3, amount := 18) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.7
	p.explosiveness = 0.95
	var m := BoxMesh.new()
	m.size = Vector3.ONE * 0.012
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.02, 0.02)
	mat.roughness = 0.4
	m.material = mat
	p.mesh = m
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.6
	p.lifetime = 0.5
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Steel on steel: a spray of hot sparks, and a flash that lights the two men and the ground
## about them for a moment: in the dark, a guard that holds is seen from across the street. The
## user (2026-12-01): "add sparks which produce some light when blocking and a clang sound".
static func sparks(parent: Node, at: Vector3, dir: Vector3, amount := 22) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.45
	p.explosiveness = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.005, 0.005, 0.028)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.75, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.2)
	mat.emission_energy_multiplier = 6.0
	m.material = mat
	p.mesh = m
	p.particle_flag_align_y = true
	p.direction = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.7, 0.35)
	flash.light_energy = SPARK_LIGHT * float(amount) / 22.0
	flash.omni_range = SPARK_REACH
	flash.omni_attenuation = 1.4
	parent.add_child(flash)
	flash.global_position = at
	var tw := flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, SPARK_LASTS)
	tw.tween_callback(flash.queue_free)
	p.get_tree().create_timer(0.8).timeout.connect(p.queue_free)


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
