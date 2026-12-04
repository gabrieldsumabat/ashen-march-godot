class_name RaiderBlows
extends RefCounted
## A man's blows: which he means to strike next and whether he can pay for it, its pace (a slow,
## readable wind-up, a held beat, then fast into the impact, as Vermintide's Stormvermin swing),
## where it lands, and the moment he is open after it. Every blow is one of MoveBook's moves; the
## hit is decided here at the middle of the strike, not by the clip.

const RECOVER_TIME := 0.75     # open after every swing
const HOOK_DRAG := 0.8         # seconds a hooked guard is dragged aside (a leader who hooks: GangLeaders)
const HOOK_TRIP := 1.3         # and seconds a man tripped by the hook reels
const HEAVY_HOLD := Vector2(0.04, 0.09)      # seconds a heavy is held at the top
const STEP_THROUGH := 5.0      # m/s he steps in as a short blow falls
const LONGEST := 4.0           # seconds a blow may take before he gives it up
const DONE_AT := 0.9           # of its move, a blow is over
const FEINT_BREAKS := 0.6      # of the wind-up, a feint breaks off
const FEINT_NEXT := Vector2(0.25, 0.4)       # seconds to the light that follows a feint
const CHECKED_NEXT := Vector2(0.25, 0.5)     # and to the next try after a blow let go unswung
const DROPPED_NEXT := Vector2(0.8, 1.6)      # and after a blow dropped
const CHAINED_NEXT := Vector2(0.35, 0.55)    # and when he comes again quickly (CombatRank chain)
const NEXT := Vector2(0.5, 1.3)              # and otherwise, before his skill and patience
const BACK_OFF := Vector2(0.4, 0.9)          # seconds he gives ground after a blow, now and then
const ROLE_HEAVY := {CombatRole.BREAK: 0.25, CombatRole.HARRY: 0.45}   # more heavies: a breaker's, and a harrier's one committed blow
const HARRY_OFF_FOR := Vector2(1.4, 2.6)     # seconds a harrier falls back and circles after a blow
const SPRING_BACK := 5.0       # m/s of a halqa's spring back after a light blow
const SPRING_BACK_GIVES := 0.6 # seconds he keeps giving ground after it
const SWOOSH_PITCH := {true: 0.75, false: 0.9}
const SPARKS := {true: 22, false: 14}
const BLOOD := 14
const HEAVY_ZONES := [[0.35, "head"], [0.8, "chest"], [1.0, "arm"]]
const LIGHT_ZONES := [[0.45, "chest"], [0.75, "stomach"], [0.9, "arm"], [1.0, "leg"]]
const LIMB_ZONES := [[0.5, "arm"], [1.0, "leg"]]   # a stalker cuts at the arms and legs
## Sweeps: a wider arc than the kind's.
const WIDE := {"fm/pole_cut_side": -0.2, "fm/long_cut_side": -0.4}

static var _reaches := {}      # move and weapon -> how far that blow was last seen to reach (BlowReach.seen)
static var _tells := {}        # move and weapon -> seconds that blow last took from its start to its landing

var man: Raider
var heavy := false
var feint := false
var unblockable := false
var hitstop_until := 0.0        # his blade held in the flesh until then (Raider.hitstop)
var hold_left := 0.0           # the held beat at the top of a heavy
var _landed := false
var _swooshed := false
var _tip_out := 0.0            # how far from his middle his weapon's tip has come in this strike (flat, m)
var _next := {}                # the blow he means to strike next: {"anim", "heavy"}; he stands where it will reach
var _parried := false          # a blow of this swing was parried: a halqa does not spring back from it
var _swing_no := 0             # which of his swings this is, for another man reading it (seen)


func _init(raider: Raider) -> void:
	man = raider


## A new raid: what the last one's men learned of their blows (how far, how long) is not known here.
static func forget_learned() -> void:
	_reaches.clear()
	_tells.clear()


## The blow he means to strike next, settled before he strikes it so that he can stand where it
## will reach: a heavy now and then (more for a breaker or a harrier; a levy has none).
func plan() -> void:
	var T := man.T
	var wants_heavy := man.heavy_chance > 0.0 and man.dice.chance(man.heavy_chance + float(ROLE_HEAVY.get(man.role, 0.0)))
	var strikes_heavy := wants_heavy and not (T.heavy as Array).is_empty() and _can_pay(true)
	_next = {"anim": _any(T.heavy if strikes_heavy else T.light), "heavy": strikes_heavy}


func _any(pool: Array) -> String:
	return str(man.dice.pick(pool))


## Whether he has the breath for the whole of a blow and still keeps back the breath to block a light
## blow from his man (BreathRules.keeps_reserve; the user, 2026-12-03: a light, not a heavy).
func _can_pay(heavy_blow: bool) -> bool:
	var foe := man.target
	var block := man.guard_cost(foe, false) if foe and is_instance_valid(foe) else 0.0
	return BreathRules.keeps_reserve(man.stamina, man.max_stamina, _cost(heavy_blow), block)


func _cost(heavy_blow: bool) -> float:
	return BreathRules.swing_cost(float(man.weapon_def.get("stam", Player.UNARMED_STAM)), heavy_blow) * man.swing_breath


## Whether he can pay for the blow he means to strike next: a heavy he cannot afford becomes a
## light; a light he cannot afford, none at all (he waits for his breath).
func affordable() -> bool:
	if _next.is_empty():
		plan()
	if bool(_next.heavy) and not _can_pay(true):
		_next = {"anim": _any(man.T.light), "heavy": false}
	return _can_pay(false)


## How far the blow he means to strike next reaches (BlowReach): where he stands to fight, and from
## where he commits.
func next_reach() -> float:
	if _next.is_empty():
		plan()
	return _reach_of(str(_next.anim))


## How long that blow takes from its start to its landing: as it last took, or a guess.
func next_tell_time() -> float:
	if _next.is_empty():
		plan()
	return float(_tells.get(_key(str(_next.anim)), Spacing.TELL_GUESS))


## He commits to the blow he meant to strike (plan): a feint by his kind, and the tell: a shout,
## and for a heavy a flare along the weapon (Fx.heavy_glint). Its breath is paid as it falls (step),
## so a feint costs him nothing.
func start() -> void:
	man.raise_guard(false)   # a man swinging is open: a line's shield, held until you are in reach, comes down
	if _next.is_empty():
		plan()
	heavy = bool(_next.heavy)
	if man.role in [CombatRole.HARRY, CombatRole.STALK]:
		man.harry_until = Fighter.now() + man.dice.range_f(HARRY_OFF_FOR.x, HARRY_OFF_FOR.y)   # one blow, then out and round
		man.circle_dir = -man.circle_dir
	feint = heavy and man.dice.chance(float(man.T.feint))
	hold_left = man.dice.range_f(HEAVY_HOLD.x, HEAVY_HOLD.y) if heavy else 0.0
	if man.told_wide:
		hold_left = SwingTell.hang(heavy, _swing_pace() * _tell())
	_landed = false
	_swooshed = false
	_parried = false
	_swing_no += 1
	_tip_out = 0.0
	man.set_state(RaiderState.ATTACK)
	var anim := str(_next.anim)
	_next = {}
	man.play(anim, Blend.SLOW, 1.0)
	unblockable = heavy and man.dice.chance(man.unblockable_chance)
	man.voice("call" if unblockable else ("taunt" if heavy else "effort"), 4.0 if unblockable else 0.0)
	if heavy:
		man.douse()
		man.glint = Fx.heavy_glint(man.sword, unblockable)
	man.next_attack = Fighter.now() + 99.0


## A swing under way, on its move's own timing: a slow, readable wind-up, then the blow comes fast
## and hard; it lands at the middle of the strike, and after it he is open for a moment.
func step(dist: float, fwd: Vector3, dt: float) -> void:
	var mv := playing()
	if not mv.has("strike"):   # no blow is playing (none began, or something else took its place)
		finish()
		return
	var u := done()
	var w_end := float(mv.strike[0]) / float(mv.length)
	var s_end := float(mv.strike[1]) / float(mv.length)
	var lands_at := (w_end + s_end) * 0.5
	var striking := u >= w_end and u < s_end
	man.ap.speed_scale = _pace(mv, u, s_end, dt)
	if striking:
		man.douse()
	if feint and u > w_end * FEINT_BREAKS:
		_feint_into_a_light()
		return
	if striking and not _swooshed:
		_swooshed = true
		man.spend(_cost(heavy))   # paid as the blow falls: a feint is free
		Fx.sound(man, "swoosh", man.sword.tip_point(), 2.0, SWOOSH_PITCH[heavy])
	if striking and not _landed:
		var out := man.sword.tip_point() - man.global_position
		_tip_out = maxf(_tip_out, Vector2(out.x, out.z).length())
	if striking and not _landed and u >= lands_at:
		_landed = true
		_tells[_key()] = man.state_t
		_land()
		_spring_back(fwd)
	if u >= DONE_AT or man.state_t > LONGEST:
		finish()
		return
	_creep_or_check(mv, u, w_end, lands_at, striking, dist, fwd, dt)


## A halqa's light blow that was not parried: he springs back out of reach at once (the user,
## 2026-12-02: hit, then a dodge back). A parried one leaves him where he is.
func _spring_back(fwd: Vector3) -> void:
	if not man.dodges or heavy or _parried:
		return
	man.velocity += -fwd * SPRING_BACK
	man.backoff_t = maxf(man.backoff_t, SPRING_BACK_GIVES)
	man.say("Dodge")


## The swing he is winding up as another man sees it (Fighter.swing_seen): {} once it has landed.
func seen() -> Dictionary:
	if man.state != RaiderState.ATTACK or _landed:
		return {}
	var mv := playing()
	if not mv.has("strike"):
		return {}
	var lands_at := (float(mv.strike[0]) + float(mv.strike[1])) * 0.5 / float(mv.length)
	var left := Spacing.time_left(float(_tells.get(_key(), Spacing.TELL_GUESS)), done(), lands_at)
	return {"id": man.get_instance_id() * 1000 + _swing_no, "left": left, "reach": _reach_of(String(man.ap.current_animation)), "heavy": heavy}


## The heavy's wind-up breaks off to bait your guard, and a quick light comes at once.
func _feint_into_a_light() -> void:
	man.say("Feint")
	drop()
	_next = {"anim": _any(man.T.light), "heavy": false}
	man.next_attack = Fighter.now() + man.dice.range_f(FEINT_NEXT.x, FEINT_NEXT.y)
	man.back_to_idle(Blend.SETTLE)


## He creeps in during the wind-up and steps through as the blow falls (the moves swing in place and
## fall short otherwise), or, his man gone too far for it, lets it go unswung.
func _creep_or_check(mv: Dictionary, u: float, w_end: float, lands_at: float, striking: bool, dist: float, fwd: Vector3, dt: float) -> void:
	var lunge := Vector3.ZERO
	var reach := _reach_of(String(man.ap.current_animation))
	var away := man.away_speed(fwd)
	var left := Spacing.time_left(float(_tells.get(_key(), Spacing.TELL_GUESS)), u, lands_at)
	if u < peak(mv) and not feint and Spacing.checks(dist, reach, away, left, man.top_speed()):
		_check()
		return
	if u < w_end and dist > BlowReach.creep_to(reach):
		lunge = fwd * Spacing.creep_speed(away, man.top_speed())
	elif striking and u < lands_at and dist > BlowReach.step_to(reach):
		lunge = fwd * STEP_THROUGH
	man.walk(lunge, dt)


## His man has gone too far for the blow he is winding up (Spacing.checks): he lets it go unswung
## and comes on, rather than cut the air a pace short of him. It costs him nothing but the moment.
func _check() -> void:
	FightTrace.check(man.display_name)
	drop()
	man.next_attack = Fighter.now() + man.dice.range_f(CHECKED_NEXT.x, CHECKED_NEXT.y)
	man.back_to_idle(Blend.SETTLE)


## The blow is dropped (struck, staggered, called off): no swing, no flare, his turn given up.
func drop() -> void:
	man.sweep.end()
	man.ap.speed_scale = 1.0
	man.douse()
	Raider.release_token(man)
	man.next_attack = Fighter.now() + man.dice.range_f(DROPPED_NEXT.x, DROPPED_NEXT.y)


## How far a blow of his reaches: as far as it was last seen to (BlowReach), or a guess from his
## weapon's length before he has swung it.
func _reach_of(anim: String) -> float:
	var length := man.sword.tip_point().distance_to(man.sword.global_position)
	return float(_reaches.get(_key(anim), BlowReach.guess(length, float(man.T.reach), anim.ends_with("_high"))))


## What a blow of his is known by: the move, the weapon and his kind's reach.
func _key(anim := "") -> String:
	return "%s %s %.2f" % [anim if anim != "" else String(man.ap.current_animation), man.kit_weapon_model(), float(man.T.reach)]


## Whoever his weapon came to, in front of him, takes the blow (BlowReach): an overhead finds the
## head and shoulders, a level cut the body.
func _land() -> void:
	var reach := BlowReach.seen(_tip_out, float(man.T.reach))
	_reaches[_key()] = BlowReach.remembered(float(_reaches.get(_key(), 0.0)), reach)
	var arc: float = WIDE.get(String(man.ap.current_animation), float(man.T.arc))
	var came_to := 0
	for f in man.get_tree().get_nodes_in_group("fighters"):
		var t := f as Fighter
		if t.dead or man.spares(t):
			continue
		var to := t.global_position - man.global_position
		to.y = 0.0
		if to.length() > reach or man.facing().dot(to.normalized()) < arc:
			continue
		_strike(t, to)
		came_to += 1
	var off := man.global_position.distance_to(man.target.global_position) if man.target and is_instance_valid(man.target) else 0.0
	FightTrace.blow(man.display_name, man.ap.current_animation, reach, off, came_to > 0)


## The blow comes to one man: where on him, how hard, and the sparks or the blood.
func _strike(t: Fighter, to: Vector3) -> void:
	var harm := (man.dmg_heavy if heavy else man.dmg_light) * (man.body.harm_mult() if man.body else 1.0)
	var blow := Blow.new(man, harm, _zone_roll(LIMB_ZONES if man.role == CombatRole.STALK else (HEAVY_ZONES if heavy else LIGHT_ZONES)))
	blow.heavy = heavy
	blow.crushing = heavy
	blow.of_weapon(man.weapon_def, heavy)
	blow.unblockable = unblockable
	var r := t.receive_blow(blow)
	if r == BlowResult.PARRY:
		_parried = true
	if man.hooks and heavy and not t.dead:   # the Fen Warden's hook: a guard dragged aside, or a man tripped
		if BlowResult.is_guarded(r) and r != BlowResult.PARRY:
			t.stagger(HOOK_DRAG)
		elif BlowResult.is_through(r):
			t.stagger(HOOK_TRIP)
	var tip := man.sword.tip_point()
	if BlowResult.is_guarded(r):
		if t is Player:   # your own guard throws its own sparks, from where you see it meet the blow
			Fx.sound(man, "clang" if t.guard_rings() else "knock", tip, 0.0)
		else:
			Fx.stopped(man, tip, -to.normalized() + Vector3.UP * 0.5, t.guard_rings(), SPARKS[heavy])
	elif BlowResult.is_through(r):
		Fx.blood(man.get_parent(), t.global_position + Vector3.UP * 1.3, to.normalized() + Vector3.UP * 0.2, BLOOD)


## A zone from a table of [share up to, zone], rolled.
func _zone_roll(table: Array) -> String:
	return BlowRules.zone_roll(table, man.dice.range_f(0.0, 1.0))


## After a swing he is open for a moment: no guard, slow on his feet (your turn). Then he looks
## for the next moment, the quicker the better he is; now and then he gives ground first (the
## browser version's cadence).
func finish() -> void:
	man.ap.speed_scale = 1.0
	man.set_state(RaiderState.RECOVER)
	man.play(man.idle_anim, Blend.SLOW)
	man.loco_anim = man.idle_anim
	if man.dice.chance(float(man.rank_n.chain)):
		man.next_attack = Fighter.now() + man.dice.range_f(CHAINED_NEXT.x, CHAINED_NEXT.y)
	else:
		man.next_attack = Fighter.now() + SwingPace.pause_after(man.dice.range_f(NEXT.x, NEXT.y), man.skill, DefenceOdds.patience(man.hurt())) * man.patience * float(man.rank_n.get("tempo", 1.0))
		if man.dice.chance(DefenceOdds.give_ground_chance(man.hurt())):
			man.backoff_t = man.dice.range_f(BACK_OFF.x, BACK_OFF.y)
	Raider.release_token(man)


## The pace of a blow's move at this point of it, in the Stormvermin rhythm: a slow raise that
## gathers itself at the top (brisk for a light, slow for a heavy), a held beat, then the blow comes
## fast and faster into the impact, and the follow-through bleeds off. A weapon held in both hands
## keeps the times SwingTell gives: so long gathered to the top, so long hung there, so long to fall.
func _pace(mv: Dictionary, u: float, s_end: float, dt: float) -> float:
	var raise_end := peak(mv)
	if man.told_wide and Fighter.now() >= hitstop_until and u < s_end:
		return _told_pace(mv, u, raise_end, dt)
	var sp := 1.0
	if u < raise_end:
		var r := clampf(u / maxf(raise_end, 0.001), 0.0, 1.0)
		sp = SwingPace.raise_pace(heavy, _swing_pace(), _tell(), r)
	elif hold_left > 0.0:
		sp = SwingPace.HELD_CREEP
		hold_left -= dt
	elif u < s_end:
		var p := clampf((u - raise_end) / maxf(s_end - raise_end, 0.001), 0.0, 1.0)
		sp = SwingPace.strike_pace(p)
	else:
		sp = SwingPace.follow_pace((u - s_end) / SwingPace.FOLLOW_SPAN)
	if Fighter.now() < hitstop_until:
		sp = 0.0
	return sp


## The pace of a two-handed blow before it has landed and gone by (SwingTell): the wind-up as it is
## keyed, played to take the time a blow is gathered in; a creep while the weapon hangs at the top;
## then the fall, played to land in the time a blow takes to fall.
func _told_pace(mv: Dictionary, u: float, raise_end: float, dt: float) -> float:
	var top := raise_end * float(mv.length)
	if u < raise_end:
		return SwingTell.gather_pace(top, heavy, _swing_pace() * _tell())
	if hold_left > 0.0:
		hold_left -= dt
		return SwingTell.HANG_CREEP
	var lands := (float(mv.strike[0]) + float(mv.strike[1])) * 0.5
	return SwingTell.fall_pace(lands - top)


## How fast he swings: his kind's pace, slower on a bad right arm (Body.swing_slow).
func _swing_pace() -> float:
	return float(man.T.atk_pace) / (man.body.swing_slow() if man.body else 1.0)


## How much quicker than a plain man's his wind-up comes, by his rank: a heavy's, or a light's
## (CombatRank tell, tell_light); slower for an unwieldy weapon (ItemDb "windup": a halberd).
func _tell() -> float:
	return float(man.rank_n.tell if heavy else man.rank_n.tell_light) / float(man.weapon_def.get("windup", 1.0))


## The move he is swinging (MoveBook), or {} if none is playing.
func playing() -> Dictionary:
	var cur := String(man.ap.current_animation)
	return MoveBook.move_of(cur.substr(3)) if cur.begins_with("fm/") else {}


## How far through the clip playing he is, 0..1.
func done() -> float:
	return man.ap.current_animation_position / maxf(man.ap.current_animation_length, 0.01)


## Where the wind-up tops out, as a fraction of the move: the last key before the blow begins.
static func peak(mv: Dictionary) -> float:
	var top := 0.0
	for k in mv.keys:
		if float(k.t) <= float(mv.strike[0]) - 0.05:
			top = maxf(top, float(k.t))
	return top / float(mv.length)


## Whether the blow is falling: past the top of its wind-up and its held beat.
func falling() -> bool:
	var mv := playing()
	return not mv.is_empty() and done() >= peak(mv) and hold_left <= 0.0
