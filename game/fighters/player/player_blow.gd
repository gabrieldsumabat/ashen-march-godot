class_name PlayerBlow
extends RefCounted
## What a blow of the player's is made of and what it does where it lands. A swing begins as the
## moveset's numbers scaled by the weapon in hand, its edge, a bad arm, a riposte and what you have
## learned; its breath is paid as it falls; where the blade meets a man it harms him, wears the
## weapon, drags in the flesh and goes on through his other parts. How the blow is paced through
## its phases is PlayerSwing.

const WEAR_PER_HIT := 0.003
const WINDUP_WEIGHT := 1.7    # drawing the blade back is slow and heavy
const STRIKE_WEIGHT := 0.9    # the cut itself is quick
const RECOVER_WEIGHT := 1.5   # and it takes a moment to bring the weight back under control
const STRIKE_ARC := 0.12      # seconds added to the cut for the arc's acceleration and follow-through
const RECOVER_PER_WEIGHT := 0.05   # and for each of the weapon's weight, to bring it back
const FOLLOW := 0.1           # seconds a blow carries on after it is spent
const WINDED_SWING := 1.3   # out of breath, a blow and its recovery take this much longer
const RIPOSTE_SPEED := 0.7
const RIPOSTE_HARM := 1.3
const VIGOR_PER_BLOW := 0.2
const FAMILY_GAIN_HEAD := 3.0
const FAMILY_GAIN_BODY := 1.5
const MIGHT_PER_HARM := 0.04
const AMBUSH_GAIN := 6.0
const HIT_FALLOFF := [1.0, 0.75, 0.6, 0.5, 0.45, 0.4]   # each body the blade passes through takes it slower and blunts it
const HITSTOP_HEAVY := 0.1
const HITSTOP_LIGHT := 0.065
const HITSTOP_NEXT := 0.5      # a second body hit in a swing stops the blade for this share as long
const DRAG := 0.55             # the edge drags through
const SHAKE_HEAVY := 0.18
const SHAKE_LIGHT := 0.1
const HIT_KICK := Vector2(-0.015, 0.02)
const BLOOD_HEAVY := 26
const BLOOD_LIGHT := 16
const BLOOD_CUT_ON := 8
const BLOOD_LIFT := 0.3
const HIT_VOLUME_HEAVY := 3.0
const BLOCKED_HITSTOP := 0.06
const BLOCKED_SPARKS_HEAVY := 22
const BLOCKED_SPARKS_LIGHT := 14
const BLOCKED_SPARK_SCALE := 0.9
const BLOCKED_SHAKE := 0.25
const BLOCKED_KICK := Vector2(0.03, 0.0)
const BLOCKED_RECOIL := 0.3
const MIN_CONDITION := 0.05
const STAGGERS_AT := 1.0       # a blow with this much stagger power is a heavy one to him that takes it
const DEFAULT_STAGGER := 0.6

var you: Player
var hits_this_swing := 0
var cut_into := {}             # this swing: man -> {"harm", "parts"} it has cut into, to go on through his other parts


func _init(player: Player) -> void:
	you = player


## Makes the swing of a blow: its keys, harm, pace and what it wounds with.
func begin(entry: Dictionary, heavy: bool, speed: float) -> void:
	var blow := of(entry, heavy, speed)
	speed = float(blow.speed)
	var blow_type := str(blow.type)
	var kind: String = entry.cut
	you.swing = {
		"kind": kind, "keys": ViewMoves.cut(you.hold, kind), "heavy": heavy, "dmg": blow.dmg,
		"cleave": int(entry.get("cleave", 1)) + (int(you.mods.get("cleave", 0)) if heavy else 0), "stagger": float(entry.get("stagger", DEFAULT_STAGGER)),
		"lunge": float(entry.get("lunge", 0.0)), "pierce": bool(entry.get("pierce", false)) or blow_type == "pierce",
		"type": "pierce" if bool(entry.get("pierce", false)) else blow_type, "weapon": blow.weapon,
		"thrust": bool(entry.get("pierce", false)),
		# weight: the blade is slow to draw back and to recover, but the cut itself is quick
		"windup": float(entry.windup) * speed * WINDUP_WEIGHT * float((blow.weapon as Dictionary).get("windup", 1.0)),   # a halberd is slow to draw back
		# the swing covers the whole arc: a quick acceleration into the blow and a follow-through
		"strike": (float(entry.strike) * STRIKE_WEIGHT + STRIKE_ARC) * speed,
		# the wrist turns over out of sight in a short follow-through; the weapon's weight tells in how long it takes to bring back
		"follow": FOLLOW * speed, "recover": (float(entry.recover) * RECOVER_WEIGHT * (1.0 + Body.ARM_WEAK * int(blow.arms)) + RECOVER_PER_WEIGHT * float(you.wdef.get("weight", 1.0))) * speed,
	}
	hits_this_swing = 0
	cut_into = {}
	you.pose_from = you.placed
	you.drag = 1.0


## The blow a swing will deal: its harm, its pace, how it wounds (cut, pierce or blunt: BlowRules) and
## how much armour it ignores. The moveset's numbers, scaled by the weapon you carry and its edge, a
## bad arm, a riposte, and what you have learned (Progress.mods): harm, heavier heavies, quicker
## lights, the weapon family's skill.
func of(entry: Dictionary, heavy: bool, speed: float) -> Dictionary:
	var arms := you.body.arms_bad() if you.body else 0
	if you.body:
		speed *= you.body.swing_slow()   # as the browser version: a ruined right arm strikes a fifth slower
	var dmg := float(entry.dmg) * (you.body.harm_mult() if you.body else 1.0)
	var weapon: Dictionary = you.weapon_item.def() if you.weapon_item else {"type": str(you.wdef.get("type", "cut"))}
	if you.weapon_item and Player.RIG_REF.has(you.weapon_id):
		var own := you.weapon_item.def()
		var ref := ItemDb.def(Player.RIG_REF[you.weapon_id])
		dmg *= float(own.get("dmg", ref.dmg)) / float(Player.RIG_TUNED_DMG.get(you.weapon_id, ref.dmg)) * ItemUse.edge_share(you.weapon_item.condition)
		speed *= float(own.get("blow", ref.blow)) / float(ref.blow)
	if you.riposte_t > 0.0:
		speed *= RIPOSTE_SPEED
		dmg *= RIPOSTE_HARM + float(you.mods.get("riposte", 0.0))
		you.riposte_t = 0.0
		you.say("Riposte")
	var family := str(Progress.FAMILY.get(you.weapon_id, ""))
	dmg *= float(you.mods.get("harm", 1.0)) * (float(you.mods.get("heavy_harm", 1.0)) if heavy else 1.0)
	speed *= (1.0 if heavy else float(you.mods.get("light_speed", 1.0))) * float((you.mods.get("swing", {}) as Dictionary).get(family, 1.0))
	return {"dmg": dmg, "speed": speed, "type": BlowRules.kind_of(weapon), "weapon": weapon, "arms": arms}


## What a blow of yours costs: the weapon's, a heavy more, less with the family's skill.
func breath_cost(heavy: bool) -> float:
	var family := str(Progress.FAMILY.get(you.weapon_id, ""))
	return BreathRules.swing_cost(_weapon_stam(), heavy) * float((you.mods.get("swing_breath", {}) as Dictionary).get(family, 1.0))


## What a swing of the weapon in hand costs, before light or heavy (ItemDb "stam").
func _weapon_stam() -> float:
	return float(you.weapon_item.def().get("stam", Player.UNARMED_STAM)) if you.weapon_item else Player.UNARMED_STAM * float(you.wdef.get("breath", 1.0))


## A blow costs its breath as it falls, by the weapon (BreathRules): a heavy more than twice a light,
## less with the weapon family's skill. Winding up, holding a heavy and feinting cost nothing. False
## if you were out of breath for it.
func pay_breath() -> bool:
	var cost := breath_cost(bool(you.swing.heavy))
	you.gain("vigor", VIGOR_PER_BLOW)
	var had := you.stamina >= cost
	if not had:
		you.say("Out of breath")
	you.spend(cost)
	return had


## What the weapon in hand makes of this swing's blow (Blow.of_weapon): a thrust is all point.
func _arm_blow(blow: Blow) -> void:
	blow.of_weapon(you.swing.get("weapon", {}), bool(you.swing.heavy))
	if bool(you.swing.get("thrust", false)):
		blow.as_thrust()


## Your blow, already into a man, goes on through another part of him: each part it crosses
## takes it, less by each part it has cut through (BlowRules.cleave_share). Not a man whose guard
## stopped it.
func _cut_on(h: Dictionary) -> void:
	var target: Fighter = h.fighter
	if not cut_into.has(target):
		return
	var cut: Dictionary = cut_into[target]
	var blow := Blow.new(you, float(cut.harm) * BlowRules.cleave_share(int(cut.parts)), h.zone)
	blow.part = str(h.get("part", ""))
	blow.heavy = you.swing.stagger >= STAGGERS_AT or you.swing.heavy
	_arm_blow(blow)
	blow.cleave = true
	cut.parts = int(cut.parts) + 1
	target.cleave_through(blow)
	Fx.blood(you.get_parent(), h.point, (h.point - target.global_position - Vector3.UP).normalized() + Vector3.UP * BLOOD_LIFT, BLOOD_CUT_ON)


## The blade meets a man: harm, and what the harm does to you, the blade and the moment.
func land(h: Dictionary) -> void:
	var target: Fighter = h.fighter
	if h.get("again", false):
		_cut_on(h)
		return
	if hits_this_swing >= you.swing.cleave:
		return
	var falloff: float = HIT_FALLOFF[mini(hits_this_swing, HIT_FALLOFF.size() - 1)]
	var staggers: bool = you.swing.stagger >= STAGGERS_AT
	# a man who never saw you coming (Backstab, and your fieldcraft grows by it)
	var unaware := target is Raider and not (target as Raider).engaged and (target as Raider).awareness < Senses.SUSPECT
	var harm: float = you.swing.dmg * falloff * ((1.0 + float(you.mods.get("backstab", 0.0))) if unaware else 1.0)
	var blow := Blow.new(you, harm, h.zone)
	blow.part = str(h.get("part", ""))
	blow.heavy = staggers or you.swing.heavy
	_arm_blow(blow)
	blow.stagger_power = you.swing.stagger
	var result := target.receive_blow(blow)
	var point: Vector3 = h.point
	match result:
		"hit", "guardbreak":
			hits_this_swing += 1
			cut_into[target] = {"harm": harm, "parts": 1, "zone": h.zone}
			var family := str(Progress.FAMILY.get(you.weapon_id, ""))
			if family != "":
				you.gain(family, FAMILY_GAIN_HEAD if h.zone == "head" else FAMILY_GAIN_BODY)
			you.gain("might", harm * MIGHT_PER_HARM)
			if unaware:
				you.gain("fieldcraft", AMBUSH_GAIN)
			if you.weapon_item and you.weapon_item.def().get("cond", false):
				you.weapon_item.condition = maxf(MIN_CONDITION, you.weapon_item.condition - WEAR_PER_HIT)
			you.hitstop = (HITSTOP_HEAVY if you.swing.heavy else HITSTOP_LIGHT) * (1.0 if hits_this_swing == 1 else HITSTOP_NEXT)
			you.drag = DRAG / hits_this_swing
			you.shake = SHAKE_HEAVY if you.swing.heavy else SHAKE_LIGHT
			you.kick_rot += Vector2(HIT_KICK.x, -signf(you.view.grip.position.x) * HIT_KICK.y)
			Fx.blood(you.get_parent(), point, (point - target.global_position - Vector3.UP).normalized() + Vector3.UP * BLOOD_LIFT, BLOOD_HEAVY if you.swing.heavy else BLOOD_LIGHT)
			Fx.sound(you, Fx.blow_on(target.armor), point, HIT_VOLUME_HEAVY if you.swing.heavy else 0.0)
			if target.has_method("hitstop"):
				target.hitstop(you.hitstop)
			# no other man is taken once it has cut through as many as it can (above), but it goes
			# on through every part of those it is in (_cut_on)
		"block", "parry", "glance", "guarddown":
			# steel on steel (or on plate): the blade bounces back
			you.sweep.end()
			you.hitstop = BLOCKED_HITSTOP
			var rings: bool = Contact.rings_on_harness(you.weapon_model()) if result == "glance" else target.guard_rings()
			Fx.stopped(you, point, (you.cam.global_position - point).normalized() + Vector3.UP * 0.5, rings, BLOCKED_SPARKS_HEAVY if you.swing.heavy else BLOCKED_SPARKS_LIGHT, 0.0, BLOCKED_SPARK_SCALE if result == "parry" else 1.0)
			you.pose_from = you.placed
			you.shake = BLOCKED_SHAKE
			you.kick_rot += BLOCKED_KICK
			if result == "block" or result == "glance":
				you.swings.enter(Player.Phase.RECOIL, BLOCKED_RECOIL)
