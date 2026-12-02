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

signal shield_split   # your shield split on a blow: the raid takes it out of your kit

enum Phase { READY, WINDUP, CHARGE, STRIKE, FOLLOW, RECOVER, RECOIL, PUSH }

# on your feet
const WALK := 3.0        # a steady pace, a little under the browser version's 3.25 m/s
const RUN := 4.8         # Shift: running, 1.6 times a walk as in the browser version (hunger and thirst go twice as fast)
const CROUCH := 1.5
const SPRINT := 6.0      # (head-bob scale only)
const EYE := 1.62
const GIRTH := 0.34      # metres from the middle of you to your side: as near as your eye comes to a wall
const MOUSE_SENS := 0.0022
const STUNNED_FEET := 0.1     # how much of your pace is your own while you find your feet
const DODGE_DIST := 1.8   # metres: clear of a blow, not a leap
const DODGE_TIME := 0.3
const LAND_AFTER := 0.2        # seconds in the air before coming down counts as a landing
const HARD_LANDING := 7.5      # m/s falling: you grunt as you hit the ground
const SNEAK_NEAR := 10.0       # moving crouched this near a man who has not seen you teaches fieldcraft

# breath
const DODGE_BREATH := 6.0       # breath spent by a dodge, a jump, and each second of running
const JUMP_BREATH := 5.0
const RUN_BREATH := 4.5
const WINDED_UNTIL := 12.5      # run your breath out and you cannot run again until it is back past this
const PUSH_BREATH := 18.0   # what a push costs you (of a 50-point bar); on a guard it takes more (ShoveRules)
const UNARMED_STAM := 11.0   # a rig's swing with no weapon item behind it costs as an arming sword's, by its breath
const WINDED_SWING := 1.3   # out of breath, a blow and its recovery take this much longer

# your blows
## Each rig's blows were tuned for one weapon; another weapon on the same rig scales its harm and
## pace by its own numbers (the browser version's, in ItemDb).
const RIG_REF := {"sword": "arming_sword", "axe": "bearded_axe", "spear": "spear", "greatsword": "greatsword",
	"knife": "seax", "mace": "flanged_mace", "staff": "quarterstaff", "polearm": "halberd", "estoc": "estoc"}
## The harm each rig's blows were tuned for (its reference weapon's, before the 2026-12-02 rebalance):
## a weapon's blows are the rig's scaled by its own harm against this.
const RIG_TUNED_DMG := {"sword": 27.0, "axe": 33.0, "spear": 25.0, "greatsword": 42.0, "knife": 17.0, "mace": 26.0, "staff": 17.0, "polearm": 40.0, "estoc": 30.0}
const WEAR_PER_HIT := 0.003
const SHOULDER_KG := 15.0   # Shoulder: you shove as if this much heavier
const WINDUP_WEIGHT := 1.7    # drawing the blade back is slow and heavy
const STRIKE_WEIGHT := 0.9    # the cut itself is quick
const RECOVER_WEIGHT := 1.5   # and it takes a moment to bring the weight back under control

# the weapon in your hands, in view (ViewModel: where it is held and how it moves is ViewMoves)
const TORCH_UP := 4.5         # a torch comes up in a little under a quarter of a second
const TORCH_DOWN := 9.0       # and is out of the way of a blow or a guard in half that
const TORCH_SEEN := 1.5       # how much further off you are seen with a torch held up
const SHIELD_PUNCH := 0.14    # metres your shield goes out to meet a blow in a parry
const SHIELD_KNOCK := 0.07    # metres a blow knocks it back toward you
const SETTLE_TIME := 0.12
const ANTICIPATION := 0.5     # the wind-up goes a touch past where the blow is drawn and settles (ease-out-back strength)
const FOLLOW := 0.1           # seconds a blow carries on after it is spent
const COIL := 0.05            # radians the torso (and view) turns into a wind-up
const COIL_RATE := 0.0005     # how quickly it follows (fraction left per second)
const LEAN_RATE := 0.00001    # how quickly the eye follows a thrust in and out (fraction left per second)

# what a blow does to your view
const REEL_SHARE := 0.45
const REEL_FADE := 0.05       # fraction of the reel left after a second
const SHOVE_FADE := 0.007     # fraction of the shove left after a second (gone in about a fifth)
const JOLT_STIFF := 260.0
const JOLT_DAMP := 22.0

# what a raid sets (null or nothing in the arena)
var progress: Progress = null   # your levels, skills and talents
var mods := {}                   # what they give (Progress.mods)
var free_kg := 0.0              # load your strength makes nothing of
var full_breath := BreathRules.BREATH   # your breath at its fullest (talents add to it); starving halves it (Vitals)
var load_kg := 0.0        # what you wear and carry (Loadout.total_weight): it slows you (Burden)
var weapon_item: Item = null  # the weapon you carry; its stats scale the rig's blows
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

# your body and your view
var head: Node3D
var cam: Camera3D
var view: ViewModel           # your weapon, your shield and the arms that hold them, as you see them
var sword: Sword
var sweep: BladeSweep
var yaw := 0.0
var pitch := 0.0

# on your feet
var crouching := false
var sprinting := false
var winded := false
var _run_spent := false         # you ran your breath out and have not let go of Shift since (runs)
var walk_vel := Vector3.ZERO
var dodge_vel := Vector3.ZERO
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_chain := 0          # consecutive dodges: each one shorter (Vermintide's dodge efficiency)
var dodge_reset := 0.0
var leg_hurt_t := 0.0
var shove := Vector3.ZERO     # knocked back by a blocked blow: it carries you whatever you press
var reel := Vector3.ZERO      # staggering backwards after a broken guard (fades over about a second)
var _guard_held := 0.0          # how long you have held your guard up for
var _turn_left := INF          # radians you may still turn this frame (in a swing, SwingPace.turn_rate)
var _tilt_left := INF
var _air_t := 0.0
var _fall_speed := 0.0
var _sneak_t := 0.0
var _breath_t := 0.0
var _second_wind := false
var _cheated := false
var _last_health := -1.0

# the swing
var weapon_id := "sword"
var model_id := "sword"   # the weapon you see in your hand (Sword kinds)
var last_weapon := ""
var wdef: Dictionary = {}
var phase := Phase.READY
var phase_t := 0.0
var phase_len := 0.0
var swing := {}
var chain_i := -1
var heavy_i := -1
var chain_reset := 0.0
var attack_held := false
var released_early := false
var wind_from := 0.0              # how far through the wind-up it was last set on a new course
var buffer_t := 0.0
var hits_this_swing := 0
var _cut_into := {}             # this swing: man -> {"harm", "parts"} it has cut into, to go on through his other parts
var hold := ViewHold.ONE_HAND     # how your weapon is held (ViewHold): it sets every stance and cut
var pose_from := {}               # the weapon placed (ViewMoves) where the move in hand began
var placed := {}                  # the weapon placed where it is now, before a step's bob and a blow's jolt are added
var guard_blend := 0.0
var settle_t := 0.0               # easing out of a cancelled swing into the guard
var hitstop := 0.0
var drag := 1.0
var _shield_punch := 0.0          # your shield out to meet a blow (a parry), 1 easing to 0
var _shield_knock := 0.0          # your shield knocked back by a blow, easing to 0
var last_hand := Vector3.ZERO
var torso := Vector2.ZERO     # the torso's turn (yaw) and lean (pitch) with the swing

# what a blow does to your view
var bob_phase := 0.0
var shake := 0.0
var jolt := Vector3.ZERO      # the guard knocked back by a blocked blow (camera space), springs home
var jolt_v := Vector3.ZERO
var block_roll := 0.0         # the head tipped by a blocked blow
var lean_z := 0.0             # the head's lean into sideways movement
var lean_in := 0.0            # metres the eye has gone forward with a thrust (Stroke.leant_in)
var impact_flash := 0.0       # a blow on the guard dims the edges of sight, as a hit reddens them
var kick_rot := Vector2.ZERO   # camera kick (pitch, yaw), decays
var hurt_flash := 0.0


func _ready() -> void:
	display_name = "You"
	team = "player"
	fighter_ready()
	add_collider(GIRTH, 1.8)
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
	make_hitbox(self, "leg", Shapes.capsule_shape(0.24, 0.7), Transform3D(Basis(), Vector3(0, 0.4, 0)))
	make_hitbox(self, "stomach", Shapes.capsule_shape(0.26, 0.52), Transform3D(Basis(), Vector3(0, 0.98, 0)))
	make_hitbox(self, "chest", Shapes.capsule_shape(0.28, 0.56), Transform3D(Basis(), Vector3(0, 1.32, 0)))
	make_hitbox(head, "head", Shapes.ball_shape(0.14))
	if not bot:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _weapon_key(e: InputEvent) -> String:
	for i in Weapons.ORDER.size():
		if e.is_action_pressed("weapon_%d" % (i + 1)):
			return Weapons.ORDER[i]
	return ""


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
	sword = Weapons.make_model(model_id)
	view.take(sword, hold)
	sweep = BladeSweep.new(self, sword, wdef.reach)
	sweep.eye = cam
	sweep.lens = true
	sweep.view_reach = float(wdef.get("view_reach", 2.0))
	phase = Phase.READY
	chain_i = -1
	heavy_i = -1
	_apply_pose(_stance("ready"))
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
	progress = p
	mods = p.mods()
	full_breath = BreathRules.BREATH + float(mods.breath)
	max_stamina = full_breath
	stamina = max_stamina
	breath_back_mult = float(mods.breath_back)
	rocked_mult = float(mods.rocked)
	riposte_bonus = float(mods.riposte)
	free_kg = float(mods.free_kg)


## Points into a skill by use (Progress): you are told when it grows.
func gain(skill: String, pts: float) -> void:
	if progress == null:
		return
	var up := progress.add_skill(skill, pts)
	if up != "":
		say(up)


func parry_bonus() -> float:
	return float(mods.get("parry", 0.0))


## Hard to Kill: once a raid, a blow that would kill you leaves you on a sliver of the part it hit.
func cheats_death() -> bool:
	if _cheated or not mods.get("hard_to_kill", false) or body == null:
		return false
	_cheated = true
	for p in ["head", "chest"]:
		if float(body.hp[p]) <= 0.0:
			body.hp[p] = float(body.max_hp[p]) * 0.05
	say("You should be dead")
	return true


func weapon_model() -> String:
	return sword.kind if sword else ""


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


func _torch_wanted() -> bool:
	if not torch_out or dead:
		return false
	if hold == ViewHold.ONE_HAND:
		return true
	return phase == Phase.READY and not guard_up and guard_blend < 0.05


## Brings the torch up or down a step, taking it into the hand as it starts up and giving the
## hand back as it comes to rest.
func _carry_torch(dt: float) -> void:
	var wanted := _torch_wanted()
	torch_raised = move_toward(torch_raised, 1.0 if wanted else 0.0, dt * (TORCH_UP if wanted else TORCH_DOWN))
	view.light_torch(torch_raised > 0.0)


func is_crouched() -> bool:
	return crouching


func is_player_side() -> bool:
	return true


func in_a_swing() -> bool:
	return phase != Phase.READY


func swing_seen() -> Dictionary:
	if phase == Phase.CHARGE:
		return {"id": swing.hash(), "held": phase_t, "reach": float(wdef.get("view_reach", 2.0))}
	if phase != Phase.WINDUP:
		return {}
	return {"id": swing.hash(), "left": phase_len - phase_t, "reach": float(wdef.get("view_reach", 2.0))}


## A side that lets you be (Standing: friendly or sworn): your blows pass through its men, so a swing
## in a crowd never turns them on you.
func spares(other: Fighter) -> bool:
	return super(other) or (other is Raider and (other as Raider).friendly)


func on_shield_split() -> void:
	say("Your shield splits and falls away")
	take_up_shield(null)
	shield_split.emit()


## A stance of the hold your weapon is in (ViewMoves): the weapon placed.
func _stance(called: String) -> Dictionary:
	return ViewMoves.stance(hold, called)


## Where your weapon is on guard. Behind a shield it stays cocked by your shoulder while the
## shield takes the blows.
func _guard_stance() -> Dictionary:
	if shield_on_arm and (ViewMoves.STANCES[hold] as Dictionary).has("guard_behind_shield"):
		return _stance("guard_behind_shield")
	return _stance("guard")


## A placed weapon moved bodily by so much, in the eye's frame.
func _shifted(of: Dictionary, by: Vector3) -> Dictionary:
	return ViewMoves.nudged(of, Transform3D(Basis.IDENTITY, by))


## Where the shield on your arm is: lowered, raised with your guard, out a little further in a
## parry, knocked back and tipped by a blow.
func _shield_place() -> Transform3D:
	if view.shield == null or not is_instance_valid(view.shield):
		return Transform3D.IDENTITY
	var at := ViewMoves.shield(_ease(guard_blend), float(ShieldModel.ABOVE.get(view.shield.shape, 0.37)))
	at.origin += Vector3(0.0, 0.0, -SHIELD_PUNCH * _shield_punch + SHIELD_KNOCK * _shield_knock)
	at.basis = Basis(Vector3.RIGHT, 0.12 * _shield_knock) * at.basis
	return at


## Puts on the arms you see what you are wearing (worn): your own skin, and over it the sleeves
## of whatever is on your body. Call it again when that changes.
func dress_arms() -> void:
	if view == null:
		return
	var ids := {}
	for slot: String in worn:
		if worn[slot] != null:
			ids[slot] = str((worn[slot] as Item).id)
	view.dress(ids)


func _unhandled_input(e: InputEvent) -> void:
	if bot or frozen:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# in a swing the blow carries you: you can turn only so far each frame (SwingPace.turn_rate)
		var sens := MOUSE_SENS * Options.look()
		var turn := clampf(-e.relative.x * sens, -_turn_left, _turn_left)
		var tilt := clampf(-e.relative.y * sens * (-1.0 if Options.invert_mouse() else 1.0), -_tilt_left, _tilt_left)
		_turn_left -= absf(turn)
		_tilt_left -= absf(tilt)
		yaw += turn
		pitch = clamp(pitch + tilt, -1.45, 1.45)
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if e.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif arena_controls and (e.is_action_pressed("restart") or (dead and e.is_action_pressed("weapon_special"))):
		Raider.tokens.clear()
		get_tree().reload_current_scene()
		return
	if dead:
		return
	elif e.is_action_pressed("thrust"):
		thrust()
	elif e.is_action_pressed("attack"):
		press_attack()
	elif e.is_action_released("attack"):
		release_attack()
	elif e.is_action_pressed("guard"):
		cancel_into_guard()
	elif e.is_action_pressed("torch"):
		toggle_torch()
	elif arena_controls and e.is_action_pressed("swap_last") and phase == Phase.READY and last_weapon != "":
		equip(last_weapon)
	elif arena_controls and phase == Phase.READY and _weapon_key(e) != "":
		var w := _weapon_key(e)
		if w != weapon_id:
			equip(w)
	elif e.is_action_pressed("dodge"):
		var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if abs(v.x) > 0.3 or v.y > 0.3:
			dodge(_wish_dir())
		elif is_on_floor() and phase != Phase.CHARGE and stamina >= JUMP_BREATH * 0.5:
			spend(JUMP_BREATH)
			velocity.y = 4.3
			_jumped()


# ------------------------------------------------------------------ actions

func press_attack() -> void:
	attack_held = true
	if dead or busy or stagger_t > 0.0 or stumble_t > 0.0:
		return
	if guard_up:
		push()
		return
	if not _start_light():
		buffer_t = 0.3


func release_attack() -> void:
	attack_held = false
	if phase == Phase.WINDUP:
		if not released_early:
			var course := WindUp.let_go(phase_t, phase_len)
			pose_from = placed
			phase_len = float(course.length)
			wind_from = float(course.from)
		released_early = true
	elif phase == Phase.CHARGE:
		if phase_t >= 0.2:
			_release_heavy()


func cancel_into_guard() -> void:
	# recovery and follow-through can be cut short by raising the guard; doing it during a
	# wind-up or a charge is a feint, and an enemy who raised his guard to meet it is baited
	if phase in [Phase.WINDUP, Phase.CHARGE]:
		feint_at = now()
	if phase in [Phase.FOLLOW, Phase.RECOVER, Phase.WINDUP, Phase.CHARGE]:
		sweep.end()
		pose_from = placed
		phase = Phase.READY
		guard_blend = 0.3
		settle_t = SETTLE_TIME   # ease from the swing into the guard


## Whether the next blow may be begun straight out of this one: once its follow-through is over
## and the wrist has turned over, never from the middle of that, where the arm would be seen to
## flip round the weapon on its way to the next draw. One asked for sooner waits (buffer_t).
func _can_chain() -> bool:
	return phase == Phase.RECOVER


func _start_light() -> bool:
	if not (phase == Phase.READY or _can_chain()):
		return false
	if not BreathRules.can_swing(stamina, _swing_breath(false)):
		say("Out of breath")   # no blow is begun that cannot be paid for whole
		return false
	if phase == Phase.READY and chain_reset <= 0.0:
		chain_i = -1
		heavy_i = -1
	var chain: Array = wdef.light
	chain_i = (chain_i + 1) % chain.size()
	var speed := 0.85 if _can_chain() else 1.0  # follow-ups flow faster
	_begin_swing(chain[chain_i], false, speed)
	released_early = not attack_held
	wind_from = 0.0
	_enter(Phase.WINDUP, swing.windup)
	return true


func _begin_swing(entry: Dictionary, heavy: bool, speed: float) -> void:
	var blow := _blow_of(entry, heavy, speed)
	speed = float(blow.speed)
	var blow_type := str(blow.type)
	var kind: String = entry.cut
	swing = {
		"kind": kind, "keys": ViewMoves.cut(hold, kind), "heavy": heavy, "dmg": blow.dmg,
		"cleave": int(entry.get("cleave", 1)) + (int(mods.get("cleave", 0)) if heavy else 0), "stagger": float(entry.get("stagger", 0.6)),
		"lunge": float(entry.get("lunge", 0.0)), "pierce": bool(entry.get("pierce", false)) or blow_type == "pierce",
		"type": "pierce" if bool(entry.get("pierce", false)) else blow_type, "weapon": blow.weapon,
		"thrust": bool(entry.get("pierce", false)),
		# weight: the blade is slow to draw back and to recover, but the cut itself is quick
		"windup": float(entry.windup) * speed * WINDUP_WEIGHT * float((blow.weapon as Dictionary).get("windup", 1.0)),   # a halberd is slow to draw back
		# the swing covers the whole arc: a quick acceleration into the blow and a follow-through
		"strike": (float(entry.strike) * STRIKE_WEIGHT + 0.12) * speed,
		# the wrist turns over out of sight in a short follow-through; the weapon's weight tells in how long it takes to bring back
		"follow": FOLLOW * speed, "recover": (float(entry.recover) * RECOVER_WEIGHT * (1.0 + Body.ARM_WEAK * int(blow.arms)) + 0.05 * float(wdef.get("weight", 1.0))) * speed,
	}
	hits_this_swing = 0
	_cut_into = {}
	pose_from = placed
	drag = 1.0


## The blow a swing will deal: its harm, its pace, how it wounds (cut, pierce or blunt: BlowRules) and
## how much armour it ignores. The moveset's numbers, scaled by the weapon you carry and its edge, a
## bad arm, a riposte, and what you have learned (Progress.mods): harm, heavier heavies, quicker
## lights, the weapon family's skill.
func _blow_of(entry: Dictionary, heavy: bool, speed: float) -> Dictionary:
	var arms := body.arms_bad() if body else 0
	if body:
		speed *= body.swing_slow()   # as the browser version: a ruined right arm strikes a fifth slower
	var dmg := float(entry.dmg) * (body.harm_mult() if body else 1.0)
	var weapon: Dictionary = weapon_item.def() if weapon_item else {"type": str(wdef.get("type", "cut"))}
	if weapon_item and RIG_REF.has(weapon_id):
		var own := weapon_item.def()
		var ref := ItemDb.def(RIG_REF[weapon_id])
		dmg *= float(own.get("dmg", ref.dmg)) / float(RIG_TUNED_DMG.get(weapon_id, ref.dmg)) * ItemUse.edge_share(weapon_item.condition)
		speed *= float(own.get("blow", ref.blow)) / float(ref.blow)
	if riposte_t > 0.0:
		speed *= 0.7
		dmg *= 1.3 + float(mods.get("riposte", 0.0))
		riposte_t = 0.0
		say("Riposte")
	var family := str(Progress.FAMILY.get(weapon_id, ""))
	dmg *= float(mods.get("harm", 1.0)) * (float(mods.get("heavy_harm", 1.0)) if heavy else 1.0)
	speed *= (1.0 if heavy else float(mods.get("light_speed", 1.0))) * float((mods.get("swing", {}) as Dictionary).get(family, 1.0))
	return {"dmg": dmg, "speed": speed, "type": BlowRules.kind_of(weapon), "weapon": weapon, "arms": arms}


## What a blow of yours costs: the weapon's, a heavy more, less with the family's skill.
func _swing_breath(heavy: bool) -> float:
	var family := str(Progress.FAMILY.get(weapon_id, ""))
	return BreathRules.swing_cost(_weapon_stam(), heavy) * float((mods.get("swing_breath", {}) as Dictionary).get(family, 1.0))


## A blow costs its breath as it falls, by the weapon (BreathRules): a heavy more than twice a light,
## less with the weapon family's skill. Winding up, holding a heavy and feinting cost nothing. False
## if you were out of breath for it.
func _pay_breath() -> bool:
	var cost := _swing_breath(bool(swing.heavy))
	gain("vigor", 0.2)
	var had := stamina >= cost
	if not had:
		say("Out of breath")
	spend(cost)
	return had


func _release_heavy() -> void:
	Fx.sound(self, "swoosh", sword.tip_point(), 2.0, 0.8)
	_enter(Phase.STRIKE, swing.strike)


func push() -> void:
	var cost := PUSH_BREATH * (0.5 if mods.get("shoulder", false) else 1.0)
	if phase != Phase.READY or not BreathRules.can_swing(stamina, cost):
		return
	spend(cost)
	pose_from = placed
	guard_up = false
	_enter(Phase.PUSH, 0.32)


func _do_push_hit() -> void:
	Fx.sound(self, "thud", global_position + facing() + Vector3.UP, -2.0)
	shake = 0.12
	for f in get_tree().get_nodes_in_group("fighters"):
		var fi := f as Fighter
		if spares(fi) or fi.dead:
			continue
		var to := fi.global_position - global_position
		to.y = 0.0
		if to.length() < 2.2 and facing().dot(to.normalized()) > 0.35:
			# weight against weight (ShoveRules.shove): a lighter man goes down or is knocked back, a
			# heavier one gives a step or nothing; on a raised guard it costs him breath
			fi.take_shove(self, to.normalized())


## T or the middle button: a thrust, for a weapon that has one among its blows. It finds the
## gaps in mail and plate.
func thrust() -> void:
	if dead or busy or frozen or stagger_t > 0.0 or stumble_t > 0.0 or not (phase == Phase.READY or _can_chain()):
		return
	for entry in wdef.light:
		if str(entry.get("cut", "")) == "thrust":
			_begin_swing(entry, false, 1.0)
			released_early = true
			wind_from = 0.0
			_enter(Phase.WINDUP, swing.windup)
			return


func dodge(dir: Vector3) -> void:
	if dead or dodge_cd > 0.0 or stagger_t > 0.0 or stumble_t > 0.0 or stamina < DODGE_BREATH * 0.5:
		return
	if phase in [Phase.WINDUP, Phase.FOLLOW, Phase.RECOVER, Phase.CHARGE]:
		sweep.end()
		pose_from = placed
		_enter(Phase.RECOVER, 0.12)
	elif phase != Phase.READY:
		return
	if dir.length() < 0.1:
		dir = -facing()
	# costs breath, and each dodge in a quick chain carries you less far
	spend(DODGE_BREATH)
	var eff: float = [1.0, 0.85, 0.7, 0.55][mini(dodge_chain, 3)]
	dodge_chain += 1
	dodge_reset = 1.2
	dodge_vel = dir.normalized() * (DODGE_DIST * eff / DODGE_TIME)   # average speed over the sidestep
	gain("vigor", 1.0)
	dodge_t = DODGE_TIME
	dodge_cd = 0.45
	iframes = 0.3 * eff
	Fx.sound(self, "swoosh", global_position + Vector3.UP, -10.0, 0.6)


func _enter(p: Phase, length: float) -> void:
	if p == Phase.STRIKE:
		if not _pay_breath():
			# out of breath: the blow and what follows it come slow, and leave you open
			length *= WINDED_SWING
			swing.follow = float(swing.follow) * WINDED_SWING
			swing.recover = float(swing.recover) * WINDED_SWING
		sweep.begin()
		if swing.get("lunge", 0.0) > 0.0:
			dodge_vel = facing() * float(swing.lunge)
		Fx.sound(self, "swoosh", sword.tip_point(), -4.0, 1.25 if not swing.heavy else 0.9)
	elif phase == Phase.STRIKE:
		sweep.end()
	phase = p
	phase_t = 0.0
	phase_len = max(length, 0.01)


# ------------------------------------------------------------------ hooks

func on_blocked(heavy: bool) -> void:
	gain("guard", 1.0)
	# the blow lands on your guard: the weapon is knocked back toward you and away from the side
	# it came from, your head snaps back, you give a little ground, and steel sparks
	var strength := 1.7 if heavy else 1.0
	if last_attacker and is_instance_valid(last_attacker):
		strength *= last_attacker.weapon_weight()   # a halberd or a greatsword hits the guard harder
	var side := _blow_side()
	if side.z > 0.0:
		strength *= 1.4   # from behind: the guard is twisted round to meet it
	# it lands like a hit: the head is thrown back, sight dims at the edges, the breath is knocked
	# out of you (the shove and the stun come with it: on_stumble)
	jolt_v += Vector3(-side.x * 0.55, 0.3, 1.2) * strength
	kick_rot += Vector2(0.06, -side.x * 0.04) * strength
	shake = 0.6 * strength
	block_roll += -side.x * 0.05 * strength
	impact_flash = minf(1.0, 0.55 * strength)
	var at := _guard_contact()
	if shield_on_arm:
		_shield_knock = minf(1.5, strength)
	Fx.stopped(self, at, (cam.global_position - at).normalized() + Vector3.UP * 0.4, guard_rings(), 26 if heavy else 16, 3.0 if heavy else 0.0, 0.82 if heavy else 1.0)
	Fx.sound(self, "thud", global_position + Vector3.UP * 1.2, -2.0 if heavy else -6.0)
	if heavy:
		voice("oof", -4.0)


func weapon_weight() -> float:
	return float(wdef.get("weight", 1.0))


func weapon_kg() -> float:
	return float(weapon_item.def().weight) if weapon_item else super()


func carried_kg() -> float:
	return load_kg + (SHOULDER_KG if mods.get("shoulder", false) else 0.0)


## Kicked or shoved by a heavier man: sent back (through the shove that carries you whatever you
## press) and staggered, the head knocked about.
func shoved(result: String, dir: Vector3) -> void:
	if result == "unmoved":
		say("Unmoved")
		return
	stagger({"down": 1.0, "away": 0.75, "step": 0.3}[result], 0.5)
	shove += dir * float(ShoveRules.SHOVE_SPEED[result])
	kick_rot += Vector2(0.05, randf_range(-0.03, 0.03))
	impact_flash = maxf(impact_flash, 0.6)


func parries_free() -> bool:
	return weapon_item != null and bool(weapon_item.def().get("parry_free", false))


func guard_factor() -> float:
	var weapon_guard := float(weapon_item.def().get("guard", 1.0)) if weapon_item else float(wdef.get("block_cost", 1.0))
	var learned := float(mods.get("guard_cost", 1.0)) * (float(mods.get("shield_cost", 1.0)) if shield_on_arm else 1.0)
	return ShieldRules.guard_of(weapon_guard, shield_def()) * learned


## What a swing of the weapon in hand costs, before light or heavy (ItemDb "stam").
func _weapon_stam() -> float:
	return float(weapon_item.def().get("stam", UNARMED_STAM)) if weapon_item else UNARMED_STAM * float(wdef.get("breath", 1.0))


func on_stumble(t: float, push: Vector3) -> void:
	# rocked back on your heels: shoved, the guard pressed down toward you, the head dips; what
	# you were doing with your feet is lost
	shove += push
	walk_vel *= 0.2
	if t >= Fighter.BROKEN_STAGGER:
		reel = push * REEL_SHARE   # broken: you keep staggering back for a while, not just one shove
	jolt_v += Vector3(0.0, -0.4, 0.8) * minf(t / 0.25, 1.6)
	kick_rot += Vector2(0.03, 0.0) * minf(t / 0.25, 1.6)


## Your guard gives way (out of breath, smashed or shoved aside): the world lurches, sight dims,
## steel jars, and the breath is knocked out of you.
func on_guard_broken() -> void:
	shake = maxf(shake, 0.9)
	impact_flash = 1.0
	kick_rot += Vector2(0.09, randf_range(-0.05, 0.05))
	jolt_v += Vector3(randf_range(-0.3, 0.3), 0.4, 1.4)
	Fx.sound(self, "clang" if guard_rings() else "knock", _guard_contact(), 2.0, 0.75)
	Fx.sound(self, "thud", global_position + Vector3.UP * 1.2, 0.0)
	voice("pain", -2.0)


func on_parried(_heavy: bool) -> void:
	gain("guard", 4.0)
	# a clean parry: the head barely moves; steel on steel, a bright ring and more sparks
	if shield_on_arm:
		_shield_punch = 1.0
	var side := _blow_side()
	jolt_v += Vector3(-side.x * 0.3, 0.2, 0.6)
	kick_rot += Vector2(0.015, -side.x * 0.012)
	shake = 0.3
	var at := _guard_contact()
	Fx.stopped(self, at, (at - cam.global_position).normalized() + Vector3.UP * 0.5, guard_rings(), 34, 4.0, 1.2)


## Where the last blow came from, in camera space (x: -1 left, +1 right; z > 0 behind).
func _blow_side() -> Vector3:
	if last_attacker == null or not is_instance_valid(last_attacker):
		return Vector3(1, 0, -1)
	var local := cam.global_transform.basis.inverse() * (last_attacker.global_position - cam.global_position)
	return Vector3(signf(local.x) if absf(local.x) > 0.05 else 0.0, 0.0, signf(local.z))


## Where steel meets steel: partway up the blade, or the middle of the shield's face.
func _guard_contact() -> Vector3:
	var at := view.grip.global_position.lerp(sword.tip_point(), 0.55)
	if view.shield and is_instance_valid(view.shield):
		at = view.shield.to_global(view.shield.face)
	# both are drawn through the lens: the sparks fly from where they are seen to be
	return cam.global_transform * ViewHold.seen_at(cam.global_transform.affine_inverse() * at, cam.fov)


func on_staggered(_t: float) -> void:
	sweep.end()
	pose_from = placed
	phase = Phase.RECOIL
	phase_t = 0.0
	phase_len = 0.4


func on_hurt(heavy: bool, zone: String) -> void:
	torch_out = false   # a blow that lands knocks the torch down
	voice("pain" if heavy else "oof")
	if zone == "leg":
		leg_hurt_t = 4.0   # a cut leg slows you for a while
	shake = 0.45 if heavy else 0.3
	hurt_flash = 1.0
	kick_rot += Vector2(0.06, randf_range(-0.05, 0.05))
	Fx.sound(self, "flesh", head.global_position, 2.0)


func on_death(_k: Fighter) -> void:
	voice("death")
	sweep.end()
	hurt_flash = 1.0


# ------------------------------------------------------------------ per frame

func _physics_process(dt: float) -> void:
	tick_fighter(dt)
	_turn_budget(dt)
	_learn_by_living(dt)
	_winded(dt)
	dodge_cd = max(0.0, dodge_cd - dt)
	dodge_reset -= dt
	if dodge_reset <= 0.0:
		dodge_chain = 0
	buffer_t = max(0.0, buffer_t - dt)
	chain_reset = max(0.0, chain_reset - dt)
	hurt_flash = max(0.0, hurt_flash - dt * 1.5)
	if phase == Phase.STRIKE:
		# the head goes with the blow a little: the camera leans along the cut
		var dh := view.grip.position - last_hand
		kick_rot += Vector2(dh.y * 0.08, -dh.x * 0.12)
	last_hand = view.grip.position

	if bot and bot_has_look:
		var to := bot_look_at - head.global_position
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 1.0 - pow(0.001, dt))
		pitch = lerp(pitch, atan2(to.y, Vector2(to.x, to.z).length()), 1.0 - pow(0.001, dt))
	rotation.y = yaw
	kick_rot = kick_rot.lerp(Vector2.ZERO, 1.0 - pow(0.0005, dt))
	cam.rotation.x = pitch + kick_rot.x
	_torso(dt)
	cam.rotation.y = kick_rot.y + torso.x
	cam.rotation.x += torso.y

	if dead:
		head.position.y = lerp(head.position.y, 0.35, dt * 3.0)
		cam.rotation.z = lerp(cam.rotation.z, 1.2, dt * 2.0)
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= 20.0 * dt
		move_and_slide()
		return

	if not bot:
		var held := Input.is_action_pressed("guard") and not frozen and not busy
		if held and phase in [Phase.FOLLOW, Phase.RECOVER]:
			cancel_into_guard()   # held through a blow, the guard comes up as the blow is spent, as if pressed then
		var wants_guard := held and phase == Phase.READY and stagger_t <= 0.0
		_guard_held = _guard_held + dt if wants_guard else 0.0
		# a bad left arm: the guard takes a moment longer to come up (the browser version's)
		raise_guard(wants_guard and _guard_held >= (body.guard_delay() if body else 0.0))
	_move(dt)
	_swing(dt)
	_camera_feel(dt)


func _wish_dir() -> Vector3:
	if frozen:
		return Vector3.ZERO
	var v := bot_move if bot else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return (transform.basis * Vector3(v.x, 0, v.y)).limit_length(1.0)


## Hardiness grows from being hurt and living; fieldcraft from moving low and unseen near men who
## would kill you (a second at a time, within SNEAK_NEAR of one who has not seen you).
func _learn_by_living(dt: float) -> void:
	if progress == null or dead:
		return
	if _last_health >= 0.0 and health < _last_health:
		gain("hardiness", (_last_health - health) * 0.08)
	_last_health = health
	_sneak_t += dt
	if _sneak_t < 1.0:
		return
	_sneak_t = 0.0
	if not crouching:
		return
	for f in get_tree().get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.dead and not r.engaged and not r.sees_target and r.global_position.distance_to(global_position) < SNEAK_NEAR:
			gain("fieldcraft", 0.15)
			return


## What you may turn this frame: all you like at rest; in a swing, as fast as SwingPace.turn_rate
## lets the blow carry you round.
func _turn_budget(dt: float) -> void:
	var rate := SwingPace.turn_rate(_turn_kind(), _turn_part(), float(wdef.get("view_reach", 2.0)))
	_turn_left = rate * dt if rate < INF else INF
	_tilt_left = _turn_left


func _turn_kind() -> String:
	if phase == Phase.CHARGE:
		return "heavy"
	return "heavy" if swing.get("heavy", false) else "light"


func _turn_part() -> String:
	match phase:
		Phase.WINDUP, Phase.CHARGE:
			return "windup"
		Phase.STRIKE, Phase.FOLLOW:
			return "strike"
		Phase.RECOVER:
			return "recover"
	return ""


## What your feet are doing in a swing, for SwingPace.footwork: "light", "heavy", "recover" or "".
func _swing_kind() -> String:
	match phase:
		Phase.CHARGE:
			return "heavy"
		Phase.WINDUP, Phase.STRIKE, Phase.FOLLOW:
			return "heavy" if swing.get("heavy", false) else "light"
		Phase.PUSH:
			return "light"
		Phase.RECOVER:
			return "recover"
	return ""


func _move(dt: float) -> void:
	_run_or_walk()
	var felt_kg := maxf(0.0, load_kg - free_kg)   # what your load is to you, past what your strength makes nothing of
	if sprinting:
		spend(RUN_BREATH * Burden.breath(felt_kg) * dt)
		gain("vigor", 0.25 * dt)
	var target := _wish_dir() * _pace(felt_kg, dt)
	# weight has momentum: the more you carry, the longer to get going, to stop and to turn
	var rate := Burden.accel(load_kg) if target.length() > walk_vel.length() else Burden.decel(load_kg)
	if not is_on_floor():
		rate *= 0.25
	var flat: Vector3
	if dodge_t > 0.0:
		# a dodge is a fixed sidestep: just far enough to clear a blow, walking paused meanwhile
		dodge_t -= dt
		var k := clampf(dodge_t / DODGE_TIME, 0.0, 1.0)
		flat = dodge_vel * (0.4 + 1.2 * k)          # quick off the mark, settling at the end
		walk_vel = walk_vel.move_toward(Vector3.ZERO, Burden.decel(load_kg) * dt)
		if dodge_t <= 0.0:
			dodge_vel = Vector3.ZERO
	else:
		walk_vel = walk_vel.move_toward(target, rate * dt)
		flat = walk_vel + dodge_vel + shove + reel   # dodge_vel here only carries a lunge; shove and reel: knocked back
		dodge_vel = dodge_vel.move_toward(Vector3.ZERO, 26.0 * dt)
	velocity.x = flat.x
	velocity.z = flat.z
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -0.5
	else:
		velocity.y -= 14.0 * dt
	move_and_slide()
	_touch_down(dt)
	var eye := EYE - (0.55 if crouching else 0.0)
	head.position.y = lerp(head.position.y, eye, 1.0 - pow(0.0001, dt))


## Crouching, or running with Shift. Winded, as in the browser version: run your breath out and you
## walk until it is back past WINDED_UNTIL and you have let go of Shift (no stutter between running
## and walking while it is held); Second Wind gives half of it back once a raid.
func _run_or_walk() -> void:
	crouching = (not bot) and not frozen and Input.is_action_pressed("crouch")
	var wants_run := (not bot) and not frozen and not crouching and not busy and not guard_up and phase == Phase.READY and Input.is_action_pressed("sprint") and _wish_dir().length() > 0.1
	if stamina <= 0.0 and mods.get("second_wind", false) and not _second_wind:
		_second_wind = true
		stamina = max_stamina * 0.5
		say("Second wind")
	if stamina <= 0.0:
		winded = true
		_run_spent = true
	elif stamina > WINDED_UNTIL:
		winded = false
	if not Input.is_action_pressed("sprint"):
		_run_spent = false
	sprinting = Player.runs(wants_run, winded, _run_spent)


## Whether you run: Shift held and moving, not winded, and Shift let go since you last ran your
## breath out. Held through being winded, it does not start you running again the moment a little
## breath is back (which only ran it out again, and kept it there).
static func runs(wants_run: bool, is_winded: bool, spent_since: bool) -> bool:
	return wants_run and not is_winded and not spent_since


## How fast you go this frame: crouched, walking or running, slowed by your load (Burden), by binding
## a wound, by bad legs, by a swing's footwork (SwingPace), by your guard, a stagger or finding
## your feet, and by a cut leg.
func _pace(felt_kg: float, dt: float) -> float:
	var speed := (CROUCH if crouching else (RUN * float(mods.get("run", 1.0)) if sprinting else WALK)) * Burden.pace(felt_kg)
	if busy:
		speed *= 0.5
	if body:
		speed *= body.pace_mult()
	var backwards := _wish_dir().dot(Vector3(facing().x, 0, facing().z).normalized()) < -0.3
	speed *= SwingPace.footwork(_swing_kind(), weapon_kg(), backwards)
	if guard_up:
		speed *= 0.7
	if stagger_t > 0.0:
		speed *= 0.35
	elif stumble_t > 0.0:
		speed *= STUNNED_FEET   # finding your feet after a blow on the guard
	if leg_hurt_t > 0.0:
		leg_hurt_t -= dt
		speed *= 0.7
	return speed


## Coming down after a jump or a fall: the thump of your feet, harder the further you fell.
func _touch_down(dt: float) -> void:
	if is_on_floor():
		if _air_t >= LAND_AFTER:
			_landed(_fall_speed)
		_air_t = 0.0
		_fall_speed = 0.0
	else:
		_air_t += dt
		_fall_speed = maxf(_fall_speed, -velocity.y)


func _camera_feel(dt: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and spd > 0.3:
		bob_phase += dt * (5.5 + spd * 1.6)
	var amt := clampf(spd / SPRINT, 0.0, 1.0)
	var bob := Vector3(cos(bob_phase) * 0.02, abs(sin(bob_phase)) * 0.03, 0) * amt
	shake = max(0.0, shake - dt * 1.6)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.025
	cam.position = bob + jitter
	# the guard's jolt: a stiff, damped spring back to where the hands were
	jolt_v += (-JOLT_STIFF * jolt - JOLT_DAMP * jolt_v) * dt
	jolt += jolt_v * dt
	block_roll = lerpf(block_roll, 0.0, 1.0 - pow(0.002, dt))
	reel = reel * pow(REEL_FADE, dt)
	shove = shove * pow(SHOVE_FADE, dt)
	impact_flash = maxf(0.0, impact_flash - dt * 2.2)
	# stunned on the guard: the head sags while you find your feet
	cam.position.y -= 0.06 * clampf(stumble_t / 0.3, 0.0, 1.0)
	var side_v := transform.basis.x.dot(velocity)
	# a dodge dips the head and leans into it
	var dodging := dodge_t > 0.0
	cam.position.y -= 0.07 * clampf(dodge_t / DODGE_TIME, 0.0, 1.0)
	lean_z = lerp(lean_z, -side_v * (0.02 if dodging else 0.007), 1.0 - pow(0.001, dt))
	cam.rotation.z = lean_z + block_roll
	lean_in = lerpf(lean_in, _leaning_in(), 1.0 - pow(LEAN_RATE, dt))
	cam.position.z -= lean_in


## How far you lean into the blow in hand: with a thrust as it is driven home and held there, and
## not at all with a cut.
func _leaning_in() -> float:
	if phase not in [Phase.STRIKE, Phase.FOLLOW] or str(swing.get("kind", "")) != "thrust":
		return 0.0
	return Stroke.leant_in(swing.keys, placed)


# ------------------------------------------------------------------ the sword

func _swing(dt: float) -> void:
	if hitstop > 0.0:
		hitstop -= dt   # the blade bites and holds for a moment
		return
	phase_t += dt * (drag if phase == Phase.STRIKE else 1.0)
	_shield_punch = move_toward(_shield_punch, 0.0, dt * 5.0)
	_shield_knock = move_toward(_shield_knock, 0.0, dt * 6.0)
	var u := clampf(phase_t / phase_len, 0.0, 1.0)
	_carry_torch(dt)
	if phase != Phase.READY:
		guard_blend = 0.0   # the guard eases up again from wherever the hands are, never snaps
	match phase:
		Phase.READY:
			_at_the_ready(dt)
		Phase.WINDUP:
			_winding_up(u)
		Phase.CHARGE:
			_charging()
		Phase.STRIKE:
			_striking(u)
		Phase.FOLLOW:
			_following_through(u)
		Phase.RECOVER:
			_recovering(u)
		Phase.RECOIL:
			var back := _shifted(_stance("ready"), Vector3(0.08, 0.06, 0.1) * sin(u * PI))
			_apply_pose(ViewMoves.between(pose_from, back, _ease_out(u)))
			if u >= 1.0 and stagger_t <= 0.0:
				pose_from = placed
				_enter(Phase.RECOVER, 0.15)
		Phase.PUSH:
			_pushing(u, dt)


## At the ready, the guard coming up or down (about 0.14 s to raise), easing out of a cancelled swing;
## a blow asked for while busy comes now.
func _at_the_ready(dt: float) -> void:
	guard_blend = move_toward(guard_blend, 1.0 if guard_up else 0.0, dt * 7.0)
	var idle := _shifted(_stance("ready"), Vector3(0, sin(now() * 1.7) * 0.004, 0))
	var stand := ViewMoves.between(idle, _guard_stance(), _ease(guard_blend))
	if settle_t > 0.0:
		settle_t -= dt
		stand = ViewMoves.between(pose_from, stand, _ease(1.0 - maxf(settle_t, 0.0) / SETTLE_TIME))
	_apply_pose(stand)
	if buffer_t > 0.0 and stagger_t <= 0.0 and stumble_t <= 0.0 and not guard_up:
		buffer_t = 0.0
		_start_light()


## The wind-up. A blow already let go is drawn at once, rising a touch past the top before settling
## into it (anticipation). One still held may yet become a heavy blow: it gathers toward where that
## heavy is drawn, and let go on the way is drawn for the light blow from wherever it has got to
## (WindUp). Still held at the top, it becomes a charged heavy.
func _winding_up(u: float) -> void:
	var to: Dictionary = _drawn_toward()[0]
	if _may_grow_heavy():
		var risen := ViewMoves.between(pose_from, _stance("ready"), WindUp.risen(phase_t))
		_apply_pose(ViewMoves.between(risen, to, WindUp.gathered(phase_t, phase_len)))
	else:
		# the weapon turns as fast as the hand goes: a hand that got there first would have its arm still set for where it came from
		_apply_pose(ViewMoves.between(pose_from, to, _ease_back(WindUp.through(u, wind_from), ANTICIPATION * weapon_weight())))
	if u < 1.0:
		return
	if _may_grow_heavy():
		var hchain: Array = wdef.heavy
		heavy_i = (heavy_i + 1) % hchain.size()
		_begin_swing(hchain[heavy_i], true, 1.0)
		_enter(Phase.CHARGE, 0.25)
	else:
		_enter(Phase.STRIKE, swing.strike)


## Whether the blow being wound up is still held, and so will be a heavy one if it is held to the
## top: only with the breath for a heavy; without it, it falls as the light it began as.
func _may_grow_heavy() -> bool:
	return phase == Phase.WINDUP and attack_held and not released_early and BreathRules.can_swing(stamina, _swing_breath(true))


## The keys of the blow the weapon is being drawn for: the next heavy blow's while a wind-up is
## still held, otherwise those of the blow in hand (WindUp).
func _drawn_toward() -> Array:
	var heavies: Array = wdef.heavy
	var next := str(heavies[(heavy_i + 1) % heavies.size()].cut)
	return ViewMoves.cut(hold, WindUp.drawn_for(str(swing.kind), next, _may_grow_heavy()))


## A heavy held back: drawn a little further, trembling with the strain. Let go, it falls.
func _charging() -> void:
	var tremble := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.002 * minf(phase_t, 1.0)
	var drawn := _shifted(swing.keys[0], WindUp.HELD_BACK + tremble)
	_apply_pose(ViewMoves.between(pose_from, drawn, _ease_out(minf(phase_t / 0.25, 1.0))))
	if not attack_held and phase_t >= 0.2:
		_release_heavy()


## The blow: one continuous arc, swung like a person swings: speed builds into the blow, peaks as it
## meets the target (the middle of the arc), and bleeds away through the follow-through. The blade
## lags the hand early on and whips through (Stroke).
func _striking(u: float) -> void:
	_apply_pose(Stroke.struck(swing.keys, u, weapon_weight()))
	for h in sweep.step(get_world_3d().direct_space_state):
		_land(h)
	if phase == Phase.STRIKE and u >= 1.0:
		_enter(Phase.FOLLOW, swing.follow)


## The weapon's momentum carries the arm on past the end of the cut, and it settles there.
func _following_through(u: float) -> void:
	# the wrist turns over as the blow dies, so that the weapon goes back without turning over
	_apply_pose(Stroke.followed(swing.keys, u, weapon_weight()))
	if u >= 1.0:
		pose_from = placed
		_enter(Phase.RECOVER, swing.recover)


## Back to the ready, or straight into the next blow if one was asked for. A blow ends below what
## you see, so the weapon is hauled up quickly at first, to be back in sight early, and settles
## slowly; the weight drops a little on the way, not a straight line.
func _recovering(u: float) -> void:
	_apply_pose(Stroke.brought_back(pose_from, _stance("ready"), u, weapon_weight()))
	chain_reset = 0.5
	if buffer_t > 0.0:
		buffer_t = 0.0
		_start_light()
	elif u >= 1.0:
		_enter(Phase.READY, 0.0)


## A shove with the guard; held on, it becomes the push attack.
func _pushing(u: float, dt: float) -> void:
	var t := sin(minf(u * 1.4, 1.0) * PI)
	_apply_pose(ViewMoves.between(_guard_stance(), _stance("push"), t))
	if phase_t - dt < 0.08 and phase_t >= 0.08:
		_do_push_hit()
	if u < 1.0:
		return
	if attack_held:
		_begin_swing(wdef.push_attack, false, 0.8)
		_enter(Phase.STRIKE, swing.strike)
	else:
		_enter(Phase.READY, 0.0)


## What the weapon in hand makes of this swing's blow (Blow.of_weapon): a thrust is all point.
func _arm_blow(blow: Blow) -> void:
	blow.of_weapon(swing.get("weapon", {}), bool(swing.heavy))
	if bool(swing.get("thrust", false)):
		blow.as_thrust()


## Your blow, already into a man, goes on through another part of him: each part it crosses
## takes it, less by each part it has cut through (BlowRules.cleave_share). Not a man whose guard
## stopped it.
func _cut_on(h: Dictionary) -> void:
	var target: Fighter = h.fighter
	if not _cut_into.has(target):
		return
	var cut: Dictionary = _cut_into[target]
	var blow := Blow.new(self, float(cut.harm) * BlowRules.cleave_share(int(cut.parts)), h.zone)
	blow.part = str(h.get("part", ""))
	blow.heavy = swing.stagger >= 1.0 or swing.heavy
	_arm_blow(blow)
	blow.cleave = true
	cut.parts = int(cut.parts) + 1
	target.cleave_through(blow)
	Fx.blood(get_parent(), h.point, (h.point - target.global_position - Vector3.UP).normalized() + Vector3.UP * 0.3, 8)


func _land(h: Dictionary) -> void:
	var target: Fighter = h.fighter
	if h.get("again", false):
		_cut_on(h)
		return
	if hits_this_swing >= swing.cleave:
		return
	# each body the blade passes through takes it slower and blunts it
	var falloff: float = [1.0, 0.75, 0.6, 0.5, 0.45, 0.4][mini(hits_this_swing, 5)]
	var staggers: bool = swing.stagger >= 1.0
	# a man who never saw you coming (Backstab, and your fieldcraft grows by it)
	var unaware := target is Raider and not (target as Raider).engaged and (target as Raider).awareness < Senses.SUSPECT
	var harm: float = swing.dmg * falloff * ((1.0 + float(mods.get("backstab", 0.0))) if unaware else 1.0)
	var blow := Blow.new(self, harm, h.zone)
	blow.part = str(h.get("part", ""))
	blow.heavy = staggers or swing.heavy
	_arm_blow(blow)
	blow.stagger_power = swing.stagger
	var result := target.receive_blow(blow)
	var point: Vector3 = h.point
	match result:
		"hit", "guardbreak":
			hits_this_swing += 1
			_cut_into[target] = {"harm": harm, "parts": 1, "zone": h.zone}
			var family := str(Progress.FAMILY.get(weapon_id, ""))
			if family != "":
				gain(family, 3.0 if h.zone == "head" else 1.5)
			gain("might", harm * 0.04)
			if unaware:
				gain("fieldcraft", 6.0)
			if weapon_item and weapon_item.def().get("cond", false):
				weapon_item.condition = maxf(0.05, weapon_item.condition - WEAR_PER_HIT)
			hitstop = (0.1 if swing.heavy else 0.065) * (1.0 if hits_this_swing == 1 else 0.5)
			drag = 0.55 / hits_this_swing     # the edge drags through
			shake = 0.18 if swing.heavy else 0.1
			kick_rot += Vector2(-0.015, -signf(view.grip.position.x) * 0.02)
			Fx.blood(get_parent(), point, (point - target.global_position - Vector3.UP).normalized() + Vector3.UP * 0.3, 26 if swing.heavy else 16)
			Fx.sound(self, Fx.blow_on(target.armor), point, 3.0 if swing.heavy else 0.0)
			if target.has_method("hitstop"):
				target.hitstop(hitstop)
			# no other man is taken once it has cut through as many as it can (above), but it goes
			# on through every part of those it is in (_cut_on)
		"block", "parry", "glance", "guarddown":
			# steel on steel (or on plate): the blade bounces back
			sweep.end()
			hitstop = 0.06
			var rings: bool = Contact.rings_on_harness(weapon_model()) if result == "glance" else target.guard_rings()
			Fx.stopped(self, point, (cam.global_position - point).normalized() + Vector3.UP * 0.5, rings, 22 if swing.heavy else 14, 0.0, 0.9 if result == "parry" else 1.0)
			pose_from = placed
			shake = 0.25
			kick_rot += Vector2(0.03, 0.0)
			if result == "block" or result == "glance":
				_enter(Phase.RECOIL, 0.3)


## Puts the weapon where a move has it (the weapon placed: ViewMoves) with what your body adds on
## top: it bobs with each step, and is knocked back and tipped by a blow on your guard. Your shield
## goes where the guard has it, and your arms follow both (ViewModel).
##
## Turning your head adds nothing: the weapon and the arms are fixed in the view, as they are fixed
## to you. They once lagged a turn, shifted and swung about the grip by how fast you turned, and
## the arms, worked back from the hands afresh, went with them: "turning my screen results in my
## arms moving all over. The arms should be in a fixed location" (the user, 2026-12-01).
func _apply_pose(to: Dictionary) -> void:
	placed = to
	var grip: Vector3 = (to.at as Transform3D).origin
	var step := clampf(Vector2(velocity.x, velocity.z).length() / WALK, 0.0, 1.0)
	var bob := Vector3(cos(bob_phase) * 0.0085, -absf(sin(bob_phase)) * 0.0115, 0.0) * step
	var turn := Basis.IDENTITY.rotated(Vector3.FORWARD, -jolt.x * 2.0).rotated(Vector3.RIGHT, jolt.z * 1.5).orthonormalized()
	var about_grip := Transform3D(Basis.IDENTITY, grip + bob + jolt) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -grip)
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var torch_place := ViewMoves.torch(torch_raised)
	torch_place.origin += bob * 1.4
	view.pose(ViewMoves.nudged(to, about_grip), _shield_place(), size.x / maxf(size.y, 1.0), torch_place, torch_raised)


## Ease out with an overshoot of strength s (0 = none): goes a little past 1 and settles.
func _ease_back(t: float, s: float) -> float:
	var u := t - 1.0
	return 1.0 + (s + 1.0) * u * u * u + s * u * u


## Coil into the wind-up (the view turns toward the side the blow comes from, and up for one
## from above), unwind through the cut and a little past, settle back on recovery.
func _torso(dt: float) -> void:
	var want := Vector2.ZERO
	if swing.has("keys") and (swing.keys as Array).size() >= 3 and phase in [Phase.WINDUP, Phase.CHARGE, Phase.STRIKE, Phase.FOLLOW]:
		var k: Array = _drawn_toward()
		var travel: Vector3 = (k[2].at as Transform3D).origin - (k[0].at as Transform3D).origin
		var side := clampf(travel.x * 2.0, -1.0, 1.0)
		var drop := clampf(-travel.y * 2.0, -1.0, 1.0)
		var coil := Vector2(side, drop * 0.6) * COIL * weapon_weight()
		var u := clampf(phase_t / maxf(phase_len, 0.001), 0.0, 1.0)
		match phase:
			Phase.WINDUP, Phase.CHARGE:
				want = coil
			Phase.STRIKE:
				want = coil.lerp(-coil * 0.6, Stroke.swung(u))
			Phase.FOLLOW:
				want = -coil * 0.6
	torso = torso.lerp(want, 1.0 - pow(COIL_RATE, dt))


func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _ease_out(t: float) -> float:
	return 1.0 - (1.0 - t) * (1.0 - t)


## Your own footfalls: quieter crouched, louder running; mail and plate rattle as you go.
func footfall(speed: float) -> void:
	Sounds.step(self, global_position, _harness(), speed, true, crouching)
	# and men near by may hear it (Senses): crouched barely, running far, louder in armour or water
	var wet := Sounds.surface_at(global_position) == "water"
	Raider.hear_step(get_tree(), global_position, Senses.step_heard(crouching, sprinting, Burden.pace(maxf(0.0, load_kg - free_kg)), wet) * float(mods.get("heard", 1.0)))


## What your armour sounds like as you move: "plate", "mail" or "".
func _harness() -> String:
	var kit := ""
	for slot in ["body", "legs"]:
		var it: Item = worn.get(slot)
		if it:
			var id := it.id
			if id.contains("plate") or id == "brigandine":
				kit = "plate"
			elif id.contains("mail") and kit == "":
				kit = "mail"
	return kit


## Pushing off for a jump: a scuff of the feet and the gear on you shifting.
func _jumped() -> void:
	Sounds.step(self, global_position, _harness(), 4.5, true)
	Sounds.near(self, "cloth", -14.0, 1.1, Sounds.STEPS)


## Coming down: both feet, a soft thud the harder the fall, the head dipping with it.
func _landed(fall: float) -> void:
	var k := clampf((fall - 2.0) / 6.0, 0.0, 1.0)
	Sounds.step(self, global_position, _harness(), 3.0 + 4.0 * k, true)
	Sounds.near(self, "thump", lerpf(-18.0, -6.0, k), 0.8, Sounds.STEPS)
	get_tree().create_timer(0.07).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.step(self, global_position, "", 2.0 + 3.0 * k, true))
	kick_rot += Vector2(-0.015 - 0.03 * k, 0.0)
	if fall >= HARD_LANDING:
		voice("oof", -6.0)


## Winded, you hear yourself breathe.
func _winded(dt: float) -> void:
	_breath_t -= dt
	if stamina < max_stamina * 0.15 and _breath_t <= 0.0 and not dead:
		_breath_t = 1.4
		Sounds.flat(self, "breath", -8.0)
