class_name RaiderDefence
extends RefCounted
## How a man meets your blows: he reads your wind-up and gets his guard up by his skill, harder the
## more he is hurt (he is fighting for his life), or steps back out of reach (DefenceOdds); a
## cunning man times a parry, and shoves a guard you hold too long.

const BLOCK_FOR := Vector2(0.6, 1.0)   # seconds his guard stays up once raised
const BLOCK_PAST := 0.35       # and past the moment your blow lands
const HELD_KEEPS := 0.4        # seconds a heavy you are still holding keeps his guard up
const BAITED_FOR := 1.0        # seconds a feint that drew his guard keeps it down
const PARRY_EARLY := Vector2(0.03, 0.15)   # how far ahead of your blow a parry is timed
const READS_WITHIN := 1.0      # metres beyond your reach he still answers your wind-up
const SHOVES_AFTER := 0.9      # seconds of your guard held before a cunning man shoves it
const SHOVE_WITHIN := 1.8
const SHOVES := 0.6            # the chance he does
const SHOVE_STEP := 1.5        # m/s he steps into it
const STEP_BACK := 4.0         # m/s of his hop back out of reach
const DODGE_BACK := 5.5        # m/s of a halqa's spring back from a blow he does not parry
const STEP_BACK_GIVES := 0.5   # seconds he gives ground after

var man: Raider
var no_block_until := 0.0     # after being baited by a feint
var _read_swing := -1.0        # the last of your swings he has answered
var _shoved_guard := false     # he has shoved the guard you hold now


func _init(raider: Raider) -> void:
	man = raider


## His guard is up: a feint that drew it drops it for a moment (baited); another blow coming keeps
## it up if he can; otherwise it comes down when its time is out.
func hold_guard(fwd: Vector3, dt: float) -> void:
	var target := man.target
	if target.is_player_side() and target.feint_at > man.guard_since:
		man.say("Baited")
		man.raise_guard(false)
		no_block_until = Fighter.now() + BAITED_FOR
		man.set_state(RaiderState.IDLE)
		man.play(man.idle_anim, Blend.SETTLE)
		return
	var coming := target.swing_seen()
	if coming.has("held"):
		man.block_until = maxf(man.block_until, Fighter.now() + HELD_KEEPS)
		coming = {}
	if not coming.is_empty() and _read_swing != float(coming.id):
		_read_swing = float(coming.id)
		if man.dice.chance(DefenceOdds.block_chance(man.skill, man.hurt(), man.shield_model != null)):
			man.block_until = maxf(man.block_until, Fighter.now() + float(coming.left) + BLOCK_PAST)
	if Fighter.now() >= man.block_until:
		man.raise_guard(false)
		man.set_state(RaiderState.IDLE)
		man.play(man.idle_anim, Blend.EASE)
	man.walk(-fwd * 0.3, dt)


## Any wind-up of yours he still has time to answer, from as far as your weapon reaches (a spear's
## thrust is quick and comes in chains: it often starts while he is still busy with his own swing).
## A long-held guard he may shove. True if the shove took his turn.
func read_your_swing(p: Fighter, dist: float, fwd: Vector3) -> bool:
	var coming := p.swing_seen()
	var react := float(man.rank_n.react) + (man.body.guard_delay() if man.body else 0.0)
	if coming.has("held"):
		# a heavy you hold back: he raises his guard once it has been held long enough for his rank
		if CombatRank.reads_charge(man.combat_rank, float(coming.held)) and dist < float(coming.reach) + READS_WITHIN and Fighter.now() >= no_block_until and man.block_at < 0.0:
			man.block_at = Fighter.now() + react
		coming = {}
	if not coming.is_empty() and float(coming.left) > react and dist < float(coming.reach) + READS_WITHIN and _read_swing != float(coming.id):
		_read_swing = float(coming.id)
		_answer(float(coming.left), react, fwd)
	return _shove_a_held_guard(p, dist, fwd)


## His guard up in time, timed for a parry if he is cunning (or his kind parries: FactionDb "parry"),
## or a step back out of reach. A man who springs back rather than block (a halqa) parries or springs.
func _answer(lead: float, react: float, fwd: Vector3) -> void:
	if Fighter.now() >= no_block_until and man.dice.chance(DefenceOdds.block_chance(man.skill, man.hurt(), man.shield_model != null)):
		var parries := (man.is_cunning() or man.parry_odds_bonus > 0.0) and man.dice.chance(ShieldRules.parry_odds(man.parry_skill, man.shield_def()))
		if man.dodges and not parries:
			_spring_away(fwd, DODGE_BACK)
			return
		man.block_at = Fighter.now() + (maxf(react, lead - man.dice.range_f(PARRY_EARLY.x, PARRY_EARLY.y)) if parries else react)
	elif man.dice.chance(DefenceOdds.step_back_chance(man.skill, man.hurt())):
		_spring_away(fwd, STEP_BACK)


func _spring_away(fwd: Vector3, speed: float) -> void:
	man.velocity += -fwd * speed
	man.backoff_t = maxf(man.backoff_t, STEP_BACK_GIVES)


func _shove_a_held_guard(p: Fighter, dist: float, fwd: Vector3) -> bool:
	if man.is_cunning() and p.guard_up and Fighter.now() - p.guard_since > SHOVES_AFTER and dist < SHOVE_WITHIN and not _shoved_guard:
		_shoved_guard = true
		if man.dice.chance(SHOVES):
			man.say("Shove")
			man.velocity += fwd * SHOVE_STEP
			Fx.sound(man, "thud", man.global_position + fwd + Vector3.UP, -2.0)
			p.take_shove(man, fwd)
			return true
	if not p.guard_up:
		_shoved_guard = false
	return false


## The guard he meant to raise comes up now.
func raise_his_guard() -> void:
	man.block_at = -1.0
	man.raise_guard(true)
	man.block_until = Fighter.now() + man.dice.range_f(BLOCK_FOR.x, BLOCK_FOR.y)
	man.set_state(RaiderState.GUARD)
	man.play(man.guard_anim(), Blend.GUARD, 1.0)
