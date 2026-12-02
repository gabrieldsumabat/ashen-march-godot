class_name PlayerSwing
extends RefCounted
## The player's melee flow: a tap begins a light blow that chains into the next; a held button turns
## the wind-up into a charged heavy; a guard raised in a wind-up is a feint; a shove with the guard
## becomes a push-stab. Each phase (ready, wind-up, charge, strike, follow-through, recover, recoil,
## push) says which move the weapon is on and when the next phase begins. What a blow is made of and
## what it does where it lands is PlayerBlow; where the weapon is drawn is PlayerPose.

const CHAIN_SPEED := 0.85      # follow-ups flow faster
const BUFFER_TIME := 0.3       # a blow asked for too soon waits this long to be begun
const CHAIN_WINDOW := 0.5      # after a blow is spent, the chain goes on for this long
const CHARGE_LET_GO := 0.2     # a charged heavy cannot be let go before this
const CHARGE_DRAW_TIME := 0.25   # drawn back a little further, and held, over this long
const CHARGE_TREMBLE := 0.002  # metres the weapon trembles with the strain, at most after a second
const SETTLE_TIME := 0.12      # easing out of a cancelled swing into the guard
const CANCEL_GUARD_BLEND := 0.3   # how far up the guard is when a swing is cancelled into it
const GUARD_RAISE_RATE := 7.0  # about 0.14 s to raise
const ANTICIPATION := 0.5      # the wind-up goes a touch past where the blow is drawn and settles (ease-out-back strength)
const RECOIL_TIME := 0.4
const RECOIL_END := 0.15       # a recoil recovers for this long
const PUSH_TIME := 0.32
const PUSH_HIT_AT := 0.08      # seconds into a push that it lands
const PUSH_STRETCH := 1.4      # how much faster the shove goes out than the push lasts
const PUSH_REACH := 2.2
const PUSH_FACING_COS := 0.35
const PUSH_SHOULDER := 0.5     # Shoulder: a push costs this share
const PUSH_STAB_SPEED := 0.8
const PUSH_SHAKE := 0.12
const PUSH_VOLUME := -2.0
const OUT_OF_BREATH := "Out of breath"
const HEAVY_SWOOSH_VOLUME := 2.0
const HEAVY_SWOOSH_PITCH := 0.8
const STRIKE_SWOOSH_VOLUME := -4.0
const STRIKE_SWOOSH_LIGHT := 1.25
const STRIKE_SWOOSH_HEAVY := 0.9

var you: Player
var chain_i := -1                 # where he is in his chain of light blows, and of heavy ones
var heavy_i := -1
var chain_reset := 0.0            # seconds the chain goes on for, after a blow is spent
var attack_held := false
var released_early := false
var wind_from := 0.0              # how far through the wind-up it was last set on a new course
var buffer_t := 0.0
var settle_t := 0.0               # easing out of a cancelled swing into the guard


func _init(player: Player) -> void:
	you = player


## A new weapon in hand begins its chains again.
func reset_chain() -> void:
	chain_i = -1
	heavy_i = -1


func tick(dt: float) -> void:
	buffer_t = max(0.0, buffer_t - dt)
	chain_reset = max(0.0, chain_reset - dt)


func press_attack() -> void:
	attack_held = true
	if you.dead or you.busy or you.stagger_t > 0.0 or you.stumble_t > 0.0:
		return
	if you.guard_up:
		push()
		return
	if not start_light():
		buffer_t = BUFFER_TIME


func release_attack() -> void:
	attack_held = false
	if you.phase == Player.Phase.WINDUP:
		if not released_early:
			var course := WindUp.let_go(you.phase_t, you.phase_len)
			you.pose_from = you.placed
			you.phase_len = float(course.length)
			wind_from = float(course.from)
		released_early = true
	elif you.phase == Player.Phase.CHARGE:
		if you.phase_t >= CHARGE_LET_GO:
			_release_heavy()


func cancel_into_guard() -> void:
	# recovery and follow-through can be cut short by raising the guard; doing it during a
	# wind-up or a charge is a feint, and an enemy who raised his guard to meet it is baited
	if you.phase in [Player.Phase.WINDUP, Player.Phase.CHARGE]:
		you.feint_at = Fighter.now()
	if you.phase in [Player.Phase.FOLLOW, Player.Phase.RECOVER, Player.Phase.WINDUP, Player.Phase.CHARGE]:
		you.sweep.end()
		you.pose_from = you.placed
		you.phase = Player.Phase.READY
		you.guard_blend = CANCEL_GUARD_BLEND
		settle_t = SETTLE_TIME   # ease from the swing into the guard


## Whether the next blow may be begun straight out of this one: once its follow-through is over
## and the wrist has turned over, never from the middle of that, where the arm would be seen to
## flip round the weapon on its way to the next draw. One asked for sooner waits (buffer_t).
func can_chain() -> bool:
	return you.phase == Player.Phase.RECOVER


func start_light() -> bool:
	if not (you.phase == Player.Phase.READY or can_chain()):
		return false
	if not BreathRules.can_swing(you.stamina, you.blows.breath_cost(false)):
		you.say(OUT_OF_BREATH)   # no blow is begun that cannot be paid for whole
		return false
	if you.phase == Player.Phase.READY and chain_reset <= 0.0:
		chain_i = -1
		heavy_i = -1
	var chain: Array = you.wdef.light
	chain_i = (chain_i + 1) % chain.size()
	var speed := CHAIN_SPEED if can_chain() else 1.0  # follow-ups flow faster
	you.blows.begin(chain[chain_i], false, speed)
	released_early = not attack_held
	wind_from = 0.0
	enter(Player.Phase.WINDUP, you.swing.windup)
	return true


func _release_heavy() -> void:
	Fx.sound(you, "swoosh", you.sword.tip_point(), HEAVY_SWOOSH_VOLUME, HEAVY_SWOOSH_PITCH)
	enter(Player.Phase.STRIKE, you.swing.strike)


func push() -> void:
	var cost := Player.PUSH_BREATH * (PUSH_SHOULDER if you.mods.get("shoulder", false) else 1.0)
	if you.phase != Player.Phase.READY or not BreathRules.can_swing(you.stamina, cost):
		return
	you.spend(cost)
	you.pose_from = you.placed
	you.guard_up = false
	enter(Player.Phase.PUSH, PUSH_TIME)


func _do_push_hit() -> void:
	Fx.sound(you, "thud", you.global_position + you.facing() + Vector3.UP, PUSH_VOLUME)
	you.shake = PUSH_SHAKE
	for f in you.get_tree().get_nodes_in_group("fighters"):
		var fi := f as Fighter
		if you.spares(fi) or fi.dead:
			continue
		var to := fi.global_position - you.global_position
		to.y = 0.0
		if to.length() < PUSH_REACH and you.facing().dot(to.normalized()) > PUSH_FACING_COS:
			# weight against weight (ShoveRules.shove): a lighter man goes down or is knocked back, a
			# heavier one gives a step or nothing; on a raised guard it costs him breath
			fi.take_shove(you, to.normalized())


## T or the middle button: a thrust, for a weapon that has one among its blows. It finds the
## gaps in mail and plate.
func thrust() -> void:
	if you.dead or you.busy or you.frozen or you.stagger_t > 0.0 or you.stumble_t > 0.0 or not (you.phase == Player.Phase.READY or can_chain()):
		return
	for entry in you.wdef.light:
		if str(entry.get("cut", "")) == "thrust":
			you.blows.begin(entry, false, 1.0)
			released_early = true
			wind_from = 0.0
			enter(Player.Phase.WINDUP, you.swing.windup)
			return


func enter(p: Player.Phase, length: float) -> void:
	if p == Player.Phase.STRIKE:
		if not you.blows.pay_breath():
			# out of breath: the blow and what follows it come slow, and leave you open
			length *= PlayerBlow.WINDED_SWING
			you.swing.follow = float(you.swing.follow) * PlayerBlow.WINDED_SWING
			you.swing.recover = float(you.swing.recover) * PlayerBlow.WINDED_SWING
		you.sweep.begin()
		if you.swing.get("lunge", 0.0) > 0.0:
			you.legs.dodge_vel = you.facing() * float(you.swing.lunge)
		Fx.sound(you, "swoosh", you.sword.tip_point(), STRIKE_SWOOSH_VOLUME, STRIKE_SWOOSH_LIGHT if not you.swing.heavy else STRIKE_SWOOSH_HEAVY)
	elif you.phase == Player.Phase.STRIKE:
		you.sweep.end()
	you.phase = p
	you.phase_t = 0.0
	you.phase_len = max(length, 0.01)


## Struck off your blow: the weapon recoils, and recovers once you are on your feet.
func staggered() -> void:
	you.sweep.end()
	you.pose_from = you.placed
	you.phase = Player.Phase.RECOIL
	you.phase_t = 0.0
	you.phase_len = RECOIL_TIME


## One frame of the swing: the hitstop holds it, else the phase in hand moves the weapon on.
func step(dt: float) -> void:
	if you.hitstop > 0.0:
		you.hitstop -= dt   # the blade bites and holds for a moment
		return
	you.phase_t += dt * (you.drag if you.phase == Player.Phase.STRIKE else 1.0)
	you.posing.ease_shield(dt)
	var u := clampf(you.phase_t / you.phase_len, 0.0, 1.0)
	you.posing.carry_torch(dt)
	if you.phase != Player.Phase.READY:
		you.guard_blend = 0.0   # the guard eases up again from wherever the hands are, never snaps
	match you.phase:
		Player.Phase.READY:
			_at_the_ready(dt)
		Player.Phase.WINDUP:
			_winding_up(u)
		Player.Phase.CHARGE:
			_charging()
		Player.Phase.STRIKE:
			_striking(u)
		Player.Phase.FOLLOW:
			_following_through(u)
		Player.Phase.RECOVER:
			_recovering(u)
		Player.Phase.RECOIL:
			var back := you.posing.recoil_stance(u)
			you.posing.apply(ViewMoves.between(you.pose_from, back, PlayerPose.ease_out(u)))
			if u >= 1.0 and you.stagger_t <= 0.0:
				you.pose_from = you.placed
				enter(Player.Phase.RECOVER, RECOIL_END)
		Player.Phase.PUSH:
			_pushing(u, dt)


## At the ready, the guard coming up or down (about 0.14 s to raise), easing out of a cancelled swing;
## a blow asked for while busy comes now.
func _at_the_ready(dt: float) -> void:
	you.guard_blend = move_toward(you.guard_blend, 1.0 if you.guard_up else 0.0, dt * GUARD_RAISE_RATE)
	var idle := you.posing.idle_stance()
	var stand := ViewMoves.between(idle, you.posing.guard_stance(), PlayerPose.ease_in_out(you.guard_blend))
	if settle_t > 0.0:
		settle_t -= dt
		stand = ViewMoves.between(you.pose_from, stand, PlayerPose.ease_in_out(1.0 - maxf(settle_t, 0.0) / SETTLE_TIME))
	you.posing.apply(stand)
	if buffer_t > 0.0 and you.stagger_t <= 0.0 and you.stumble_t <= 0.0 and not you.guard_up:
		buffer_t = 0.0
		start_light()


## The wind-up. A blow already let go is drawn at once, rising a touch past the top before settling
## into it (anticipation). One still held may yet become a heavy blow: it gathers toward where that
## heavy is drawn, and let go on the way is drawn for the light blow from wherever it has got to
## (WindUp). Still held at the top, it becomes a charged heavy.
func _winding_up(u: float) -> void:
	var to: Dictionary = drawn_toward()[0]
	if _may_grow_heavy():
		var risen := ViewMoves.between(you.pose_from, you.posing.stance("ready"), WindUp.risen(you.phase_t))
		you.posing.apply(ViewMoves.between(risen, to, WindUp.gathered(you.phase_t, you.phase_len)))
	else:
		# the weapon turns as fast as the hand goes: a hand that got there first would have its arm still set for where it came from
		you.posing.apply(ViewMoves.between(you.pose_from, to, PlayerPose.ease_back(WindUp.through(u, wind_from), ANTICIPATION * you.weapon_weight())))
	if u < 1.0:
		return
	if _may_grow_heavy():
		var hchain: Array = you.wdef.heavy
		heavy_i = (heavy_i + 1) % hchain.size()
		you.blows.begin(hchain[heavy_i], true, 1.0)
		enter(Player.Phase.CHARGE, CHARGE_DRAW_TIME)
	else:
		enter(Player.Phase.STRIKE, you.swing.strike)


## Whether the blow being wound up is still held, and so will be a heavy one if it is held to the
## top: only with the breath for a heavy; without it, it falls as the light it began as.
func _may_grow_heavy() -> bool:
	return you.phase == Player.Phase.WINDUP and attack_held and not released_early and BreathRules.can_swing(you.stamina, you.blows.breath_cost(true))


## The keys of the blow the weapon is being drawn for: the next heavy blow's while a wind-up is
## still held, otherwise those of the blow in hand (WindUp).
func drawn_toward() -> Array:
	var heavies: Array = you.wdef.heavy
	var next := str(heavies[(heavy_i + 1) % heavies.size()].cut)
	return ViewMoves.cut(you.hold, WindUp.drawn_for(str(you.swing.kind), next, _may_grow_heavy()))


## A heavy held back: drawn a little further, trembling with the strain. Let go, it falls.
func _charging() -> void:
	var tremble := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * CHARGE_TREMBLE * minf(you.phase_t, 1.0)
	var drawn := you.posing.shifted(you.swing.keys[0], WindUp.HELD_BACK + tremble)
	you.posing.apply(ViewMoves.between(you.pose_from, drawn, PlayerPose.ease_out(minf(you.phase_t / CHARGE_DRAW_TIME, 1.0))))
	if not attack_held and you.phase_t >= CHARGE_LET_GO:
		_release_heavy()


## The blow: one continuous arc, swung like a person swings: speed builds into the blow, peaks as it
## meets the target (the middle of the arc), and bleeds away through the follow-through. The blade
## lags the hand early on and whips through (Stroke).
func _striking(u: float) -> void:
	you.posing.apply(Stroke.struck(you.swing.keys, u, you.weapon_weight()))
	for h in you.sweep.step(you.get_world_3d().direct_space_state):
		you.blows.land(h)
	if you.phase == Player.Phase.STRIKE and u >= 1.0:
		enter(Player.Phase.FOLLOW, you.swing.follow)


## The weapon's momentum carries the arm on past the end of the cut, and it settles there.
func _following_through(u: float) -> void:
	# the wrist turns over as the blow dies, so that the weapon goes back without turning over
	you.posing.apply(Stroke.followed(you.swing.keys, u, you.weapon_weight()))
	if u >= 1.0:
		you.pose_from = you.placed
		enter(Player.Phase.RECOVER, you.swing.recover)


## Back to the ready, or straight into the next blow if one was asked for. A blow ends below what
## you see, so the weapon is hauled up quickly at first, to be back in sight early, and settles
## slowly; the weight drops a little on the way, not a straight line.
func _recovering(u: float) -> void:
	you.posing.apply(Stroke.brought_back(you.pose_from, you.posing.stance("ready"), u, you.weapon_weight()))
	chain_reset = CHAIN_WINDOW
	if buffer_t > 0.0:
		buffer_t = 0.0
		start_light()
	elif u >= 1.0:
		enter(Player.Phase.READY, 0.0)


## A shove with the guard; held on, it becomes the push attack.
func _pushing(u: float, dt: float) -> void:
	var t := sin(minf(u * PUSH_STRETCH, 1.0) * PI)
	you.posing.apply(ViewMoves.between(you.posing.guard_stance(), you.posing.stance("push"), t))
	if you.phase_t - dt < PUSH_HIT_AT and you.phase_t >= PUSH_HIT_AT:
		_do_push_hit()
	if u < 1.0:
		return
	if attack_held:
		you.blows.begin(you.wdef.push_attack, false, PUSH_STAB_SPEED)
		enter(Player.Phase.STRIKE, you.swing.strike)
	else:
		enter(Player.Phase.READY, 0.0)
