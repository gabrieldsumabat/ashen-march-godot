class_name BridgeChatter
extends RefCounted
## The small sounds men make when nobody is listening: talk (and an answer, if a fellow stands
## near), a tune through the teeth, a cough. They tell you where a man is before you see him.

const CHATTER_EVERY := Vector2(6.0, 18.0)
const HEARD_WITHIN := 45.0     # metres from a player at which it is worth making the sound
const MATE_NEAR := 5.0
const TALK_CHANCE := 0.5
const HABIT_CHANCE := 0.6
const ANSWER_AFTER := Vector2(0.9, 1.6)
## Each man's habit when he thinks nobody is listening, by his voice.
const HABITS := ["whistle", "mutter", "cough", "mutter", "sniff", "mutter", "cough", "whistle"]
const ANSWERS := ["mutter", "mutter", "laugh", "hmph"]
const IDLE_SOUNDS := ["cough", "sniff", "yawn", "sigh", "huh"]

var bridge: WarbandBridge
var _chatter_t := {}          # Raider -> seconds to his next small sound


func _init(owner_bridge: WarbandBridge) -> void:
	bridge = owner_bridge


func step(dt: float) -> void:
	var dice := bridge.dice
	for b: Warband in bridge.director.bands:
		if b.engaged:
			continue
		var list: Array = bridge.bodies.get(b.id, [])
		for r in list:
			if r == null or not is_instance_valid(r) or r.dead or r.engaged:
				continue
			var left: float = _chatter_t.get(r, dice.range_f(CHATTER_EVERY.x, CHATTER_EVERY.y)) - dt
			if left > 0.0:
				_chatter_t[r] = left
				continue
			_chatter_t[r] = dice.range_f(CHATTER_EVERY.x, CHATTER_EVERY.y)
			if not bridge.near_a_player(r.global_position, HEARD_WITHIN):
				continue
			var mate := _nearest_mate(r, list)
			if mate and dice.chance(TALK_CHANCE):
				r.voice("mutter")
				bridge.get_tree().create_timer(dice.range_f(ANSWER_AFTER.x, ANSWER_AFTER.y)).timeout.connect(func() -> void:
					if is_instance_valid(mate) and not mate.dead:
						mate.voice(str(dice.pick(ANSWERS))))
			else:
				var habit: String = HABITS[posmod(r.speaker, HABITS.size())]
				r.voice(habit if dice.chance(HABIT_CHANCE) else str(dice.pick(IDLE_SOUNDS)))


func _nearest_mate(r: Raider, list: Array) -> Raider:
	for other in list:
		if other != r and other != null and is_instance_valid(other) and not other.dead and other.global_position.distance_to(r.global_position) < MATE_NEAR:
			return other
	return null
