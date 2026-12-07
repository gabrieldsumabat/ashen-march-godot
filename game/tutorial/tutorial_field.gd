class_name TutorialField
extends RefCounted
## The men of the tutorial's day: the Grey Company (its captain, the man you spar with and two
## more, who let you be and are let be by your blows), the Duke's scouts, your own scout who comes
## running with the news, and the Duke's heavy foot behind him. Twice a second each side's men
## choose their foes as parties do in a raid (PartyFight); the first of each of the Duke's parties
## come for you, the rest for the Company, and for you once the Company is down.

const COMPANY_TEAM := "company"
const SIDE_NAME := "The Grey Company"
const COMMAND_EVERY := 0.5
const LIFT := Vector3(0, 0.1, 0)
## Where the Company stands, from the ring's middle: the captain at its north side facing you, the
## man you spar with at its east, the others outside it by the fire.
const COMPANY_AT := [Vector3(0, 0, -3.2), Vector3(3.2, 0, 0), Vector3(-5.5, 0, -2.5), Vector3(-6.0, 0, 1.0)]
const COMPANY_KIT := {"weapon": [["arming_sword", 1.0]], "shield": [["", 1.0]], "body": [["gambeson", 1.0]]}
const CAPTAIN_KIT := {"weapon": [["arming_sword", 1.0]], "shield": [["", 1.0]], "body": [["mail_hauberk", 1.0]], "head": [["kettle_helm", 1.0]]}
const NORTH := Vector3(0, 0, -23.0)       # from the fire: the edge of the north wood, where the Duke's men come out
const FILE_SPACING := 2.4
const RANK_DEPTH := 2.5
const SCOUTS_ON_YOU := 1
const RUNNER_FROM := Vector3(-3.0, 0, -24.0)
const RUNNER_SPEED := 5.0
const RUNNER_REACHES := 3.0    # metres from you at which he gasps it out
const RUNNER_GONE := 2.5       # metres from the way out at which he is away

var scene: TutorialScene
var captain: Raider
var partner: Raider
var company: Array[Raider] = []
var scouts: Array[Raider] = []
var host: Array[Raider] = []
var runner: Raider
var warned := false            # your scout has reached you
var _on_you: Array[Raider] = []
var _command_t := 0.0
var _dice := Dice.new(7)


func _init(owner_scene: TutorialScene) -> void:
	scene = owner_scene


func muster_company() -> void:
	for i in Prologue.COMPANY.size():
		var from: Vector3 = scene.RING_AT + COMPANY_AT[i]
		var r := _company_man(str(Prologue.COMPANY[i]), CAPTAIN_KIT if i == 0 else COMPANY_KIT, from)
		company.append(r)
	captain = company[0]
	captain.display_name = Prologue.CAPTAIN
	captain.set_rank(CombatRank.MOST)
	partner = company[1]
	partner.display_name = Prologue.SPARRING_MAN
	for r in company:
		_face(r, scene.player.global_position)


func send_scouts() -> void:
	scouts = _duke_party(Prologue.SCOUTS, 0.0)
	_set_on_you(scouts, SCOUTS_ON_YOU)


## Your own scout, out of the north wood at a run, making for you.
func send_runner() -> void:
	runner = _company_man("levy", COMPANY_KIT, scene.CLEARING + RUNNER_FROM)
	runner.display_name = Prologue.RUNNER
	runner.order_speed = RUNNER_SPEED
	runner.has_order = true


func send_host() -> void:
	warned = true
	host = _duke_party(Prologue.HOST, -3.0)
	_set_on_you(host, Prologue.HOST_ON_YOU)


func scouts_standing() -> int:
	return standing(scouts).size()


func tick(dt: float) -> void:
	if scene.day.stage == Prologue.RING and not captain.dead:
		captain.turn_to(_toward(captain, scene.player.global_position), dt, Raider.FACE_TURN)
	_run_the_runner()
	_command_t += dt
	if _command_t >= COMMAND_EVERY and scene.day.in_fight():
		_command_t = 0.0
		_command()


## A man of the Company: in its grey, letting you be, standing where he is put until there is a foe.
func _company_man(kind: String, kit: Dictionary, at: Vector3) -> Raider:
	var r := Raider.new()
	r.kind = kind
	r.dice = _dice.fork("company %d" % company.size())
	r.kit = UnitKits.roll(kind, r.dice, kit)
	r.shirt = Palette.MATERIAL_CLOAK
	r.team = COMPANY_TEAM
	r.friendly = true
	r.engaged = false
	r.notice_range = 0.0
	scene.add_child(r)
	r.dress_as("", Palette.MATERIAL_CLOAK)
	r.set_meta("side_name", SIDE_NAME)
	r.global_position = scene.ground(at.x, at.z) + LIFT
	return r


## A party of the Duke's, mustered as a raid musters one, in ranks at the edge of the north wood.
func _duke_party(units: Array, back: float) -> Array[Raider]:
	var band := Warband.of(FactionDb.HOST, units)
	var men: Array[Raider] = []
	var files := mini(units.size(), 4)
	for i in units.size():
		var r := Muster.man(band, i, _dice)
		scene.add_child(r)
		Muster.dress(r, band, i, null)
		var at := scene.CLEARING + NORTH + Vector3((i % files - (files - 1) * 0.5) * FILE_SPACING, 0, back - floorf(float(i) / files) * RANK_DEPTH)
		r.global_position = scene.ground(at.x, at.z) + LIFT
		_face(r, scene.player.global_position)
		men.append(r)
	Raider.hold_a_frame()
	return men


func _set_on_you(men: Array[Raider], how_many: int) -> void:
	for i in men.size():
		if i < how_many:
			_on_you.append(men[i])
			men[i].target = scene.player
		else:
			men[i].target = null
			men[i].engaged = false
			men[i].notice_range = 0.0


## Each side's men choose their foes; with none of the Company left, every man of the Duke's is on you.
func _command() -> void:
	var ours := standing(company)
	var theirs := standing(scouts)
	theirs.append_array(standing(host))
	if theirs.is_empty():
		for r in ours:
			r.disengage()
		return
	PartyFight.choose_foes(ours, theirs, StrategyBook.LINE, INF)
	var free: Array[Raider] = []
	for r in theirs:
		if ours.is_empty() or (_on_you.has(r) and not scene.player.dead):
			r.retarget(scene.player)
			r.engage()
		else:
			free.append(r)
	if not ours.is_empty():
		PartyFight.choose_foes(free, ours, StrategyBook.LINE, INF)


## Your scout runs to you, and once he has told you he runs on south and is gone.
func _run_the_runner() -> void:
	if runner == null or not is_instance_valid(runner) or runner.dead:
		return
	var goal := scene.way_out.global_position if warned else scene.player.global_position
	runner.order_pos = goal
	var off := goal - runner.global_position
	off.y = 0.0
	if not warned and off.length() <= RUNNER_REACHES:
		warned = true
		runner.voice("call")
	elif warned and off.length() <= RUNNER_GONE:
		runner.queue_free()
		runner = null


## --trace: who each standing man of the Company is on, and what he is doing.
func print_foes() -> void:
	for r in standing(company):
		var foe := r.target.display_name if r.target and is_instance_valid(r.target) else "nobody"
		print("TUTORIAL %s on %s, %s, %s" % [r.display_name, foe, "engaged" if r.engaged else "standing", r.state])


func standing(men: Array[Raider]) -> Array[Raider]:
	var out: Array[Raider] = []
	for r: Variant in men:
		if typeof(r) == TYPE_OBJECT and is_instance_valid(r) and not (r as Raider).dead and (r as Raider).state != RaiderState.FLEE:
			out.append(r)
	return out


func _toward(r: Raider, at: Vector3) -> Vector3:
	var to := at - r.global_position
	to.y = 0.0
	return to.normalized()


func _face(r: Raider, at: Vector3) -> void:
	var to := _toward(r, at)
	if to != Vector3.ZERO:
		r.rotation.y = atan2(-to.x, -to.z)
