class_name RaiderDefence
extends RaiderPart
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
const THREAT_WITHIN := 4.5     # metres within which another man winding up at him is minded
const AIMED_COS := 0.7         # a man facing him this squarely means the blow for him
const FORGET_AFTER := 3.0      # seconds he remembers which swings he has answered
const STEP_BACK_GIVES := 0.5   # seconds he gives ground after
const DODGE_EARLY := 0.15     # seconds before a blow lands that his dodge starts (within your dodge's clear moment)
const DODGE_BACKS := 0.4      # how much of his sidestep also takes him back from the blow
const DODGE_LATE := 0.25      # seconds past its moment a dodge he was too busy for is let go

var no_block_until := 0.0     # after being baited by a feint
var dodge_at := -1.0           # when the dodge he means comes, else -1
var dodge_ready_at := 0.0      # and when he may dodge again
var dodge_way := Vector3.ZERO  # which way it takes him
var _answered := {}            # swing id -> when he answered it: each blow coming at him is answered once
var _shoved_guard := false     # he has shoved the guard you hold now


## His guard is up: a feint that drew it drops it for a moment (baited); another blow coming keeps
## it up if he has the breath to hold it (else he steps back from it), and so does being winded with
## his man near, while it can still hold a light blow; otherwise it comes down when its time is out.
func hold_guard(fwd: Vector3, dt: float) -> void:
	var target := man.target
	if target.is_player_side() and target.feint_at > man.guard_since:
		man.say("Baited")
		man.raise_guard(false)
		no_block_until = Fighter.now() + BAITED_FOR
		man.set_state(RaiderState.IDLE)
		man.play(man.idle_anim, Blend.SETTLE)
		return
	for o in threats():
		var coming := o.swing_seen()
		if coming.has("held"):
			man.block_until = maxf(man.block_until, Fighter.now() + HELD_KEEPS)
			continue
		if not coming.is_empty() and _first_sight(coming):
			if not _affords(o, coming):
				man.raise_guard(false)
				man.set_state(RaiderState.IDLE)
				_spring_away(fwd, STEP_BACK)
				return
			if man.dice.chance(DefenceOdds.block_chance(man.skill, man.hurt(), man.shield_model != null)):
				man.block_until = maxf(man.block_until, Fighter.now() + float(coming.left) + BLOCK_PAST)
	if Fighter.now() >= man.block_until:
		man.raise_guard(false)
		man.set_state(RaiderState.IDLE)
		man.play(man.idle_anim, Blend.EASE)
	man.walk(-fwd * 0.3, dt)


## Every blow coming at him that he still has time to answer: his foe's, and any other man's beside him
## who could strike him (the user, 2026-12-02: his guard minds all of them, not only the man he is on).
## His foe's long-held guard he may shove. True if the shove took his turn.
func read_blows_coming(target: Fighter, dist: float, fwd: Vector3) -> bool:
	for o in threats():
		var to := o.global_position - man.global_position
		to.y = 0.0
		_read_swing_of(o, to.length(), to.normalized() if to.length() > 0.01 else fwd)
	return _shove_a_held_guard(target, dist, fwd)


## Every man near enough to strike him who means to: his foe, any man whose foe he is, and any man
## facing him within THREAT_WITHIN (a sweep finds whoever is in its way).
func threats() -> Array[Fighter]:
	var out: Array[Fighter] = []
	for f in man.get_tree().get_nodes_in_group("fighters"):
		var o := f as Fighter
		if o == null or o == man or o.dead or o.invincible or man.spares(o):
			continue
		if o == man.target:
			out.append(o)
			continue
		var to_me := man.global_position - o.global_position
		to_me.y = 0.0
		if to_me.length() > THREAT_WITHIN:
			continue
		if o.get("target") == man or (to_me.length() > 0.01 and o.facing().dot(to_me.normalized()) > AIMED_COS):
			out.append(o)
	return out


## Whether this is the first he has seen of a swing (each is answered once).
func _first_sight(coming: Dictionary) -> bool:
	var id := float(coming.id)
	if _answered.has(id):
		return false
	for k in _answered.keys():
		if Fighter.now() - float(_answered[k]) > FORGET_AFTER:
			_answered.erase(k)
	_answered[id] = Fighter.now()
	return true


## A wind-up he still has time to answer, from as far as its weapon reaches (a spear's thrust is quick
## and comes in chains: it often starts while he is still busy with his own swing).
func _read_swing_of(p: Fighter, dist: float, fwd: Vector3) -> void:
	var coming := p.swing_seen()
	var react := float(man.rank_n.react) + (man.body.guard_delay() if man.body else 0.0)
	if coming.has("held"):
		# a heavy you hold back: he raises his guard once it has been held long enough for his rank
		if CombatRank.reads_charge(man.combat_rank, float(coming.held)) and dist < float(coming.reach) + READS_WITHIN and Fighter.now() >= no_block_until and man.block_at < 0.0:
			if _affords(p, coming) and not man.never_blocks:
				man.block_at = Fighter.now() + react
			elif man.backoff_t <= 0.0:
				_spring_away(fwd, STEP_BACK)
		coming = {}
	if not coming.is_empty() and float(coming.left) > react and dist < float(coming.reach) + READS_WITHIN and _first_sight(coming):
		_answer(float(coming.left), react, fwd, _affords(p, coming))


## His guard up in time, timed for a parry if he is cunning (or his kind parries: FactionDb "parry"),
## or a step back out of reach. A man who springs back rather than block (a halqa) parries or springs;
## so does any man without the breath to hold the blow (affords: _affords), rather than be beaten down.
## A man whose rank dodges (rank 5) sidesteps, timed to the blow, for some of the blows he would guard
## and in place of every spring or step back, while he has the breath and is ready (_dodge_if_he_can).
func _answer(lead: float, react: float, fwd: Vector3, affords: bool) -> void:
	if man.never_blocks:   # a leader who never blocks (the knifemen's): he dodges, or springs back out of reach
		if not _dodge_if_he_can(lead, react, fwd):
			_spring_away(fwd, DODGE_BACK)
		return
	if Fighter.now() >= no_block_until and man.dice.chance(DefenceOdds.block_chance(man.skill, man.hurt(), man.shield_model != null)):
		var parries := (man.is_cunning() or man.parry_odds_bonus > 0.0) and man.dice.chance(ShieldRules.parry_odds(man.parry_skill, man.shield_def()))
		if not parries and man.dice.chance(man.dodge_odds()) and _dodge_if_he_can(lead, react, fwd):
			return
		if (man.dodges or not affords) and not parries:
			if not _dodge_if_he_can(lead, react, fwd):
				_spring_away(fwd, DODGE_BACK)
			return
		man.block_at = Fighter.now() + (maxf(react, lead - man.dice.range_f(PARRY_EARLY.x, PARRY_EARLY.y)) if parries else react)
	elif man.dice.chance(DefenceOdds.step_back_chance(man.skill, man.hurt())) and not _dodge_if_he_can(lead, react, fwd):
		_spring_away(fwd, STEP_BACK)


## Whether he has the breath to hold that blow on his guard (Fighter.guard_cost): a heavy held back
## is a heavy.
func _affords(from: Fighter, coming: Dictionary) -> bool:
	return man.stamina >= man.guard_cost(from, coming.has("held") or bool(coming.get("heavy", false)))


## A sidestep across the blow coming from fwd (the way to the man swinging), timed to be under way as
## it lands (dodge_at; dodge_due takes it): false if his rank does not dodge or he has
## not the breath or is not ready (DefenceOdds.can_dodge).
func _dodge_if_he_can(lead: float, react: float, fwd: Vector3) -> bool:
	if dodge_at > 0.0 or not DefenceOdds.can_dodge(man.dodge_odds(), man.stamina, Fighter.now(), dodge_ready_at):
		return false
	var side := Vector3.UP.cross(fwd) * (1.0 if man.dice.chance(0.5) else -1.0)
	dodge_way = (side - fwd * DODGE_BACKS).normalized()
	dodge_at = Fighter.now() + maxf(react, lead - DODGE_EARLY)
	return true


## The dodge he meant, once its moment has come: taken now (true), or let go if he was busy when it
## was due and the blow has come and gone.
func dodge_due() -> bool:
	if dodge_at <= 0.0 or Fighter.now() < dodge_at:
		return false
	if Fighter.now() - dodge_at < DODGE_LATE:
		dodge()
		return true
	dodge_at = -1.0
	return false


## The dodge he meant comes now, by your dodge's rules (PlayerMovement): its breath, its sidestep, the
## moment no blow touches him, and the wait before the next.
func dodge() -> void:
	dodge_at = -1.0
	man.raise_guard(false)
	man.spend(PlayerMovement.DODGE_BREATH)
	man.velocity += dodge_way * (PlayerMovement.DODGE_DIST / PlayerMovement.DODGE_TIME)
	man.iframes = PlayerMovement.DODGE_IFRAMES
	dodge_ready_at = Fighter.now() + PlayerMovement.DODGE_COOLDOWN
	man.backoff_t = maxf(man.backoff_t, PlayerMovement.DODGE_TIME)
	man.say("Dodged")
	Fx.sound(man, "swoosh", man.global_position + Vector3.UP, PlayerMovement.DODGE_SWOOSH_VOLUME, PlayerMovement.DODGE_SWOOSH_PITCH)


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
	if man.never_blocks:
		man.block_at = -1.0
		return
	man.block_at = -1.0
	man.raise_guard(true)
	man.block_until = Fighter.now() + man.dice.range_f(BLOCK_FOR.x, BLOCK_FOR.y)
	man.set_state(RaiderState.GUARD)
	man.play(man.guard_anim(), Blend.GUARD, 1.0)
