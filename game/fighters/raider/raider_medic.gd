class_name RaiderMedic
extends RefCounted
## A man seeing to himself out of a fight (FieldKit): he stands, binds a bleed or salves a hurt for
## as long as it takes (ItemUse.seconds), watching all the while. Set on again, or struck, he
## leaves it half done.

var man: Raider
var _treating := {}            # {"item", "left"}: a wound he is dressing


func _init(raider: Raider) -> void:
	man = raider


## He leaves what he was dressing.
func stop() -> void:
	_treating = {}


## True while he is at it.
func dress_wounds(dt: float) -> bool:
	if man.body == null:
		return false
	if _treating.is_empty():
		var it := FieldKit.pick(man.meds, man.body)
		if it == null:
			return false
		_treating = {"item": it, "left": ItemUse.seconds(it)}
		man.raise_guard(false)
		man.set_state(RaiderState.TREAT)
		man.play(man.idle_anim, Blend.SLOW)
		man.loco_anim = man.idle_anim
		Fx.sound(man, "cloth", man.global_position + Vector3.UP, -4.0)
		man.say("Binds his wounds")
	if Raider.layout:
		man.senses.sense(dt)
		if man.engaged:
			return false
	man.walk(Vector3.ZERO, dt)
	_treating.left = float(_treating.left) - dt
	if float(_treating.left) <= 0.0:
		var it: Item = _treating.item
		if ItemUse.use(it, null, man.body).used_up:
			man.meds.erase(it)
		man.sync_health()
		_treating = {}
		man.set_state(RaiderState.IDLE)
	return true
