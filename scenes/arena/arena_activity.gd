class_name ArenaActivity
extends RefCounted
## How busy each kind of man is in the versus rounds (ArenaVersus): of his time standing, the share
## spent swinging, open after a swing, behind his guard, staggered or down, and free (walking,
## circling, waiting his turn); how often he is winded and how much breath he has on average; and a
## minute's worth of his swings, blocks, dodges, parries and guards beaten down. Printed as VERSUS
## ACTIVITY lines with the summary.

const STATES: Array[String] = [RaiderState.ATTACK, RaiderState.RECOVER, RaiderState.GUARD, RaiderState.HURT, RaiderState.DOWN, RaiderState.IDLE]
const SAID := {"Dodged": "dodges", "Parry!": "parries", "Guard beaten down": "beaten", "Guard broken!": "smashed", "Crushed through the guard": "smashed"}

var _by_kind := {}   # kind -> {"t", "states": {state: t}, "winded", "breath", "swings", "blocks", "dodges", "parries", "beaten", "smashed"}
var _was := {}       # man -> his state last frame


## A man of the round: what he says is counted.
func watch(r: Raider) -> void:
	r.event.connect(func(text: String) -> void: _heard(r.kind, text))


func tick(men: Array, dt: float) -> void:
	for m: Variant in men:
		if not is_instance_valid(m):
			continue
		var r := m as Raider
		if r.dead or r.state == RaiderState.FLEE:
			continue
		var k := _kind(r.kind)
		k.t += dt
		var s := r.state if STATES.has(r.state) else RaiderState.IDLE
		k.states[s] = float(k.states.get(s, 0.0)) + dt
		if r.winded():
			k.winded += dt
		k.breath += r.stamina / maxf(r.max_stamina, 1.0) * dt
		if s == RaiderState.ATTACK and _was.get(r, "") != RaiderState.ATTACK:
			k.swings += 1
		_was[r] = s


func _heard(kind: String, text: String) -> void:
	var k := _kind(kind)
	if Fighter.BLOCKED.values().has(text):
		k.blocks += 1
	elif SAID.has(text):
		k[SAID[text]] += 1


func _kind(kind: String) -> Dictionary:
	if not _by_kind.has(kind):
		_by_kind[kind] = {"t": 0.0, "states": {}, "winded": 0.0, "breath": 0.0, "swings": 0, "blocks": 0, "dodges": 0, "parries": 0, "beaten": 0, "smashed": 0}
	return _by_kind[kind]


func report() -> void:
	for kind: String in _by_kind:
		var k: Dictionary = _by_kind[kind]
		var t := maxf(float(k.t), 0.001)
		var per_min := 60.0 / t
		var shares := []
		for s in STATES:
			shares.append("%s %.0f%%" % [s, 100.0 * float(k.states.get(s, 0.0)) / t])
		print("VERSUS ACTIVITY %s: %.0f s standing | %s | winded %.0f%%, breath %.0f%% | a minute: %.1f swings, %.1f blocks, %.1f dodges, %.1f parries, %.1f beaten down, %.1f smashed" % [
			kind, t, ", ".join(shares), 100.0 * float(k.winded) / t, 100.0 * float(k.breath) / t,
			float(k.swings) * per_min, float(k.blocks) * per_min, float(k.dodges) * per_min, float(k.parries) * per_min, float(k.beaten) * per_min, float(k.smashed) * per_min])
