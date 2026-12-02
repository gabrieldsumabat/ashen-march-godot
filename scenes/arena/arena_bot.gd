class_name ArenaBot
extends RefCounted
## A crude fighter standing in for you, so fights can run and be logged unattended: it closes on
## the nearest foe, guards a wind-up, dodges a heavy and swings; or it stands, backs away, or
## drills the weapon's chain in place, as the flags say.

const CLOSE := 1.8
const TOO_CLOSE := 1.2
const STRIKE_REACH := 2.0
const BACK_STEP := 0.6
const DRIFT := 0.3
const WINDUP_SEEN := 0.2
const GUARD_HOLD := 0.5
const DODGE_SIDES := 0.5
const LIGHT_RELEASE := 0.05
const HEAVY_RELEASE := 0.6
const HEAVY_SHARE := 0.2
const SHORT_PAUSE_SHARE := 0.6
const SHORT_PAUSE := Vector2(0.25, 0.4)
const LONG_PAUSE := Vector2(0.8, 1.4)
const RETREAT_NEAR := 3.5
const CLEARING_RADIUS := 8.0
const EYE_HEIGHT := 1.3
const DRILL_EYE := Vector3(0, 1.6, -6.0)
const DRILL_HEAVY_HOLD := 0.75
const DRILL_BEAT := 0.35

var arena: Arena
var _next := 0.0
var _guard_until := 0.0
var _release := -1.0


func _init(owner_arena: Arena) -> void:
	arena = owner_arena


func tick() -> void:
	if arena.opts.drill != "":
		_drill()
		return
	var player := arena.player
	var foes := arena.enemies()
	if player.dead or foes.is_empty():
		player.bot_move = Vector2.ZERO
		return
	foes.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	var foe: Raider = foes[0]
	player.bot_look_at = foe.global_position + Vector3(0, EYE_HEIGHT, 0)
	player.bot_has_look = true
	var d := player.global_position.distance_to(foe.global_position)
	if arena.opts.retreat:
		_back_away(foe, d)
	elif arena.opts.passive:
		player.bot_move = Vector2.ZERO
		player.raise_guard(arena.opts.turtle and player.phase == Player.Phase.READY and player.stagger_t <= 0.0)
	else:
		_fight(foes, foe, d)


func _fight(foes: Array, foe: Raider, d: float) -> void:
	var player := arena.player
	player.bot_move = Vector2(0, -1) if d > CLOSE else (Vector2(0, BACK_STEP) if d < TOO_CLOSE else Vector2(randf_range(-DRIFT, DRIFT), 0))
	var t := Fighter.now()
	_guard_against(foes, t)
	player.raise_guard(t < _guard_until and player.phase == Player.Phase.READY)
	if _release > 0.0 and t > _release:
		_release = -1.0
		player.release_attack()
	if arena.opts.bot_style == "shove" and foe.guard_up and d < STRIKE_REACH and player.phase == Player.Phase.READY and player.stamina > Player.PUSH_BREATH:
		player.push()
		return
	if t > _next and t > _guard_until and d < STRIKE_REACH:
		_swing(t)


## Watch for any wind-up and guard (or dodge a glinting heavy).
func _guard_against(foes: Array, t: float) -> void:
	var player := arena.player
	for f in foes:
		var r := f as Raider
		if r.state == "attack" and r.ap.current_animation_position / maxf(r.ap.current_animation_length, 0.01) > WINDUP_SEEN and t > _guard_until:
			if r.blows.heavy:
				if not r.has_meta("bot_dodged"):
					r.set_meta("bot_dodged", true)
					player.dodge(player.transform.basis.x * (1.0 if randf() < DODGE_SIDES else -1.0))
			else:
				_guard_until = t + GUARD_HOLD
		elif r.state != "attack" and r.has_meta("bot_dodged"):
			r.remove_meta("bot_dodged")


func _swing(t: float) -> void:
	arena.player.press_attack()
	var style: String = arena.opts.bot_style
	var heavy := style == "heavy" or (style == "mixed" and randf() < HEAVY_SHARE)
	_release = t + (HEAVY_RELEASE if heavy else LIGHT_RELEASE)
	var pause := SHORT_PAUSE if randf() < SHORT_PAUSE_SHARE else LONG_PAUSE
	_next = t + randf_range(pause.x, pause.y)


## --retreat: facing the nearest man, the bot walks backward from him whenever he is near, keeping
## to the clearing (at its edge it goes round instead of out).
func _back_away(foe: Raider, d: float) -> void:
	var player := arena.player
	player.raise_guard(false)
	if d > RETREAT_NEAR:
		player.bot_move = Vector2.ZERO
		return
	var away := player.global_position - foe.global_position
	away.y = 0.0
	away = away.normalized()
	var out := player.global_position - arena.fight_at
	out.y = 0.0
	if out.length() > CLEARING_RADIUS and away.dot(out.normalized()) > 0.0:
		var round_it := Vector3.UP.cross(out.normalized())
		away = round_it * (1.0 if round_it.dot(away) >= 0.0 else -1.0)
	var local := player.transform.basis.inverse() * away
	player.bot_move = Vector2(local.x, local.z)


## Swing the weapon's chain in place on a steady beat, so each attack can be captured cleanly:
## lights chain one into the next; heavies are held to full charge.
func _drill() -> void:
	var player := arena.player
	player.bot_move = Vector2.ZERO
	player.bot_look_at = player.global_position + DRILL_EYE   # level and straight ahead, where a player sees the weapon
	player.bot_has_look = true
	var t := Fighter.now()
	if _release > 0.0 and t > _release:
		_release = -1.0
		player.release_attack()
	var ready := player.phase == Player.Phase.READY or player.phase == Player.Phase.RECOVER
	if ready and _release < 0.0 and t > _next:
		player.press_attack()
		_release = t + (DRILL_HEAVY_HOLD if arena.opts.drill == "heavy" else LIGHT_RELEASE)
		_next = t + DRILL_BEAT
