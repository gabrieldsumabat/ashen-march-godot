class_name Player
extends Fighter
## First-person player. Melee flow modelled on Vermintide's feel, with Ashen March's rules:
##   LMB tap: light attack; keep tapping for a chain that alternates sides and ends in a thrust.
##   LMB hold: charge a heavy blow, release to swing (the wind-up of a light turns into the charge).
##   RMB: guard (parry if raised just in time). RMB + LMB: push, a shove that staggers;
##   keep LMB held through the push for a quick push-stab.
##   Recovery can be cancelled into guard or a dodge; the next chain blow can start during it. A
##   guard held through a blow comes up as the blow is spent.
##   Space: dodge sideways/back when moving that way (chained dodges get shorter), otherwise jump.
##   Shift (held): sprint. Ctrl: crouch. Q: torch. F5: last weapon. F1-F4: test weapons. Breath: swings, blocks
##   and pushes spend it (BreathRules).
##
## The player holds the state the rest of the game reads (the swing, the phase, the view, what a raid
## set) and the overrides of Fighter's hooks. What each part does is in game/fighters/player/:
## PlayerInput (keys and mouse), PlayerSwing (the phases of a swing), PlayerBlow (what a blow is
## made of and does), PlayerMovement (feet, breath, dodge), PlayerPose (weapon, shield, torch in
## view), PlayerFeel (what blows do to the view), PlayerLearning (skills and talents).

signal shield_split   # your shield split on a blow: the raid takes it out of your kit

enum Phase { READY, WINDUP, CHARGE, STRIKE, FOLLOW, RECOVER, RECOIL, PUSH }

# on your feet
const WALK := 3.0        # a steady pace, a little under the browser version's 3.25 m/s
const RUN := 4.8         # Shift: running, 1.6 times a walk as in the browser version (hunger and thirst go twice as fast)
const EYE := 1.62
const GIRTH := 0.34      # metres from the middle of you to your side: as near as your eye comes to a wall
const BODY_HEIGHT := 1.8
const LEG_BOX := [0.24, 0.7, 0.4]       # radius, height and middle of each hitbox, from the feet up
const STOMACH_BOX := [0.26, 0.52, 0.98]
const CHEST_BOX := [0.28, 0.56, 1.32]
const HEAD_BOX := 0.14                  # radius of the head's hitbox

# dead on the ground
const DEAD_EYE := 0.35          # metres high the eye falls to
const DEAD_EYE_RATE := 3.0
const DEAD_ROLL := 1.2          # radians the head tips over
const DEAD_ROLL_RATE := 2.0
const DEAD_GRAVITY := 20.0
const HURT_FLASH_FADE := 1.5   # per second

# breath
const PUSH_BREATH := 18.0   # what a push costs you (of a 50-point bar); on a guard it takes more (ShoveRules)
const UNARMED_STAM := 11.0   # a rig's swing with no weapon item behind it costs as an arming sword's, by its breath

# your blows: the rig's, scaled by the weapon you carry as any man's are (WeaponStats)
const SHOULDER_KG := 15.0   # Shoulder: you shove as if this much heavier

# the weapon in your hands, in view (ViewModel: where it is held and how it moves is ViewMoves)
const TORCH_SEEN := 1.5       # how much further off you are seen with a torch held up

# what a raid sets (null or nothing in the arena)
var mods := {}                   # what they give (Progress.mods)
var free_kg := 0.0              # load your strength makes nothing of
var full_breath := BreathRules.BREATH   # your breath at its fullest (talents add to it); starving halves it (Vitals)
var load_kg := 0.0        # what you wear and carry (Loadout.total_weight): it slows you (Burden)
var weapon_item: Item = null:  # the weapon you carry; its stats scale the rig's blows and its reach
	set(it):
		weapon_item = it
		if sweep:
			sweep.view_reach = blow_reach()
var torch_out := false          # you have your torch out (Q): it is held up whenever your left hand is free for it
var torch_raised := 0.0         # how far up it is, 0 (away) to 1 (held up)
var shield_on_arm: Item = null  # the shield you carry, when your weapon leaves a hand for it (Loadout.shield_in_use)
var arena_controls := true   # F1-F5 and F9 restart: the combat test's keys, off in a raid
var frozen := false          # a window is open: no looking, moving or fighting
var busy := false            # binding a wound or eating: no blows, no guard
var bot := false             # the arena's bot plays you
var bot_move := Vector2.ZERO
var bot_look_at := Vector3.ZERO
var bot_has_look := false

# what does each part of you (game/fighters/player/)
var controls := PlayerInput.new(self)
var legs := PlayerMovement.new(self)
var swings := PlayerSwing.new(self)
var blows := PlayerBlow.new(self)
var posing := PlayerPose.new(self)
var feel := PlayerFeel.new(self)
var learning := PlayerLearning.new(self)

# your body and your view
var head: Node3D
var cam: Camera3D
var view: ViewModel           # your weapon, your shield and the arms that hold them, as you see them
var sweep: BladeSweep
var yaw := 0.0
var pitch := 0.0

# on your feet
var crouching := false
var sprinting := false
var shove := Vector3.ZERO     # knocked back by a blocked blow: it carries you whatever you press
var reel := Vector3.ZERO      # staggering backwards after a broken guard (fades over about a second)

# the swing
var weapon_id := "sword"
var model_id := "sword"   # the weapon you see in your hand (Sword kinds)
var last_weapon := ""
var wdef: Dictionary = {}
var phase := Phase.READY
var phase_t := 0.0
var phase_len := 0.0
var swing: PlayerStrike = null   # the blow in hand, or the last one (PlayerBlow.begin); null before the first
var hold := ViewHold.ONE_HAND     # how your weapon is held (ViewHold): it sets every stance and cut
var pose_from: PlacedWeapon = null   # the weapon placed (ViewMoves) where the move in hand began
var placed: PlacedWeapon = null      # the weapon placed where it is now, before a step's bob and a blow's jolt are added
var guard_blend := 0.0
var hitstop := 0.0
var drag := 1.0
var torso := Vector2.ZERO     # the torso's turn (yaw) and lean (pitch) with the swing

# what a blow does to your view
var bob_phase := 0.0
var shake := 0.0
var jolt := Vector3.ZERO      # the guard knocked back by a blocked blow (camera space), springs home
var impact_flash := 0.0       # a blow on the guard dims the edges of sight, as a hit reddens them
var kick_rot := Vector2.ZERO   # camera kick (pitch, yaw), decays
var hurt_flash := 0.0


func _ready() -> void:
	display_name = "You"
	team = "player"
	fighter_ready()
	add_collider(GIRTH, BODY_HEIGHT)
	head = Node3D.new()
	head.position.y = EYE
	add_child(head)
	cam = Camera3D.new()
	cam.fov = Options.fov()
	Options.changed.connect(func() -> void: cam.fov = Options.fov())
	cam.near = ViewHold.EYE_NEAR
	head.add_child(cam)
	cam.make_current()
	view = ViewModel.new()
	cam.add_child(view)
	equip("sword")
	make_hitbox(self, "leg", Shapes.capsule_shape(LEG_BOX[0], LEG_BOX[1]), Transform3D(Basis(), Vector3(0, LEG_BOX[2], 0)))
	make_hitbox(self, "stomach", Shapes.capsule_shape(STOMACH_BOX[0], STOMACH_BOX[1]), Transform3D(Basis(), Vector3(0, STOMACH_BOX[2], 0)))
	make_hitbox(self, "chest", Shapes.capsule_shape(CHEST_BOX[0], CHEST_BOX[1]), Transform3D(Basis(), Vector3(0, CHEST_BOX[2], 0)))
	make_hitbox(head, "head", Shapes.ball_shape(HEAD_BOX))
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What you call the weapon in your hand: the item's name, or the moveset's without one.
func weapon_name() -> String:
	return weapon_item.display_name() if weapon_item else str(wdef.get("name", ""))


## model: the weapon you see in your hand (ItemDb "model"); the moveset's own without one.
func equip(id: String, model := "") -> void:
	if not Weapons.ALL.has(id):
		return
	if weapon_id != id and wdef.size() > 0:
		last_weapon = weapon_id
	if sword:
		sword.queue_free()
	if sweep:
		sweep.end()
	weapon_id = id
	wdef = Weapons.ALL[id]
	hold = str(wdef.hold)
	model_id = model if model != "" else str(wdef.model)
	sword = Sword.new(model_id)
	view.take(sword, hold)
	sweep = BladeSweep.new(self, sword, wdef.reach)
	sweep.eye = cam
	sweep.lens = true
	sweep.view_reach = blow_reach()
	phase = Phase.READY
	swings.reset_chain()
	posing.apply(posing.stance("ready"))
	say(weapon_name())


## The shield on your arm (Loadout.shield_in_use), or null: your left hand takes its bar.
func take_up_shield(it: Item) -> void:
	if it == shield_on_arm:
		return
	shield_on_arm = it
	if view:
		view.carry(ShieldModel.for_item(it) if it else null)


func shield_item() -> Item:
	return shield_on_arm


## What you have learned, taken into a raid (Progress.mods): more breath and quicker breath back, a
## steadier stance on the guard, a longer riposte, strength that makes light of a load.
func take_up(p: Progress) -> void:
	learning.take_up(p)


## Points into a skill by use (Progress): you are told when it grows.
func gain(skill: String, pts: float) -> void:
	learning.gain(skill, pts)


func parry_bonus() -> float:
	return float(mods.get("parry", 0.0))


## Hard to Kill: once a raid, a blow that would kill you leaves you on a sliver of the part it hit.
func cheats_death() -> bool:
	return learning.cheats_death()


func seen_mult() -> float:
	return float(mods.get("seen", 1.0)) * (float(mods.get("seen_crouched", 1.0)) if crouching else 1.0) * lerpf(1.0, TORCH_SEEN, torch_raised)


## Takes your torch out, or puts it away (Q). Beside a weapon held in one hand it stays up
## whatever you do (strike, guard, parry, with a shield on that arm or without) until a blow
## lands on you, which knocks it down: you take it out again yourself. The user (2026-12-01):
## "The player torch should only drop once the player is hit, guard and parry or attack should
## not drop the torch with a 1h weapon. This includes blocking with a shield." A weapon held in
## both hands needs the hand: the torch is up at the ready, and comes down for a blow or a guard.
func toggle_torch() -> void:
	torch_out = not torch_out


func is_crouched() -> bool:
	return crouching


func is_player_side() -> bool:
	return true


func in_a_swing() -> bool:
	return phase != Phase.READY


## How far your blows reach: the weapon you carry on its rig (WeaponStats.reach), as an enemy's do.
func blow_reach() -> float:
	if weapon_item:
		return WeaponStats.reach(weapon_item.def())
	return float(wdef.get("view_reach", WeaponStats.DEFAULT_REACH))


## The part of a swing you are in: "windup" (and a charge), "strike" (and its follow-through),
## "recover", or "" (at the ready, recoiling, pushing).
func swing_part() -> String:
	match phase:
		Phase.WINDUP, Phase.CHARGE:
			return "windup"
		Phase.STRIKE, Phase.FOLLOW:
			return "strike"
		Phase.RECOVER:
			return "recover"
	return ""


## The weight of the blow in hand: "heavy" (a charge always) or "light".
func swing_weight() -> String:
	return "heavy" if phase == Phase.CHARGE or heavy_in_hand() else "light"


## Whether the blow in hand (or the last one) is a heavy.
func heavy_in_hand() -> bool:
	return swing != null and swing.heavy


func swing_seen() -> Dictionary:
	if phase == Phase.CHARGE:
		return {"id": swing.id, "held": phase_t, "reach": blow_reach()}
	if phase != Phase.WINDUP:
		return {}
	return {"id": swing.id, "left": phase_len - phase_t, "reach": blow_reach()}


## A side that lets you be (HolyWar: open to you, or yours): your blows pass through its men, so a swing
## in a crowd never turns them on you.
func spares(other: Fighter) -> bool:
	return super(other) or (other is Raider and (other as Raider).friendly)


func on_shield_split() -> void:
	say("Your shield splits and falls away")
	take_up_shield(null)
	shield_split.emit()


## Puts on the arms you see what you are wearing (worn): your own skin, and over it the sleeves
## of whatever is on your body. Call it again when that changes.
func dress_arms() -> void:
	posing.dress_arms()


func _unhandled_input(e: InputEvent) -> void:
	controls.handle(e)


# ------------------------------------------------------------------ actions

func press_attack() -> void:
	swings.press_attack()


func release_attack() -> void:
	swings.release_attack()


func cancel_into_guard() -> void:
	swings.cancel_into_guard()


func push() -> void:
	swings.push()


## T or the middle button: a thrust, for a weapon that has one among its blows. It finds the
## gaps in mail and plate.
func thrust() -> void:
	swings.thrust()


func dodge(dir: Vector3) -> void:
	legs.dodge(dir)


# ------------------------------------------------------------------ hooks

func on_blocked(heavy: bool) -> void:
	feel.on_blocked(heavy)


func weapon_weight() -> float:
	return float(wdef.get("weight", 1.0))


## The weapon you carry; without one, the moveset's own guard.
func held_def() -> Dictionary:
	return weapon_item.def() if weapon_item else {"guard": float(wdef.get("block_cost", 1.0))}


func carried_kg() -> float:
	return load_kg + (SHOULDER_KG if mods.get("shoulder", false) else 0.0)


## You are not told you were shoved back: you feel it (PlayerFeel.sent_back).
func tell_shoved(_result: String) -> void:
	pass


func sent_back(by: Vector3) -> void:
	feel.sent_back(by)


func guard_factor() -> float:
	var learned := float(mods.get("guard_cost", 1.0)) * (float(mods.get("shield_cost", 1.0)) if shield_on_arm else 1.0)
	return super() * learned


func on_stumble(t: float, push: Vector3) -> void:
	feel.on_stumble(t, push)


func on_guard_broken() -> void:
	feel.on_guard_broken()


func on_parried(_heavy: bool) -> void:
	feel.on_parried()


func on_staggered(_t: float) -> void:
	swings.staggered()


func on_hurt(heavy: bool, zone: String) -> void:
	feel.on_hurt(heavy, zone)


func on_death(_k: Fighter) -> void:
	voice("death")
	sweep.end()
	hurt_flash = 1.0


# ------------------------------------------------------------------ per frame

func _physics_process(dt: float) -> void:
	tick_fighter(dt)
	controls.budget_turn(dt)
	learning.live(dt)
	legs.hear_own_breath(dt)
	legs.tick_dodge_clock(dt)
	swings.tick(dt)
	hurt_flash = max(0.0, hurt_flash - dt * HURT_FLASH_FADE)
	feel.lean_with_blow()

	controls.bot_look(dt)
	rotation.y = yaw
	feel.kick_home(dt)
	cam.rotation.x = pitch + kick_rot.x
	posing.turn_torso(dt)
	cam.rotation.y = kick_rot.y + torso.x
	cam.rotation.x += torso.y

	if dead:
		head.position.y = lerp(head.position.y, DEAD_EYE, dt * DEAD_EYE_RATE)
		cam.rotation.z = lerp(cam.rotation.z, DEAD_ROLL, dt * DEAD_ROLL_RATE)
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= DEAD_GRAVITY * dt
		move_and_slide()
		return

	if not bot:
		controls.hold_guard(dt)
	legs.move(dt)
	swings.step(dt)
	feel.camera_feel(dt)


## Your own footfalls: quieter crouched, louder running; mail and plate rattle as you go.
func footfall(speed: float) -> void:
	legs.footfall(speed)
