class_name RaidKit
extends RefCounted
## What you wear and carry in the raid, and what you do about wounds and hunger: your worn gear put
## on the fighter when the inventory changes, your shield splitting, and eating or binding a wound,
## which takes a few breaths as in the browser version: no blows meanwhile, and a blow that lands
## spoils it. Wounds are told once as they happen.

const USE_SPOIL_DAMAGE := 2.0   # health lost meanwhile that spoils it
const LEECHCRAFT_GAIN := 5.0
const ITEM_USED_DB := -6.0

var scene: RaidScene


func _init(owner_scene: RaidScene) -> void:
	scene = owner_scene


## What you wear may have changed in the inventory: your weapon (and its rig) and your armour.
func refresh_gear() -> void:
	var player := scene.player
	var loadout := scene.camp.loadout
	player.worn = {"head": loadout.item_in("head"), "body": loadout.item_in("body"), "legs": loadout.item_in("legs")}
	player.dress_arms()
	player.weapon_item = loadout.item_in("weapon")
	player.load_kg = loadout.total_weight()
	var rig := loadout.weapon_rig()
	var model := loadout.weapon_model()
	var seen := model if model != "" or rig == "" else str(Weapons.ALL.get(rig, {}).get("model", ""))
	if rig != "" and (rig != player.weapon_id or seen != player.model_id):
		player.equip(rig, model)
	player.take_up_shield(loadout.shield_in_use())


## Your shield split on a blow: it is gone from your kit.
func on_shield_split() -> void:
	scene.camp.loadout.unequip("shield")
	scene.player.load_kg = scene.camp.loadout.total_weight()
	scene.hud.notice("Your shield splits and falls away.", "bad")


func on_item_used(res: Dictionary) -> void:
	if res.ok:
		Sounds.flat(scene, str(res.get("sound", "cloth")), ITEM_USED_DB)
	scene.hud.notice(str(res.text), "good" if res.ok else "info")


## found: from ItemUse.quick or treat_worst.
func begin_use(found: Dictionary) -> void:
	if not scene.using.is_empty():
		return
	if not found.has("item"):
		scene.hud.notice(str(found.why), "info")
		return
	var it: Item = found.item
	var player := scene.player
	scene.using = {"item": it, "grid": found.grid, "t": 0.0, "dur": ItemUse.seconds(it) * float(player.mods.get("treat", 1.0)), "health": player.body.total()}
	player.busy = true


func update_use(dt: float) -> void:
	var using := scene.using
	if using.is_empty():
		return
	var player := scene.player
	if player.dead or player.body.total() < float(using.health) - USE_SPOIL_DAMAGE or player.phase != Player.Phase.READY:
		scene.hud.notice("You are interrupted.", "threat")
		scene.using = {}
		player.busy = false
		return
	using.t += dt
	if using.t < using.dur:
		return
	var it: Item = using.item
	var res := ItemUse.use(it, scene.vitals, player.body, scene.camp.loadout.item_in("weapon"))
	if res.ok and res.used_up:
		(using.grid as ItemGrid).remove(it)
	if res.ok and it.category() == "med":
		player.gain("leechcraft", LEECHCRAFT_GAIN)
	on_item_used(res)
	scene.using = {}
	player.busy = false


## What a blow did beyond the hurt, said once as it happens.
func on_wounded(part: String, what: String) -> void:
	var name := str(Body.NAMES[part])
	match what:
		"heavy_bleed":
			scene.hud.notice("Blood is pouring from your %s. A ligature (2), or H." % name, "threat")
		"bleed":
			scene.hud.notice("You are bleeding from the %s. A bandage (1), or H." % name, "threat")
		"broken":
			scene.hud.notice("Something in your %s breaks. A splint (4)." % name, "threat")
		"ruined":
			scene.hud.notice("Your %s is ruined." % name, "threat")
