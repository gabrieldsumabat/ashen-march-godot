class_name TutorialRing
extends RefCounted
## The captain's ring: its posts and rope, the watch kept on what you do (each deed is told to the
## Drill), and the man you spar with, who does what the lesson in hand wants of him (Drill's spar)
## with a blunted blade, and is never the worse for your blows while the drill lasts.

const RADIUS := 4.2
const POSTS := 12
const POST_SIZE := Vector3(0.12, 1.1, 0.12)
const ROPE_HIGH := 0.85
const ROPE_THICK := 0.035
const GATE := 0                # the gap in the rope, on the south side: the post it would start from

# what counts as a deed
const LOOKED_ROUND := 1.4      # radians of turning
const WALKED_FAR := 5.0        # metres
const RAN_FOR := 1.2           # seconds
const JUMP_SPEED := 1.0        # m/s upward, off the ground

# the sparring man
const BLUNT := Vector2(3.0, 6.0)   # the harm of his light and heavy blows in the ring
const STURDY := 3.0            # times a man's health, so no blow of yours breaks him
const HOLDS_OFF := 1.0         # seconds ahead his next blow or guard is put off, every frame
const TOP_UP_BELOW := 0.5      # of your health: below it, you are made whole again

var scene: TutorialScene
var _shown := -1               # the lesson the HUD shows
var _mode := ""
var _real_harm := Vector2.ZERO

var _yaw := 0.0
var _pitch := 0.0
var _turned := 0.0
var _at := Vector3.ZERO
var _walked := 0.0
var _ran := 0.0
var _on_floor := true
var _dodging := false
var _dodged_at := -100.0
var _pushing := false
var _feint_at := 0.0
var _torch := false
var _attacking := false
var _attack_at := 0.0
var _attack_health := 0.0


func _init(owner_scene: TutorialScene) -> void:
	scene = owner_scene


## The posts and the rope, a gap left on the south side; nothing of it stops anyone.
func build() -> void:
	var middle := Node3D.new()
	scene.add_child(middle)
	middle.global_position = scene.ground(scene.RING_AT.x, scene.RING_AT.z)
	for i in POSTS:
		var here := _post(i)
		Mats.box(POST_SIZE, Palette.MATERIAL_WOOD_DARK, here + Vector3(0, POST_SIZE.y * 0.5, 0), middle)
		if i == GATE:
			continue
		var next := _post(i + 1)
		var along := next - here
		Mats.box(Vector3(ROPE_THICK, ROPE_THICK, along.length()), Palette.MATERIAL_LINEN.darkened(0.3), (here + next) * 0.5 + Vector3(0, ROPE_HIGH, 0), middle,
			Vector3(0, rad_to_deg(atan2(along.x, along.z)), 0))
	var man := scene.field.partner
	_real_harm = Vector2(man.dmg_light, man.dmg_heavy)
	man.dmg_light = BLUNT.x
	man.dmg_heavy = BLUNT.y
	man.grow_body("man", STURDY)
	_remember()


## Where a post stands from the ring's middle; the gate's two posts stand either side of due south.
func _post(i: int) -> Vector3:
	var a := PI * 0.5 + TAU * (float(i) - 0.5) / POSTS
	return Vector3(cos(a), 0, sin(a)) * RADIUS


func tick(dt: float) -> void:
	var drill := scene.day.drill
	_watch(dt)
	drill.wait(dt)
	if drill.index != _shown:
		begin_lesson()
	_spar()
	_keep_whole()


## The lesson in hand is told: the captain says it, the HUD shows what to do, the sparring man
## takes his part. Past the last lesson, the captain's last word.
func begin_lesson() -> void:
	var drill := scene.day.drill
	_shown = drill.index
	if scene.trace_on():
		print("TUTORIAL lesson %s" % str(drill.lesson().get("id", "passed")))
	_remember()
	scene.field.captain.voice("taunt")
	if drill.finished():
		scene.hud.clear_lesson()
		scene.hud.speak(Prologue.CAPTAIN, Drill.PASSED)
		_take_part(Drill.REST)
		return
	scene.hud.show_lesson(drill)
	_take_part(drill.spar())


## The drill is over: the sparring man is a fighter again, his blade no longer blunted.
func end() -> void:
	var man := scene.field.partner
	man.dmg_light = _real_harm.x
	man.dmg_heavy = _real_harm.y
	man.grow_body("man")
	_take_part(Drill.REST)
	man.set_rank(CombatRank.of(man.kind))
	_make_whole(scene.player)


## Every blow that reaches anyone (Fighter.blow_heard): yours on the sparring man, his on your guard.
func on_blow(fighter: Fighter, blow: Blow, result: String) -> void:
	if scene.day.stage != Prologue.RING:
		return
	var drill := scene.day.drill
	var player := scene.player
	if blow.from == player and fighter == scene.field.partner:
		if player.swing.get("heavy", false):
			drill.did(Drill.HEAVY)
		elif blow.kind == "pierce":
			drill.did(Drill.THRUST)
		else:
			drill.did(Drill.STRUCK)
	elif fighter == player and result == BlowResult.PARRY:
		drill.did(Drill.PARRIED)
	elif fighter == player and result == BlowResult.BLOCK:
		drill.did(Drill.BLOCKED)


## What you have done this frame that no blow tells of.
func _watch(dt: float) -> void:
	var drill := scene.day.drill
	var player := scene.player
	_turned += absf(angle_difference(_yaw, player.yaw)) + absf(player.pitch - _pitch)
	_yaw = player.yaw
	_pitch = player.pitch
	if _turned >= LOOKED_ROUND:
		drill.did(Drill.LOOKED)
	var moved := player.global_position - _at
	_at = player.global_position
	moved.y = 0.0
	if player.sprinting:
		_ran += dt
	elif player.is_on_floor():
		_walked += moved.length()
	if _walked >= WALKED_FAR:
		drill.did(Drill.WALKED)
	if _ran >= RAN_FOR:
		drill.did(Drill.RAN)
	if player.crouching:
		drill.did(Drill.CROUCHED)
	if _on_floor and not player.is_on_floor() and player.velocity.y > JUMP_SPEED:
		drill.did(Drill.JUMPED)
	_on_floor = player.is_on_floor()
	var dodging := player.legs.dodge_t > 0.0
	if dodging and not _dodging:
		_dodged_at = Fighter.now()
		drill.did(Drill.DODGED)
	_dodging = dodging
	var pushing := player.phase == Player.Phase.PUSH
	if pushing and not _pushing:
		drill.did(Drill.PUSHED)
	_pushing = pushing
	if player.feint_at != _feint_at:
		_feint_at = player.feint_at
		drill.did(Drill.FEINTED)
	if player.torch_out != _torch:
		_torch = player.torch_out
		drill.did(Drill.TORCH)
	_watch_his_blow()


## A blow of his that is over, begun after your dodge or before it, and you no worse for it: dodged.
func _watch_his_blow() -> void:
	var player := scene.player
	var attacking := scene.field.partner.state == RaiderState.ATTACK
	if attacking and not _attacking:
		_attack_at = Fighter.now()
		_attack_health = player.health
	elif _attacking and not attacking and _dodged_at >= _attack_at and player.health >= _attack_health:
		scene.day.drill.did(Drill.EVADED)
	_attacking = attacking


## What has been turned, walked and run is counted from the lesson's start.
func _remember() -> void:
	var player := scene.player
	_yaw = player.yaw
	_pitch = player.pitch
	_at = player.global_position
	_turned = 0.0
	_walked = 0.0
	_ran = 0.0
	_feint_at = player.feint_at
	_torch = player.torch_out


## The sparring man takes up his part in a lesson (Drill's spar).
func _take_part(mode: String) -> void:
	_mode = mode
	var man := scene.field.partner
	var player := scene.player
	man.heavy_chance = 1.0 if mode == Drill.RED else 0.0
	man.unblockable_chance = 1.0 if mode == Drill.RED else 0.0
	man.T["feint"] = 0.0
	man.friendly = mode == Drill.REST   # a friend's blows pass through you and yours through him: not while you spar
	if mode == Drill.REST:
		man.raise_guard(false)
		man.disengage()
		man.retarget(null)   # with you still his man he would be left out of the Company's fight (PartyFight leaves a man on a player alone)
		return
	man.target = player
	man.engage()


## Each frame he is held to his part: a target neither strikes nor guards, a man told to guard
## keeps his guard up and does not strike, and a man told to strike does not guard.
func _spar() -> void:
	var man := scene.field.partner
	if _mode == Drill.REST or man.dead:
		return
	var later := Fighter.now() + HOLDS_OFF
	if _mode in [Drill.TARGET, Drill.GUARDS]:
		man.next_attack = later
	if _mode != Drill.GUARDS:
		man.defence.no_block_until = later
		return
	man.block_until = later
	var coming := scene.player.phase in [Player.Phase.WINDUP, Player.Phase.CHARGE, Player.Phase.STRIKE, Player.Phase.PUSH]
	if not man.guard_up and man.state == RaiderState.IDLE and not coming:
		man.block_at = Fighter.now()


## Nobody is the worse for the ring: the sparring man's wounds are gone as they come, and you are
## made whole when his blunt blade has had half of you.
func _keep_whole() -> void:
	var player := scene.player
	if player.health < player.max_health * TOP_UP_BELOW:
		_make_whole(player)
	_make_whole(scene.field.partner)


## Every part of his body whole again, no wound left on it.
func _make_whole(f: Fighter) -> void:
	var body := f.body
	if body == null:
		f.health = f.max_health
		return
	for part: String in Body.PARTS:
		body.hp[part] = body.max_hp[part]
		body.light[part] = 0
		body.heavy[part] = false
		body.broken[part] = false
	f.sync_health()
