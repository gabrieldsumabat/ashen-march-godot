class_name Raider
extends Fighter
## A melee enemy: keeps to the edge of reach, circles, picks a moment, reads your wind-ups to
## guard or parry, shoves you if you hide behind your guard. Every move he makes is one of MoveBook's
## ("fm/" clips); attacks are played with a slowed, readable wind-up.

signal noticed(who: Raider)
## A man of a wary or timid party who has been crowded, outstayed or struck: his party sets on you.
signal provoked(who: Raider)

const SPEED := 3.0
## The roster. Roles follow Vermintide's: fodder that swarms and dies to anything, tougher
## fodder, an armoured elite, a heavily armoured elite. Names and looks are Ashen March's own.
##   pace: how fast he moves; atk_pace: how fast his blows play; dmg: [light, heavy];
##   reach: centre-to-centre metres; arc: cos of the half-angle the blow covers (sweeps go wide);
##   pool: whose turn to swing; breath: his guard's (it breaks when it runs out). How well he
##   fights (his heavies, parries, feints, how soon he reads you) is his CombatRank's.
const TYPES := {
	"levy": {"name": "Levy", "weight": 0.9, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.0, "pace": 1.15, "atk_pace": 1.35, "dmg": [9.0, 18.0],
		"reach": 1.65, "arc": 0.5, "pool": "fodder",
		"breath": 12.5},
	"marauder": {"name": "Marauder", "weight": 1.0, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.5, "pace": 1.08, "atk_pace": 1.1, "dmg": [16.0, 30.0],
		"reach": 1.75, "arc": 0.45, "pool": "fodder",
		"breath": 25.0},
	"halberdier": {"name": "Halberdier", "weight": 1.4, "weapon": "halberd", "armor": "armored", "helmed": true,
		"poise": 1.0, "pace": 0.95, "atk_pace": 1.0, "dmg": [24.0, 45.0],
		"reach": 2.5, "arc": 0.3, "pool": "elite",
		"breath": 37.5},
	"knight": {"name": "Knight", "weight": 1.7, "weapon": "greatsword", "armor": "super", "helmed": true,
		"poise": 1.6, "pace": 0.82, "atk_pace": 0.9, "dmg": [32.0, 62.0],
		"reach": 2.5, "arc": 0.3, "pool": "elite",
		"breath": 60.0, "scale": 1.12},
	# the original duellists, kept for --duel
	"raider": {"name": "Raider", "weight": 1.0, "weapon": "sword", "armor": "none", "helmed": false,
		"poise": 0.8, "pace": 1.0, "atk_pace": 1.0, "dmg": [30.0, 48.0],
		"reach": 1.75, "arc": 0.45, "pool": "elite",
		"breath": 37.5},
	"thrall": {"name": "Thrall", "weight": 1.1, "weapon": "axe", "armor": "none", "helmed": false,
		"poise": 0.3, "pace": 1.12, "atk_pace": 1.0, "dmg": [18.0, 30.0],
		"reach": 1.75, "arc": 0.45, "pool": "fodder",
		"breath": 20.0},
}
const TWO_HANDED := ["halberd", "greatsword"]   # his kind's weapon takes both hands: no shield
## The moves made from scratch (MoveBook), a set for each way of holding a weapon: the stance, the
## guard with a shield and without, the light blows and the heavy one, and how a blow is taken.
const FORGED := {
	"sword": {"idle": "fm/sword_guard", "guard": "fm/sword_parry", "shield_guard": "fm/shield_up",
		"light": ["fm/sword_cut_side", "fm/sword_cut_back", "fm/sword_thrust"], "heavy": ["fm/sword_cut_high"],
		"hit": "fm/hit_body", "hit_head": "fm/hit_head"},
	"long": {"idle": "fm/long_guard", "guard": "fm/long_parry", "shield_guard": "fm/long_parry",
		"light": ["fm/long_cut_side", "fm/long_cut_back", "fm/long_thrust"], "heavy": ["fm/long_cut_high"],
		"hit": "fm/long_hit_body", "hit_head": "fm/long_hit_head"},
	"pole": {"idle": "fm/pole_guard", "guard": "fm/pole_parry", "shield_guard": "fm/pole_parry",
		"light": ["fm/pole_cut_side", "fm/pole_thrust"], "heavy": ["fm/pole_cut_high"],
		"hit": "fm/pole_hit_body", "hit_head": "fm/pole_hit_head"},
	"spear": {"idle": "fm/spear_guard", "guard": "fm/spear_parry", "shield_guard": "fm/spear_parry",
		"light": ["fm/spear_thrust_high", "fm/spear_thrust_low"], "heavy": ["fm/spear_thrust_heavy"],
		"hit": "fm/spear_hit_body", "hit_head": "fm/spear_hit_head"},
	# a spear in one hand beside a shield: the one-handed stance and gaits ("gait"), and it only thrusts
	"spear_shield": {"gait": "sword", "idle": "fm/sword_guard", "guard": "fm/sword_parry", "shield_guard": "fm/shield_up",
		"light": ["fm/sword_thrust"], "heavy": ["fm/sword_lunge"],
		"hit": "fm/hit_body", "hit_head": "fm/hit_head"},
}
## Which set a weapon's model fights with, where it is not "sword"; and those that only thrust.
const FORGED_SET := {"greatsword": "long", "longsword": "long", "estoc": "long", "halberd": "pole", "bill": "pole", "poleaxe": "pole", "staff": "pole", "fork": "pole", "spear": "spear"}
const THRUSTS_ONLY := {"estoc": "fm/long_thrust", "fork": "fm/pole_thrust"}
## Sweeps: a wider arc than the kind's.
const FORGED_WIDE := {"fm/pole_cut_side": -0.2, "fm/long_cut_side": -0.4}

# the blow
const RECOVER_TIME := 0.75     # open after every swing
const RAISE_PACE := 0.95       # a heavy's wind-up plays slow, settling into the top...
const LIGHT_RAISE_PACE := 1.15 # ...a light's is brisk but plain to see
const HEAVY_SPEEDUP := 1.25    # gold and red heavies: the wind-up only
const SWING_PACE := 1.8        # ...and the blow itself fast

# what he notices
const SENSE_EVERY := 0.12
const LOOK_PACE := 0.55        # of his running pace, going to look
const LOOK_GIVE_UP := 12.0     # seconds walking to a place before he gives it up
const SEARCH_ROUND := 12.0     # metres round where he lost you that he searches
const LOSE_AFTER := 16.0       # seconds chasing where you were before he stops and searches
const NOISE_REACH := 30.0      # a fight is heard this far off
const SEARCH_CORNERS := 4      # corners he searches when he loses you (one more if he is skilled)
const GLANCE_BACK := 0.8       # seconds turning back after a glance

# a party not set on blood (standoff)
const WARY_KEEP := 7.8
const TIMID_KEEP := 11.5
const TIMID_RUN := 4.7         # press a timid man this close and he runs for it
const OUTSTAYED := 9.0         # seconds a wary man stands you within WARN_NEAR before he has had enough
const WARN_NEAR := 14.0

# knocked down
const FALL_TIME := 0.83
const LIE_TIME := 0.6
const RISE_PACE := 1.3
const RISE_TIME := MoveBook.RISE / RISE_PACE

# his part in the fight
const FLANK_FROM := 16.0       # metres: further off than this he simply comes on
const FLANK_RING := 3.2        # how wide he goes round
const HOLD_FROM := 6.5         # where a holding man stands off
const HOLD_CLOSE := 0.45       # m/s he closes while holding
const WAIT_AT := 7.5
const LINE_SPACING := 1.5      # metres between men in a line
const FOOTWORK_WITHIN := 4.5   # this near you he is at his footwork, at a fighting pace (Burden.fight_speed); further off he may run
const LINE_GAP := 0.3          # a line stands this far outside its reach of you
const LINE_PACE := 0.7         # a line walks in at this share of a run
const CAPTAIN_BEHIND := 2.4    # a captain stands this far behind his line
const HARRY_OFF_FOR := Vector2(1.4, 2.6)   # seconds a harrier falls back and circles after a blow
const HARRY_OUT := 2.5         # metres beyond his reach he falls back to
const HARRY_PACE := 1.15       # and comes in this much quicker
const BREAK_PACE := 1.1        # a man breaking a line comes on hard
const ROLE_HEAVY := {"break": 0.25, "harry": 0.45}   # more heavies: a breaker's, and a harrier's one committed blow

const DODGE_PACE := 1.4        # m/s at least, stepping clear of what holds him fast (StuckWatch)
const LOOK_AT_HIS_MAN := 0.25  # seconds between looks at whether anything stands between him and his man

const RAG := [
	# bone, child used for length, radius
	["pelvis", "spine_01", 0.15], ["spine_01", "spine_03", 0.16], ["spine_03", "neck_01", 0.17],
	["Head", "", 0.12],
	["upperarm_l", "lowerarm_l", 0.06], ["lowerarm_l", "hand_l", 0.05],
	["upperarm_r", "lowerarm_r", 0.06], ["lowerarm_r", "hand_r", 0.05],
	["thigh_l", "calf_l", 0.08], ["calf_l", "foot_l", 0.065],
	["thigh_r", "calf_r", 0.08], ["calf_r", "foot_r", 0.065],
]

## Only a few swing at a man at once; the rest circle and wait their turn (horde etiquette).
static var tokens: Array = []
## One blade at a time: fights are a back-and-forth, not a mob. A rushing party (the director's
## "rush" tactic) raises it to two.
static var max_attackers := 1
## Set by a raid: the tile map (walls he cannot see through or walk through), the light, the clock.
static var layout: TileLayout = null
## And where a man can stand in it, for finding his way (NavGrid): null where there are no walls.
static var nav: NavGrid = null
static var dusk := 0.0
## Counted for the test runs (--trace): stretches men meant to walk and those they stood stuck
## through (StuckWatch), blows swung, those that came to someone and those checked unswung, and
## the microseconds spent on every man's frame (mind_us) and of that on finding ways (way_us).
static var tally := {"stretches": 0, "stuck": 0, "blows": 0, "landed": 0, "checked": 0, "mind_us": 0, "way_us": 0}
const WAYS_A_FRAME := 2        # ways found over the walk grid in one frame, by all the men together
static var _ways_frame := -1
static var _ways_found := 0
static var raid_time := 999.0

@export var parry_skill := 0.3

# what he is
var kind := "raider"
var T: Dictionary = {}         # his kind's numbers (TYPES), as his kit changes them
var kit: Dictionary = {}       # slot -> Item: what he was dressed in (UnitKits.roll); his load, weapon
                               # and armour come from it, and his body drops it
var weapon_def: Dictionary = {}  # the weapon his kind carries (UnitKits.main_weapon): its weight and guard, its cost to swing
var load_kg := 0.0             # what he wears and carries (UnitKits.expected_load): it slows him (Burden)
var view := 30.0               # metres he sees a standing man by day (FactionDb.UNITS)
var combat_rank := 3           # how well he fights, 1 to 5 (CombatRank): set_rank
var rank_n: Dictionary = CombatRank.numbers(3)   # that rank's numbers
var skill := 0.5               # how often his guard comes up to a blow he sees (his rank's, and his side's drill)
var pace := 1.0                # his own speed (nobody moves exactly alike)
var dmg_light := 0.0
var dmg_heavy := 0.0
var heavy_chance := 0.3
var unblockable_chance := 0.0  # the share of his heavies no guard can stop (a red glint)
var shirt := Color(0, 0, 0, 0) # his gang's cloth (GangStyles), or none
var shield_paint := Color(0, 0, 0, 0)   # his shield's face: his gang's or his side's colour (Muster)
var shield_mark := ""                   # and its device (ShieldModel)

# his body
var model: Node3D
var skel: Skeleton3D
var torch_arm: TorchArm   # the torch he carries and the arm that holds it up, if he carries one
static var night := 1.0    # how far night has fallen, 0 (dusk) to 1 (RaidState.sky): the raid sets it; dark anywhere else
var ap: AnimationPlayer
var sword: Sword
var told_wide := false         # his weapon is held in both hands: its blows are gathered, hung and let fall (SwingTell)
var moves: Dictionary = FORGED.sword   # the set he fights with
var gait := "fm/sword_"        # what his set's gaits are called: + "walk", "run", "back", "strafe_l", "strafe_r"
var side := ""                 # whose man he is (FactionDb): his side's livery and clothes (WornDb)
var look := {}                 # the forged pieces he wears and the skin they hide (WornLook)
var dresser: Dresser           # puts them on him, and takes them off his corpse
var mark := ""                 # his gang's mark, worn on a bare head (WornDb.MARKS)
var dye := Color.WHITE         # the colour of his gang's mark and of his side's sash
var sashed := false            # he wears that sash, unless his coat carries his side's colours itself
var _wore: Array = []          # the slots of the kit he was given: stripped of it he is bare, not in his kind's usual
var sweep: BladeSweep
var shield_model: ShieldModel
var glint: OmniLight3D
var idle_anim := "fm/sword_guard"
var loco_anim := ""
var anim_len := 1.0
var lean := Vector2.ZERO       # body lean from movement (pitch, roll)

# the fight
var target: Fighter
var state := "idle"
var state_t := 0.0
var next_attack := 1.5
var circle_dir := 1.0
var circle_flip := 0.0
var step_intent := "drift"
var step_pace := 1.0
var read_swing := -1.0
var block_at := -1.0
var block_until := 0.0
var no_block_until := 0.0      # after being baited by a feint
var shoved_guard := false
var atk_heavy := false
var atk_feint := false
var atk_unblockable := false
var atk_landed := false
var atk_swooshed := false
var _tip_out := 0.0            # how far from his middle his weapon's tip has come in this strike (flat, m)
static var _reaches := {}      # move and weapon -> how far that blow was last seen to reach (BlowReach.seen)
static var _tells := {}        # move and weapon -> seconds that blow last took from its start to its landing
var _next_blow := {}           # the blow he means to strike next: {"anim", "heavy"}; he stands where it will reach
var hold_left := 0.0
var hitstop_until := 0.0
var backoff_t := 0.0           # giving ground: after a swing, from a raised guard, short of breath
var _rising := false

# the director's orders: in a raid it moves a party until one of them notices you (engaged =
# false); in the arena everyone starts engaged
var meds: Array[Item] = []     # what he carries to dress his wounds (FieldKit); left on his body
var _treating := {}            # {"item", "left"}: a wound he is dressing, out of a fight
var friendly := false          # his side lets you be (Standing): he watches you but does not set on you unless struck
var engaged := true
var order_pos := Vector3.ZERO
var has_order := false
var order_speed := 1.4
var notice_range := 14.0       # the arena's: no walls there, he notices at once within this
var attackers := 0             # how many of his party may swing at once (0: the arena's max_attackers)
## A party not set on blood (wary or timid: Warband.stance) does not rush you once it has seen
## you: it faces you and keeps its distance. 1 wary: holds its ground and warns you off, and sets
## on you if you crowd it (crowd, metres) or will not go away. 2 timid: gives ground, and runs if
## you press it. Strike any one of them and the matter is settled for all.
var standoff := 0
var crowd := 6.0
var warn_t := 0.0

# his part in the fight
var role := "press"            # "press", "flank", "hold", "wait", "line", "harry", "break" or "captain"
var push := HOLD_FROM          # a holding man's distance, closing
var line_dir := Vector3.ZERO   # the way his line faces (Formation)
var line_slot := 0.0           # his place along it, in men from the middle
var line_spacing := LINE_SPACING   # metres between him and the next man (the Order stands closer)
var line_guards := 0           # a captain: how many still stand in his line
var harry_until := 0.0         # a harrier falling back after his blow, until then
var _role_was := ""

# what he notices
var awareness := 0.0
var sees_target := false
var party_sees := false       # one of his party who fights the same foe sees him (Senses.party_knows)
var last_seen := Vector3.ZERO
var lost_t := 0.0
var looking := false
var poi := Vector3.ZERO
var look_t := 0.0
var look_wait := 0.0
var search_left := 0
var _sense_t := 0.0
var _glance_t := randf_range(Senses.GLANCE_EVERY.x, Senses.GLANCE_EVERY.y)
var _glance_left := 0.0
var _glance_from := 0.0
var _glance_to := 0.0
var route := Route.new()       # his way to where he is going, round what stands in it (NavGrid)
var watch := StuckWatch.new()  # whether he is going nowhere
var _dodge := Vector3.ZERO     # stuck, the way he steps to get clear...
var _dodge_until := 0.0        # ...until then
var _target_clear := true      # nothing stands between him and his man (looked at a few times a second)
var _target_look := 0.0

# co-op (RaidSync): a man whose mind is on another machine
var puppet := false            # moved and posed from the wire, with no mind of his own here
var net_id := 0
var avatar_of := -1            # a player's body: that party member (whose swings are read as yours)
var _net := {}                 # the last pose (PartyWire.POSE) or player state (PartyWire.PLAYER)
var _net_t := 0.0              # when it came, in game time
var _net_swing := 0            # the player's last swing begun here
var fell := false              # dead, and past his last stagger: falling, or lying where he fell
var corpse_from_wire := false  # a guest's puppet: his body falls as the host's did (corpse_pose), not by its own physics
var _corpse_told := false
var _corpse_skel := Transform3D()
var _corpse_to := {}           # bone index -> where the host's body has that bone (skeleton space), in RAG order
## A blow or a shove that reaches a puppet goes to wherever his mind is (RaidSync):
## (puppet, blow) and (puppet, by, dir).
static var puppet_struck := Callable()
static var puppet_shoved := Callable()


## Tokens are counted per target, so two factions fighting each other near you don't take turns
## with the blades aimed at you. (In the arena everyone's target is you, as before.)
static func take_token(r: Raider) -> bool:
	tokens = tokens.filter(func(x): return is_instance_valid(x) and not x.dead)
	if r in tokens:
		return true
	if _holders(r.target) >= r.attacker_limit():
		return false
	tokens.append(r)
	return true


## How many may swing at his target at once: his party's tactic says (attackers), else the arena's.
func attacker_limit() -> int:
	return attackers if attackers > 0 else max_attackers


static func release_token(r: Raider) -> void:
	tokens.erase(r)


static func _holders(t: Fighter) -> int:
	return tokens.filter(func(x): return is_instance_valid(x) and not x.dead and x.target == t).size()


func is_waiting() -> bool:
	if self in Raider.tokens:
		return false
	return _holders(target) >= attacker_limit()


## Turn on someone else (the director's bridge uses this when factions clash near you).
func retarget(t: Fighter) -> void:
	if t == target:
		return
	release_token(self)
	target = t


# ------------------------------------------------------------------ director control

## He joins the fight. Whoever set him on it has shown him where you are, so he makes for you,
## not for the last place he himself saw you (which may be nowhere near, or nowhere at all).
func engage() -> void:
	if engaged or dead:
		return
	engaged = true
	_treating = {}   # whatever he was binding waits
	if state == "treat":
		_set_state("idle")
	looking = false
	lost_t = 0.0
	if target and is_instance_valid(target) and target.is_inside_tree():
		last_seen = target.global_position
	next_attack = now() + randf_range(0.3, 0.8)
	noticed.emit(self)


func disengage() -> void:
	if dead or not engaged:
		return
	if state == "attack":   # called off in the middle of a blow: the blow is dropped, not left hanging for when he is set on again
		_abort_attack()
		_set_state("idle")
	engaged = false
	party_sees = false
	standoff = 0
	release_token(self)


## Walk toward the director's order. In a raid he watches as he goes (Senses): what he half sees
## or hears he goes to look at, and once he is sure of you he commits. In the arena he notices
## anyone in front of him and within notice_range, or anywhere close.
func _follow_order(dt: float) -> void:
	if layout:
		_sense(dt)
		if engaged:
			return
		if looking:
			_look_about(dt)
			return
	var v := Vector3.ZERO
	if has_order:
		var to := order_pos - global_position
		to.y = 0.0
		if to.length() > 0.6:
			var way := _way_to(order_pos)
			v = way * order_speed
			if way != Vector3.ZERO:
				_face(way, dt, 5.0)
	_idle_move(v, dt)
	if layout:
		_glance(dt, v == Vector3.ZERO)
	if layout or target == null or target.dead or notice_range <= 0.0:
		return
	var to_t := target.global_position - global_position
	var d := to_t.length()
	var ahead := (-global_transform.basis.z).dot(to_t / maxf(d, 0.01))
	if d < notice_range and (ahead > -0.2 or d < notice_range * 0.35):
		engage()


# ------------------------------------------------------------------ what he notices (in a raid)
# As the browser version had it: he sees you only where he is looking and no wall stands between,
# grows sure of you over a moment (Senses), comes to look at what he half saw or heard, and when
# he loses you in a fight he goes to where you were and searches the corners round about.

func _sense(dt: float) -> void:
	_sense_t -= dt
	if _sense_t > 0.0:
		return
	_sense_t = SENSE_EVERY
	var band := _view_band(target)
	sees_target = band != "none"
	if sees_target:
		last_seen = target.global_position
		lost_t = 0.0
		if engaged:
			return
		var crouched := _crouched(target)
		var sight_m := Senses.sight(view, dusk, crouched, false, raid_time) * target.seen_mult()
		awareness += Senses.gain(global_position.distance_to(target.global_position), sight_m, crouched, band == "edge") * SENSE_EVERY
		if awareness >= Senses.SURE and friendly and target.is_player_side():
			awareness = Senses.SURE - 0.05   # he knows you, and lets you be
		elif awareness >= Senses.SURE:
			engage()
		elif Senses.goes_to_look(awareness, friendly and target.is_player_side()) and not looking:
			come_to_look(target.global_position, awareness)
	elif not engaged:
		awareness = maxf(0.0, awareness - Senses.FADE * SENSE_EVERY)


## Where he has you in his sight (Senses.view_band): "full", "edge" or "none" (too far, behind
## him, still at the edge of his eye, or a wall between).
func _view_band(t: Fighter) -> String:
	if t == null or not is_instance_valid(t) or t.dead:
		return "none"
	var to := t.global_position - global_position
	var flat := Vector2(to.x, to.z)
	var crouched := _crouched(t)
	if flat.length() > Senses.sight(view, dusk, crouched, engaged, raid_time) * t.seen_mult():
		return "none"
	var face := facing()
	var where := "fighting" if engaged else ("looking" if looking else "idle")
	var moving := Vector2(t.velocity.x, t.velocity.z).length() > Senses.MOVING
	var band := Senses.view_band(where, Vector2(face.x, face.z), flat, crouched, moving)
	if band == "none" or not sees_point(t.global_position):
		return "none"
	return band


## Whether nothing stands between him and a place (the tile map's walls).
func sees_point(p: Vector3) -> bool:
	return layout == null or layout.sees(map_pos(), Vector2(p.x, p.z))


static func _crouched(t: Fighter) -> bool:
	return t != null and t.is_crouched()


## Standing at his ease he looks about now and then (Senses.GLANCE_*): round over his shoulder for a
## moment, then back the way he was facing. Walking, he looks where he goes.
func _glance(dt: float, standing: bool) -> void:
	if not standing:
		_glance_left = 0.0
		return
	if _glance_left > 0.0:
		_glance_left -= dt
		var aim := _glance_to if _glance_left > GLANCE_BACK else _glance_from
		rotation.y = lerp_angle(rotation.y, aim, 1.0 - exp(-7.0 * dt))
		return
	_glance_t -= dt
	if _glance_t <= 0.0:
		_glance_t = randf_range(Senses.GLANCE_EVERY.x, Senses.GLANCE_EVERY.y)
		turn_toward_angle(rotation.y + randf_range(-Senses.GLANCE_TURN, Senses.GLANCE_TURN))


## He turns his head that way at once (a sound, a glance), and back again after.
func turn_toward(at: Vector3) -> void:
	var to := at - global_position
	if engaged or looking or Vector2(to.x, to.z).length() < 0.3:
		return
	turn_toward_angle(atan2(-to.x, -to.z))


func turn_toward_angle(yaw: float) -> void:
	if _glance_left <= 0.0:
		_glance_from = rotation.y
	_glance_to = yaw
	_glance_left = Senses.GLANCE_FOR + GLANCE_BACK


## Something half seen or heard: he goes to look. search: how many corners round about he tries
## once there, if it was you he lost.
func come_to_look(at: Vector3, aware := 0.35, cry := "huh", search := 0) -> void:
	if engaged or dead or state == "flee":
		return
	awareness = maxf(awareness, aware)
	if not looking and cry != "" and randf() < 0.7:
		voice(cry, -4.0)
	looking = true
	poi = at
	look_t = 0.0
	look_wait = randf_range(2.5, 4.0)
	search_left = maxi(search_left, search)


func _look_about(dt: float) -> void:
	look_t += dt
	var to := poi - global_position
	to.y = 0.0
	if to.length() > 1.2 and look_t < LOOK_GIVE_UP:
		var way := _way_to(poi)
		_face(way, dt, 6.0)
		_idle_move(way * SPEED * LOOK_PACE, dt)
		return
	_idle_move(Vector3.ZERO, dt)
	rotation.y += 1.3 * dt          # turning about, looking
	look_wait -= dt
	if look_wait > 0.0:
		return
	if search_left > 0:
		search_left -= 1
		awareness = maxf(awareness, 0.5)
		poi = _spot_near(last_seen, SEARCH_ROUND)
		look_t = 0.0
		look_wait = randf_range(1.5, 3.0)
		return
	looking = false
	if randf() < 0.6:
		voice("hmph", -4.0)


## A place he could stand, somewhere round a point.
func _spot_near(at: Vector3, radius: float) -> Vector3:
	for i in 8:
		var p := Vector2(at.x, at.z) + Vector2(randf_range(-radius, radius), randf_range(-radius, radius))
		if _open_at(p):
			return Vector3(p.x, at.y, p.y)
	return at


## Fighting, he has lost sight of you: to where he saw you last, at a run and looking where he
## goes (so he sees you again as he comes round), and if you are not there he gives up the fight
## and searches round about. Returns true while he is about it.
func _hunt_lost(dt: float) -> bool:
	lost_t += dt
	var to := last_seen - global_position
	to.y = 0.0
	if to.length() > 1.5 and lost_t < LOSE_AFTER:
		var way := _way_to(last_seen)
		_face(way, dt, 8.0)
		_idle_move(way * SPEED * 1.2, dt)
		return true
	disengage()
	come_to_look(_spot_near(last_seen, 3.0), 0.6, "call", SEARCH_CORNERS + (1 if skill > 0.5 else 0))
	return true


## A footfall heard (Senses.step_heard: how far it carries): men in reach who are not fighting grow
## warier with each, half as far through a wall, and past Senses.SUSPECT turn and come to look.
## Hearing alone never makes a man sure of you.
static func hear_step(tree: SceneTree, at: Vector3, reach: float) -> void:
	if layout == null or tree == null or reach <= 0.0:
		return
	var here := Vector2(at.x, at.z)
	for f in tree.get_nodes_in_group("fighters"):
		var r := f as Raider
		if r == null or r.engaged or r.dead or r.state == "flee" or r.friendly:
			continue   # a man whose side lets you be pays your steps no mind
		var d := r.global_position.distance_to(at)
		if d >= reach:
			continue
		var heard_reach := reach * (Senses.THROUGH_WALL if layout.hushed(r.map_pos(), here) else 1.0)
		var gain := Senses.hearing_gain(d, heard_reach)
		if gain <= 0.0:
			continue
		r.awareness = minf(Senses.HEARING_TOPS, r.awareness + gain)
		if Senses.goes_to_look(r.awareness, false):
			r.come_to_look(at, r.awareness)
		else:
			r.turn_toward(at)   # what was that? his head comes round, and his eyes do the rest


## A fight is heard: men within reach of it who are not fighting come to look.
static func hear(tree: SceneTree, at: Vector3, reach := NOISE_REACH) -> void:
	if layout == null or tree == null:
		return
	for f in tree.get_nodes_in_group("fighters"):
		var r := f as Raider
		if r and not r.engaged and not r.dead and r.global_position.distance_to(at) < reach:
			r.come_to_look(at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), 0.35)


## Which way to go to reach a place: straight if nothing is in the way, else corner to corner by a
## way found over the walk grid (Route, NavGrid): through doorways, round tables and fences.
func _way_to(goal: Vector3) -> Vector3:
	var here := map_pos()
	var step := Vector2(goal.x, goal.z)
	if nav:
		var began := Time.get_ticks_usec()
		step = route.next(nav, here, step, now(), Raider._may_find_a_way)
		tally.way_us += Time.get_ticks_usec() - began
	var d := Vector3(step.x - here.x, 0.0, step.y - here.y)
	return d.normalized() if d.length() > 0.12 else Vector3.ZERO


## Finding a way costs: only so many are found in a frame, and whoever asks after that keeps the
## way he has until the next.
static func _may_find_a_way() -> bool:
	var frame := Engine.get_physics_frames()
	if frame != _ways_frame:
		_ways_frame = frame
		_ways_found = 0
	_ways_found += 1
	return _ways_found <= WAYS_A_FRAME


## Whether a man could stand at a place.
static func _open_at(p: Vector2) -> bool:
	if nav:
		return nav.open_at(p)
	return layout == null or layout.walkable_at(p)


## The open ground nearest a place.
static func _open_near(p: Vector2) -> Vector2:
	if nav:
		return nav.nearest_open(p)
	return layout.nearest_walkable(p) if layout else p


func _ready() -> void:
	if kit.is_empty() and not puppet and UnitKits.has(kind):
		kit = UnitKits.roll(kind, Dice.new(randi()))   # every man wears something, whatever made him
	_read_kind()
	set_rank(CombatRank.of(kind))
	pace = randf_range(0.9, 1.1) * float(T.pace)
	fighter_ready()
	grow_body()
	wounded.connect(_on_wounded)
	if not puppet:
		meds = FieldKit.roll(_dice)
	_take_forged_moves()
	_build_body(float(T.get("scale", 1.0)))
	_arm(_weapon_model())
	_add_hit_zones()
	idle_anim = T.idle
	_play(idle_anim, 0.0)
	loco_anim = idle_anim


## His body, as yours (Body), as big as his place or his kind makes it (Body.rank_of, for_rank),
## under the armour his kit puts on his head, body and legs. scale: a fever's toll. Called again
## when his rank is known (Muster). A puppet has none: his mind's body is on the host's machine.
func grow_body(rank := "man", scale := 1.0) -> void:
	if puppet:
		return
	body = Body.for_rank(Body.rank_of(kind, rank), scale)
	max_health = body.total_max()
	worn = {}
	for slot in ["head", "body", "legs"]:
		if kit.has(slot):
			worn[slot] = kit[slot]
	sync_health()


## How well he fights, 1 to 5 (CombatRank): his guard, his heavies (yellow from 2, red from 3),
## his parries, shoves and feints (from 4).
func set_rank(n: int) -> void:
	combat_rank = clampi(n, 1, CombatRank.MOST)
	rank_n = CombatRank.numbers(combat_rank)
	skill = float(rank_n.skill)
	heavy_chance = float(rank_n.heavy)
	unblockable_chance = float(rank_n.red)
	parry_skill = float(rank_n.parry)
	T["feint"] = float(rank_n.feint)


## Whether he parries, shoves and feints (rank 4 and up).
func is_cunning() -> bool:
	return CombatRank.is_cunning(combat_rank)


## A wound that changes how he fights.
func _on_wounded(part: String, what: String) -> void:
	if part.ends_with("_leg") and what in ["broken", "ruined"]:
		say("Limping")
	elif part.ends_with("_arm") and what in ["broken", "ruined"]:
		say("His arm hangs")


## His numbers: his kind's (TYPES, FactionDb.UNITS), then what his kit makes of them: its weight, the
## weapon he really carries, his armour and helm.
func _read_kind() -> void:
	T = (TYPES.get(kind, TYPES.raider) as Dictionary).duplicate()
	display_name = T.name
	max_stamina = T.breath
	armor = T.armor
	helmed = T.helmed
	poise = T.poise
	dmg_light = T.dmg[0]
	dmg_heavy = T.dmg[1]
	var unit: Dictionary = FactionDb.UNITS.get(kind, {})
	view = float(unit.get("view", view))
	load_kg = UnitKits.expected_load(kind)
	weapon_def = ItemDb.def(UnitKits.main_weapon(kind)) if UnitKits.main_weapon(kind) != "" else {}
	if not kit.is_empty():
		load_kg = UnitKits.weight_of(kit)
		if kit.has("weapon"):
			weapon_def = (kit.weapon as Item).def()
			_take_up(weapon_def)
		if kit.has("body"):
			armor = str((kit.body as Item).def().get("armor", armor))
		helmed = kit.has("head") and int((kit.head as Item).def().get("cls", 0)) >= 2
	stamina_regen_mult = Burden.recovery(load_kg)   # a heavy man gets his breath back slowly


## The weapon in his hand: his kind's, or the one his kit gives him (its own model, else its rig's).
func _weapon_model() -> String:
	if not kit.has("weapon"):
		return str(T.weapon)
	var rig: Dictionary = Weapons.ALL.get(str(weapon_def.get("rig", "")), {})
	return str(weapon_def.get("model", rig.get("model", T.weapon)))


## The set of moves (FORGED) a weapon's model is fought with. A spear takes both hands unless a
## shield is on the other arm.
static func forged_set(weapon: String, shielded: bool) -> String:
	var set_name := str(FORGED_SET.get(weapon, "sword"))
	return "spear_shield" if set_name == "spear" and shielded else set_name


## Every man fights with the moves made from scratch, in the set his weapon is held in.
func _take_forged_moves() -> void:
	var weapon := _weapon_model()
	var set_name := forged_set(weapon, shield_item() != null)
	moves = FORGED[set_name]
	gait = "fm/%s_" % moves.get("gait", set_name)
	told_wide = SwingTell.tells(set_name)
	T["idle"] = moves.idle
	T["guard"] = moves.guard
	T["light"] = [THRUSTS_ONLY[weapon]] if THRUSTS_ONLY.has(weapon) else moves.light
	T["heavy"] = moves.heavy


## His body: a capsule to collide with, the rigged model, and on it the forged body dressed in what
## he wears (redress).
func _build_body(sc: float) -> void:
	add_collider(0.34 * sc, 1.8 * sc)
	var built := CharacterModel.build()
	model = built[0]
	skel = built[1]
	ap = built[2]
	model.rotation.y = PI  # the models face +Z, we face -Z
	model.scale = Vector3.ONE * sc
	add_child(model)
	dresser = Dresser.new(skel)
	_wore = kit.keys()
	redress()


## Dresses him again in what his kit now holds: called when his looks are settled (dress_as) and
## when something is taken off his body.
func redress() -> void:
	look = WornLook.of(_worn_ids(), side, mark, sashed)
	dresser.wear(look, dye)
	if sword:
		sword.visible = kit.has("weapon") or not _wore.has("weapon")
	if shield_model:
		shield_model.visible = kit.has("shield")


## Fallen and searched, he is seen in what was left on him. gear: slot -> Item, his body's.
func strip_to(gear: Dictionary) -> void:
	for slot: String in kit.keys():
		if not gear.has(slot):
			kit.erase(slot)
	for slot: String in gear:
		kit[slot] = gear[slot]
	redress()


## His gang's mark on a bare head and, if he is to wear one, the sash of his side, both in this
## colour.
func dress_as(gang_mark: String, colour: Color, with_sash := true) -> void:
	var own := ManLook.of(speaker)   # his own hair and beard, the same wherever he is seen
	dresser.hair_tint = own.hair
	dresser.beard = "beard_man" if own.beard else ""
	mark = gang_mark
	dye = colour
	sashed = with_sash
	redress()


## What he wears, as slot -> item id: his kit, or if he was never given one what his kind usually
## wears.
func _worn_ids() -> Dictionary:
	if _wore.is_empty():
		return WornDb.USUAL.get(kind, {})
	var out := {}
	for slot: String in kit:
		out[slot] = (kit[slot] as Item).id
	return out


## His weapon in his right hand, his fingers closed round the grip and the off hand on the shaft of a
## two-handed one; the sweep that finds what it hits; his shield, if his kit has one and his weapon
## leaves a hand for it.
func _arm(weapon: String) -> void:
	var grip := BoneAttachment3D.new()
	grip.bone_name = "hand_r"
	skel.add_child(grip)
	sword = Sword.new(weapon)
	sword.transform = Transform3D(PoseRig.SEAT, PoseRig.SEAT_AT)   # the seat the moves were solved round
	grip.add_child(sword)
	skel.add_child(GripRig.new())
	sweep = BladeSweep.new(self, sword, 0.1)
	var sh := shield_item()
	if sh:
		shield_model = ShieldModel.for_item(sh, shield_paint, shield_mark)
		ShieldModel.strap(skel, shield_model)


func weapon_model() -> String:
	return sword.kind if sword else ""


## Whether he has a hand to spare for a torch (TorchBearers): his weapon takes one hand and he
## has no shield on the other.
func free_hand() -> bool:
	return skel != null and shield_item() == null and Raider.forged_set(_weapon_model(), false) == "sword"


## Gives him a torch to carry in his left hand, lit. It goes out when he dies.
func carry_torch() -> void:
	if torch_arm or skel == null:
		return
	torch_arm = TorchArm.new()
	skel.add_child(torch_arm)
	died.connect(func(_who: Fighter) -> void: torch_arm.put_out())


## Where a blow can land on him: head, chest, belly, arms and legs, on their bones.
## His hit zones, on his bones: each knows the Body part it is, his own left or right.
func _add_hit_zones() -> void:
	_zone("Head", "head", "head", Shapes.ball_shape(0.14))
	_zone("spine_03", "chest", "chest", Shapes.capsule_shape(0.2, 0.5))
	_zone("spine_01", "stomach", "belly", Shapes.capsule_shape(0.19, 0.4))
	for s in ["l", "r"]:
		var side := "left" if s == "l" else "right"
		_zone("upperarm_" + s, "arm", side + "_arm", Shapes.capsule_shape(0.07, 0.34), Vector3(0, 0.14, 0))
		_zone("lowerarm_" + s, "arm", side + "_arm", Shapes.capsule_shape(0.06, 0.3), Vector3(0, 0.13, 0))
		_zone("thigh_" + s, "leg", side + "_leg", Shapes.capsule_shape(0.1, 0.46), Vector3(0, 0.2, 0))
		_zone("calf_" + s, "leg", side + "_leg", Shapes.capsule_shape(0.08, 0.44), Vector3(0, 0.2, 0))


func _zone(bone: String, zone: String, part: String, shape: Shape3D, offset := Vector3.ZERO) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	make_hitbox(att, zone, shape, Transform3D(Basis(), offset)).set_meta("part", part)


## The weapon he really carries (his kit) against his kind's usual one: it lengthens or shortens his
## reach, makes his blows harder or lighter, and quicker or slower to swing (UnitKits.fit).
func _take_up(w: Dictionary) -> void:
	var usual := UnitKits.main_weapon(kind)
	if usual == "" or w.is_empty():
		return
	var fit := UnitKits.fit(ItemDb.def(usual), w)
	T["reach"] = float(T.reach) * fit.reach
	T["atk_pace"] = float(T.atk_pace) * fit.pace
	dmg_light *= fit.harm
	dmg_heavy *= fit.harm


## A gang's boss or a lieutenant (WarbandBridge): harder to stop and to wear down. A boss shrugs
## off light blows, has twice the breath and strikes harder. How well either fights is his rank's
## (set_rank).
func harden(rank: String) -> void:
	match rank:
		"boss", "captain":
			poise = maxf(poise, 1.5)
			max_stamina *= 2.0
			dmg_light *= 1.2
			dmg_heavy *= 1.25
		"lieutenant":
			poise = maxf(poise, 1.0)
			max_stamina *= 1.4
	stamina = max_stamina


func _play(anim: String, blend := 0.15, speed := 1.0) -> void:
	if not ap.has_animation(anim):
		return
	ap.play(anim, blend, speed)
	anim_len = ap.get_animation(anim).length / max(speed, 0.01)


func _set_state(s: String) -> void:
	state = s
	state_t = 0.0
	if s != "attack":
		_douse()


## The flare of a heavy blow goes out: the blow has fallen, or was never struck.
func _douse() -> void:
	if is_instance_valid(glint):
		glint.queue_free()
	glint = null


# ------------------------------------------------------------------ reactions

## Freeze for a beat when a blade bites, then carry on.
func hitstop(t: float) -> void:
	hitstop_until = now() + t
	ap.speed_scale = 0.0
	get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(ap) and state != "attack": ap.speed_scale = 1.0)


func _abort_attack() -> void:
	sweep.end()
	ap.speed_scale = 1.0
	_douse()
	Raider.release_token(self)
	next_attack = now() + randf_range(0.8, 1.6)


## Committed to a big hit: a gold heavy shrugs off anything lighter than a heavy blow; a red
## (unblockable) one cannot be stopped at all.
func resists_stagger(power: float) -> bool:
	if state != "attack" or not atk_heavy:
		return false
	if atk_unblockable:
		return true
	return power < 1.0


func on_hurt(heavy: bool, zone: String) -> void:
	_treating = {}   # struck while binding a wound: he leaves it
	if friendly and last_attacker != null and last_attacker.is_player_side():
		friendly = false   # struck: whatever his side thinks of you, he does not let that be
	engage()
	if standoff > 0:
		provoked.emit(self)
	if state == "down":
		voice("pain" if heavy else "oof")   # struck where he lies: he stays down
		return
	if resists_stagger(last_hit_power):
		voice("oof")
		say("Unflinching")   # he takes the wound but the blow keeps coming
		return
	voice("pain" if heavy else "oof")
	# morale: badly hurt fodder may break and run
	if T.pool == "fodder" and health < max_health * 0.2 and randf() < 0.2:
		flee()
		return
	# poise: the blow staggers (and interrupts) only if it is strong enough for this enemy.
	# Fodder (poise 0) is knocked out of any swing; elites shrug off light blows and keep coming.
	if last_hit_power >= poise and (heavy or poise <= 0.0):
		_abort_attack()
		_set_state("hurt")
		_play(_hit_anim(zone), 0.08, 1.3)
		next_attack = now() + randf_range(0.6, 1.2)
		return
	# a light blow: flinch without losing the thread (an attack in progress keeps going)
	var tip := (0.22 if zone in ["head", "chest"] else 0.12) / (1.0 + poise)
	var tw := create_tween()
	tw.tween_property(model, "rotation:x", -tip, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	velocity += -facing() * 1.2
	if state != "attack":
		next_attack = maxf(next_attack, now() + 0.4)


## Where the wind-up tops out, as a fraction of the move: the last key before the blow begins.
func _peak_frac(mv: Dictionary) -> float:
	var peak := 0.0
	for k in mv.keys:
		if float(k.t) <= float(mv.strike[0]) - 0.05:
			peak = maxf(peak, float(k.t))
	return peak / float(mv.length)


func flee() -> void:
	if dead or state == "flee":
		return
	_abort_attack()
	say("Breaks and runs")
	_set_state("flee")
	team = "fled"          # out of the fight: no longer counted, no longer struck at
	remove_from_group("fighters")
	loco_anim = ""


func on_staggered(_t: float) -> void:
	if state == "down":
		return
	_abort_attack()
	_set_state("hurt")
	_play(_hit_anim(), 0.08, 1.2)


func weapon_weight() -> float:
	return float(T.get("weight", 1.0))


func weapon_kg() -> float:
	return float(weapon_def.get("weight", super()))


func carried_kg() -> float:
	return load_kg


# ------------------------------------------------------------------ knocked down
# Shoved by a much heavier man he goes down (his set's "fall_back" lays him on his back, as it does
# a dying man), lies a moment, then gets up (its "rise": MoveBook). Down, he can neither swing nor
# guard: it is your moment.

func shoved(result: String, dir: Vector3) -> void:
	if result == "down":
		_knock_down(dir)
		return
	super(result, dir)


func _knock_down(dir: Vector3) -> void:
	_abort_attack()
	raise_guard(false)
	block_at = -1.0
	say("Knocked down")
	voice("oof")
	_set_state("down")
	_rising = false
	stagger_t = FALL_TIME + LIE_TIME + RISE_TIME
	velocity += dir * float(GuardRules.SHOVE_SPEED.down)
	_play(gait + "fall_back", 0.06, 1.0)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))


## Down: falling, lying, then getting up; back on his feet he is himself again.
func _lie(dt: float) -> void:
	_idle_move(Vector3.ZERO, dt)
	if not _rising and state_t >= FALL_TIME + LIE_TIME:
		_rising = true
		_play(gait + "rise", 0.15, 1.0)
		ap.speed_scale = RISE_PACE
	if state_t >= FALL_TIME + LIE_TIME + RISE_TIME:
		ap.speed_scale = 1.0
		_set_state("idle")
		_play(idle_anim, 0.2)
		loco_anim = idle_anim
		next_attack = maxf(next_attack, now() + 0.4)


func guard_factor() -> float:
	return GuardRules.guard_of(float(weapon_def.get("guard", 1.0)), shield_def())


func parries_free() -> bool:
	return bool(weapon_def.get("parry_free", false))


func shield_item() -> Item:
	if T.get("weapon", "") in TWO_HANDED:
		return null
	return Loadout.shield_with(kit.get("shield"), kit.get("weapon"))


## A man whose side lets you be: his blows pass through you, as yours through him.
func spares(other: Fighter) -> bool:
	return super(other) or (friendly and other.is_player_side())


func on_shield_split() -> void:
	kit.erase("shield")
	if shield_model:
		shield_model.queue_free()
		shield_model = null
	say("Shield splits")


## The sword-and-shield guard with a shield on his arm, his own kind's without.
func _guard_anim() -> String:
	return str(moves.shield_guard if shield_model else moves.guard)


## The clip of a blow taken: where it landed.
func _hit_anim(zone := "") -> String:
	return str(moves.hit_head if zone == "head" else moves.hit)


func on_stumble(t: float, push: Vector3) -> void:
	# rocked back on the guard: shoved, leaning back, and no swing until the feet are under him
	velocity += push
	next_attack = maxf(next_attack, now() + t + 0.15)
	if model and state != "hurt":
		var tw := create_tween()
		tw.tween_property(model, "rotation:x", 0.16 * minf(t / 0.3, 1.5), 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(model, "rotation:x", 0.0, t + 0.1).set_ease(Tween.EASE_IN_OUT)


func on_death(killer: Fighter) -> void:
	_abort_attack()
	_set_state("dead")
	collision_layer = 0
	collision_mask = LAYER_WORLD
	voice("death")
	# stagger a beat on the killing blow, then the body goes slack
	_play(_hit_anim(), 0.06, 1.0)
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))
	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(self) or _corpse_told:
		return
	if corpse_from_wire:
		await get_tree().create_timer(0.8).timeout   # the host's body is on its way; only if it is lost does he fall here
		if not is_instance_valid(self) or _corpse_told:
			return
	_fall((global_position - killer.global_position).normalized() if killer and is_instance_valid(killer) else -facing())


## He falls where he stands and lies as he fell: on his back when the blow came from in front of
## him, on his face when it came from behind (MoveBook.FALLS). A fall made beforehand, like every
## other move: a body left to physics flailed.
func _fall(push: Vector3) -> void:
	fell = true
	_play(gait + ("fall_back" if push.dot(facing()) < 0.0 else "fall_front"), 0.12, 1.0)


# ------------------------------------------------------------------ brain

func _physics_process(dt: float) -> void:
	var began := Time.get_ticks_usec()
	_live(dt)
	tally.mind_us += Time.get_ticks_usec() - began


## One frame of him: a puppet is moved from the wire; a man of his own mind notices, thinks,
## walks and fights.
func _live(dt: float) -> void:
	if puppet:
		_puppet_step(dt)
		return
	tick_fighter(dt)
	backoff_t = maxf(0.0, backoff_t - dt)
	state_t += dt
	if dead:
		velocity = Vector3.ZERO
		move_and_slide()
		return
	if FieldKit.may_dress(engaged) and state != "flee" and _dress_wounds(dt):
		return
	if not engaged and state != "flee":
		_follow_order(dt)
		return
	if target == null or target.dead:
		_idle_move(Vector3.ZERO, dt)
		return
	if layout and state != "flee":
		_sense(dt)
		if not sees_target and not party_sees and state != "attack" and state != "hurt" and state != "down" and _hunt_lost(dt):
			_locomotion()
			return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var fwd := to.normalized()
	var right := Vector3.UP.cross(fwd)
	_face_target(fwd, dt)
	match state:
		"down":
			_lie(dt)
			return
		"attack":
			_attack_step(dist, fwd, dt)
			return
		"hurt":
			if state_t >= min(anim_len, 0.7) and stagger_t <= 0.0:
				_set_state("idle")
				_play(idle_anim, 0.2)
			_idle_move(Vector3.ZERO, dt)
			return
		"recover":
			if state_t >= RECOVER_TIME:
				_set_state("idle")
			_idle_move(-fwd * 0.25, dt)
			return
		"flee":
			# broken: run for the trees, out of the fight
			raise_guard(false)
			_idle_move(-fwd * SPEED * 1.2, dt)
			_locomotion()
			if state_t > 6.0:
				died.emit(self)
				queue_free()
			return
		"guard":
			_guard_step(fwd, dt)
			return
	if standoff > 0 and target.is_player_side():
		_stand_off(dist, fwd, right, dt)
		return
	if target.is_player_side() and _read_your_swing(target, dist, fwd):
		return
	if block_at > 0.0 and now() >= block_at:
		block_at = -1.0
		raise_guard(true)
		block_until = now() + randf_range(0.6, 1.0)
		_set_state("guard")
		_play(_guard_anim(), 0.1, 1.0)
		return
	if now() > circle_flip:
		_pick_footwork()
	var flanked := _on_flank()
	var winded := stamina < max_stamina * 0.22
	var away := _away_speed(fwd)
	_look_at_his_man()
	var opening := target.stagger_t > 0.0 or (bool(rank_n.punish) and target.in_a_swing() and target.swing_seen().is_empty())
	var giving_ground := (backoff_t > 0.0 or winded) and not opening
	var will_land := _target_clear and Spacing.commits(dist, _fight_reach(), away, _tell_time(), top_speed())
	var my_turn := _may_strike(dist, flanked) and not giving_ground and (now() >= next_attack or opening)
	var step := _role_move(dist, fwd, right, flanked, winded, dt) * SPEED
	if my_turn and not will_land and _target_clear and Raider._holders(target) < attacker_limit():
		step = _into_reach(fwd)   # his turn, and his weapon will not reach from where he stands
	if dist < FOOTWORK_WITHIN:
		step = step.limit_length(Spacing.chase_speed(away, Burden.fight_speed(Player.WALK, pace, load_kg), top_speed()))
	_idle_move(step, dt)
	if my_turn and will_land and _affords_blow() and Raider.take_token(self):
		_start_attack()


## His turn to strike and his man out of his own weapon's reach (a short axe in a line spaced for
## longer ones, a place in the fight kept just too far off): whatever his part, he steps in until
## the blow he means will land (Spacing.commits).
func _into_reach(fwd: Vector3) -> Vector3:
	return fwd * SPEED * pace * (body.pace_mult() if body else 1.0)


## Out of the fight, he sees to himself (FieldKit): stands, binds a bleed or salves a hurt for as
## long as it takes (ItemUse.seconds), watching all the while. True while he is at it. Set on again,
## or struck, he leaves it half done (engage, on_hurt).
func _dress_wounds(dt: float) -> bool:
	if body == null:
		return false
	if _treating.is_empty():
		var it := FieldKit.pick(meds, body)
		if it == null:
			return false
		_treating = {"item": it, "left": ItemUse.seconds(it)}
		raise_guard(false)
		_set_state("treat")
		_play(idle_anim, 0.25)
		loco_anim = idle_anim
		Fx.sound(self, "cloth", global_position + Vector3.UP, -4.0)
		say("Binds his wounds")
	if layout:
		_sense(dt)
		if engaged:
			return false
	_idle_move(Vector3.ZERO, dt)
	_treating.left = float(_treating.left) - dt
	if float(_treating.left) <= 0.0:
		var it: Item = _treating.item
		if ItemUse.use(it, null, body).used_up:
			meds.erase(it)
		sync_health()
		_treating = {}
		_set_state("idle")
	return true


## How fast his man is going from him, m/s (coming at him: less than nothing).
func _away_speed(fwd: Vector3) -> float:
	return target.velocity.dot(fwd)


## Whether anything stands between him and his man (a table, a wall's end): looked at a few times
## a second. With something in the way he goes round it, and does not swing across it.
func _look_at_his_man() -> void:
	if nav == null or now() < _target_look:
		return
	_target_look = now() + LOOK_AT_HIS_MAN + route.stagger * 0.2
	var his := target.map_pos()
	_target_clear = nav.clear(map_pos(), his) or not nav.open_at(his)


## The blow he means to strike next, settled before he strikes it so that he can stand where it
## will reach: a heavy now and then (more for a breaker or a harrier; a levy has none).
func _plan_blow() -> void:
	var heavy := heavy_chance > 0.0 and randf() < heavy_chance + float(ROLE_HEAVY.get(role, 0.0)) and not (T.heavy as Array).is_empty() and _can_pay(true)
	var pool: Array = T.heavy if heavy else T.light
	_next_blow = {"anim": str(pool[randi() % pool.size()]), "heavy": heavy}


## Whether he has the breath for the whole of a blow (GuardRules.can_swing).
func _can_pay(heavy: bool) -> bool:
	return GuardRules.can_swing(stamina, GuardRules.swing_cost(float(weapon_def.get("stam", Player.UNARMED_STAM)), heavy))


## Whether he can pay for the blow he means to strike next: a heavy he cannot afford becomes a
## light; a light he cannot afford, none at all (he waits for his breath).
func _affords_blow() -> bool:
	if _next_blow.is_empty():
		_plan_blow()
	if bool(_next_blow.heavy) and not _can_pay(true):
		var lights: Array = T.light
		_next_blow = {"anim": str(lights[randi() % lights.size()]), "heavy": false}
	return _can_pay(false)


## How far the blow he means to strike next reaches (BlowReach): where he stands to fight, and from
## where he commits.
func _fight_reach() -> float:
	if _next_blow.is_empty():
		_plan_blow()
	return _reach_of(str(_next_blow.anim))


## How long that blow takes from its start to its landing: as it last took, or a guess.
func _tell_time() -> float:
	if _next_blow.is_empty():
		_plan_blow()
	return float(_tells.get(_blow_key(str(_next_blow.anim)), Spacing.TELL_GUESS))


## Faces the target: slowly during a wind-up and while the weapon hangs at its top, not at all once
## the blow is falling, so a sideways dodge takes you out of its arc (as in Vermintide); not at all
## lying where he fell.
func _face_target(fwd: Vector3, dt: float) -> void:
	var turn := 9.0
	if state == "down":
		turn = 0.0
	elif state == "attack":
		var mv := _move_playing()
		var falling := not mv.is_empty() and _move_done() >= _peak_frac(mv) and hold_left <= 0.0
		turn = 0.0 if falling else 2.5
	_face(fwd, dt, turn)


func _face(dir: Vector3, dt: float, rate: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * dt))


## The move he is swinging (MoveBook), or {} if none is playing.
func _move_playing() -> Dictionary:
	var cur := String(ap.current_animation)
	return MoveBook.move_of(cur.substr(3)) if cur.begins_with("fm/") else {}


## How far through the clip playing he is, 0..1.
func _move_done() -> float:
	return ap.current_animation_position / maxf(ap.current_animation_length, 0.01)


## A swing under way, on its move's own timing: a slow, readable wind-up, then the blow
## comes fast and hard; it lands at the middle of the strike, and after it he is open for a moment.
func _attack_step(dist: float, fwd: Vector3, dt: float) -> void:
	var mv := _move_playing()
	if not mv.has("strike"):   # no blow is playing (none began, or something else took its place): he is done swinging
		_finish_swing()
		return
	var u := _move_done()
	var w_end := float(mv.strike[0]) / float(mv.length)
	var s_end := float(mv.strike[1]) / float(mv.length)
	var striking := u >= w_end and u < s_end
	ap.speed_scale = _blow_pace(mv, u, s_end, dt)
	if striking:
		_douse()
	# a feint: the heavy's wind-up breaks off to bait your guard, and a quick light comes at once
	if atk_feint and u > w_end * 0.6:
		say("Feint")
		_abort_attack()
		var lights: Array = T.light
		_next_blow = {"anim": str(lights[randi() % lights.size()]), "heavy": false}
		next_attack = now() + randf_range(0.25, 0.4)
		_set_state("idle")
		_play(idle_anim, 0.15)
		loco_anim = idle_anim
		return
	if striking and not atk_swooshed:
		atk_swooshed = true
		spend(GuardRules.swing_cost(float(weapon_def.get("stam", Player.UNARMED_STAM)), atk_heavy))   # paid as the blow falls: a feint is free
		Fx.sound(self, "swoosh", sword.tip_point(), 2.0, 0.75 if atk_heavy else 0.9)
	# The blow lands at the middle of the strike. (The clip is for reading the attack; the hit is
	# decided here, as in Vermintide.)
	if striking and not atk_landed:
		var out := sword.tip_point() - global_position
		_tip_out = maxf(_tip_out, Vector2(out.x, out.z).length())
	if striking and not atk_landed and u >= (w_end + s_end) * 0.5:
		atk_landed = true
		_tells[_blow_key()] = state_t
		_resolve_blow()
	if u >= 0.9 or state_t > 4.0:
		_finish_swing()
	# creep in during the wind-up, step through as the blow falls
	# (the clips swing in place and fall short otherwise)
	var lunge := Vector3.ZERO
	var reach := _blow_reach()
	var away := _away_speed(fwd)
	var left := Spacing.time_left(float(_tells.get(_blow_key(), Spacing.TELL_GUESS)), u, (w_end + s_end) * 0.5)
	if u < _peak_frac(mv) and not atk_feint and Spacing.checks(dist, reach, away, left, top_speed()):
		_check_blow()
		return
	if u < w_end and dist > BlowReach.creep_to(reach):
		lunge = fwd * Spacing.creep_speed(away, top_speed())
	elif striking and u < (w_end + s_end) * 0.5 and dist > BlowReach.step_to(reach):
		lunge = fwd * 5.0
	_idle_move(lunge, dt)


## His man has gone too far for the blow he is winding up (Spacing.checks): he lets it go unswung
## and comes on, rather than cut the air a pace short of him. It costs him nothing but the moment.
func _check_blow() -> void:
	tally.checked += 1
	if trace:
		print("EV %.2f %s: checks his blow" % [now(), display_name])
	_abort_attack()
	next_attack = now() + randf_range(0.25, 0.5)
	_set_state("idle")
	_play(idle_anim, 0.15)
	loco_anim = idle_anim


## How far the blow he is swinging reaches.
func _blow_reach() -> float:
	return _reach_of(String(ap.current_animation))


## How far a blow of his reaches: as far as it was last seen to (BlowReach), or a guess from his
## weapon's length before he has swung it.
func _reach_of(anim: String) -> float:
	var length := sword.tip_point().distance_to(sword.global_position)
	return float(_reaches.get(_blow_key(anim), BlowReach.guess(length, float(T.reach), anim.ends_with("_high"))))


## What a blow of his is known by: the move, the weapon and his kind's reach.
func _blow_key(anim := "") -> String:
	return "%s %s %.2f" % [anim if anim != "" else String(ap.current_animation), _weapon_model(), float(T.reach)]


## Whoever his weapon came to, in front of him, takes the blow (BlowReach): an overhead finds the
## head and shoulders, a level cut the body.
func _resolve_blow() -> void:
	var reach := BlowReach.seen(_tip_out, float(T.reach))
	_reaches[_blow_key()] = BlowReach.remembered(float(_reaches.get(_blow_key(), 0.0)), reach)
	var came_to := 0
	for f in get_tree().get_nodes_in_group("fighters"):
		var t := f as Fighter
		if t.dead or spares(t):
			continue
		var to := t.global_position - global_position
		to.y = 0.0
		var arc: float = FORGED_WIDE.get(String(ap.current_animation), float(T.arc))
		if to.length() > reach or facing().dot(to.normalized()) < arc:
			continue
		var zone: String
		var roll := randf()
		if atk_heavy:
			zone = "head" if roll < 0.35 else ("chest" if roll < 0.8 else "arm")
		else:
			zone = "chest" if roll < 0.45 else ("stomach" if roll < 0.75 else ("arm" if roll < 0.9 else "leg"))
		var blow := Blow.new(self, (dmg_heavy if atk_heavy else dmg_light) * (body.harm_mult() if body else 1.0), zone)
		blow.heavy = atk_heavy or T.pool == "elite"
		blow.crushing = atk_heavy
		blow.of_weapon(weapon_def, atk_heavy)
		blow.unblockable = atk_unblockable
		var r := t.receive_blow(blow)
		came_to += 1
		if r == "block" or r == "parry" or r == "guarddown":
			if t is Player:   # your own guard throws its own sparks, from where you see it meet the blow
				Fx.sound(self, "clang" if t.guard_rings() else "knock", sword.tip_point(), 0.0)
			else:
				Fx.stopped(self, sword.tip_point(), -to.normalized() + Vector3.UP * 0.5, t.guard_rings(), 22 if atk_heavy else 14)
		elif r == "hit" or r == "guardbreak":
			Fx.blood(get_parent(), t.global_position + Vector3.UP * 1.3, to.normalized() + Vector3.UP * 0.2, 14)
	tally.blows += 1
	tally.landed += 1 if came_to > 0 else 0
	if trace and target and is_instance_valid(target):
		print("BLOW %.2f %s %s reach %.2f, his man %.2f m off: %s" % [now(), display_name, ap.current_animation, reach, global_position.distance_to(target.global_position), "came to him" if came_to > 0 else "short"])


## After a swing he is open for a moment: no guard, slow on his feet (your turn). Then he looks
## for the next moment, the quicker the better he is; now and then he gives ground first (the
## browser version's cadence).
func _finish_swing() -> void:
	ap.speed_scale = 1.0
	_set_state("recover")
	_play(idle_anim, 0.25)
	loco_anim = idle_anim
	if randf() < float(rank_n.chain):
		next_attack = now() + randf_range(0.35, 0.55)   # he comes again quickly, with a breath to answer him (CombatRank)
	else:
		next_attack = now() + randf_range(0.5, 1.3) / (0.6 + skill) * GuardRules.patience(_hurt())
		if randf() < GuardRules.give_ground_chance(_hurt()):
			backoff_t = randf_range(0.4, 0.9)
	Raider.release_token(self)


## The pace of a blow's move at this point of it, in the Stormvermin rhythm: a slow raise that
## gathers itself at the top (brisk for a light, slow for a heavy), a held beat, then the blow comes
## fast and faster into the impact, and the follow-through bleeds off. A weapon held in both hands
## keeps the times SwingTell gives: so long gathered to the top, so long hung there, so long to fall.
func _blow_pace(mv: Dictionary, u: float, s_end: float, dt: float) -> float:
	# the top of the wind-up: the last key before the blow starts (the fully drawn-back pose)
	var raise_end := _peak_frac(mv)
	var sp := 1.0
	if told_wide and now() >= hitstop_until and u < s_end:
		return _told_pace(mv, u, raise_end, dt)
	if u < raise_end:
		var base := (RAISE_PACE if atk_heavy else LIGHT_RAISE_PACE) * _swing_pace() * _tell()
		var r := clampf(u / maxf(raise_end, 0.001), 0.0, 1.0)
		sp = base * lerpf(1.0, 0.4 if atk_heavy else 0.6, smoothstep(0.65, 1.0, r))
	elif hold_left > 0.0:
		sp = 0.15              # a breath at the top, still moving: never a dead stop
		hold_left -= dt
	elif u < s_end:
		var p := clampf((u - raise_end) / maxf(s_end - raise_end, 0.001), 0.0, 1.0)
		sp = lerpf(SWING_PACE, SWING_PACE * 1.5, p)
	else:
		var q := clampf((u - s_end) / 0.15, 0.0, 1.0)
		sp = lerpf(1.6, 0.9, q)
	if atk_heavy and u < raise_end:
		sp *= HEAVY_SPEEDUP   # only the wind-up is quicker; the fall of the blade stays readable
	if now() < hitstop_until:
		sp = 0.0
	return sp


## The pace of a two-handed blow before it has landed and gone by (SwingTell): the wind-up as it is
## keyed, played to take the time a blow is gathered in; a creep while the weapon hangs at the top;
## then the fall, played to land in the time a blow takes to fall.
func _told_pace(mv: Dictionary, u: float, raise_end: float, dt: float) -> float:
	var top := raise_end * float(mv.length)
	if u < raise_end:
		return SwingTell.gather_pace(top, atk_heavy, _swing_pace() * _tell())
	if hold_left > 0.0:
		hold_left -= dt
		return SwingTell.HANG_CREEP
	var lands := (float(mv.strike[0]) + float(mv.strike[1])) * 0.5
	return SwingTell.fall_pace(lands - top)


## How fast he swings: his kind's pace, slower on a bad right arm (Body.swing_slow).
func _swing_pace() -> float:
	return float(T.atk_pace) / (body.swing_slow() if body else 1.0)


## How much quicker than a plain man's his wind-up comes, by his rank: a heavy's, or a light's
## (CombatRank tell, tell_light); slower for an unwieldy weapon (ItemDb "windup": a halberd).
func _tell() -> float:
	return float(rank_n.tell if atk_heavy else rank_n.tell_light) / float(weapon_def.get("windup", 1.0))


## His guard is up: a feint that drew it drops it for a moment (baited); another blow coming keeps it
## up if he can; otherwise it comes down when its time is out.
func _guard_step(fwd: Vector3, dt: float) -> void:
	if target.is_player_side() and target.feint_at > guard_since:
		say("Baited")
		raise_guard(false)
		no_block_until = now() + 1.0
		_set_state("idle")
		_play(idle_anim, 0.15)
		return
	var coming := target.swing_seen() if target.is_player_side() else {}
	if coming.has("held"):
		block_until = maxf(block_until, now() + 0.4)   # he keeps his guard on a heavy you are still holding
		coming = {}
	if not coming.is_empty() and read_swing != float(coming.id):
		read_swing = float(coming.id)
		if randf() < GuardRules.block_chance(skill, _hurt(), shield_model != null):
			block_until = maxf(block_until, now() + float(coming.left) + 0.35)
	if now() >= block_until:
		raise_guard(false)
		_set_state("idle")
		_play(idle_anim, 0.2)
	_idle_move(-fwd * 0.3, dt)


## He reads you: he sees your blow coming and gets his guard up by his skill, harder the more he is
## hurt (he is fighting for his life), or steps back out of reach (GuardRules); any wind-up he still
## has time to answer, from as far as your weapon reaches (a spear's thrust is quick and comes in
## chains: it often starts while he is still busy with his own swing). A long-held guard he may
## shove. True if the shove took his turn.
func _read_your_swing(p: Fighter, dist: float, fwd: Vector3) -> bool:
	var coming := p.swing_seen()
	var react := float(rank_n.react) + (body.guard_delay() if body else 0.0)
	if coming.has("held"):
		# a heavy you hold back: he raises his guard once it has been held long enough for his rank
		if CombatRank.reads_charge(combat_rank, float(coming.held)) and dist < float(coming.reach) + 1.0 and now() >= no_block_until and block_at < 0.0:
			block_at = now() + react
		coming = {}
	if not coming.is_empty() and float(coming.left) > react and dist < float(coming.reach) + 1.0 and read_swing != float(coming.id):
		read_swing = float(coming.id)
		if now() >= no_block_until and randf() < GuardRules.block_chance(skill, _hurt(), shield_model != null):
			var lead := float(coming.left)
			var parries := is_cunning() and randf() < GuardRules.parry_odds(parry_skill, shield_def())
			block_at = now() + (maxf(react, lead - randf_range(0.03, 0.15)) if parries else react)
		elif randf() < GuardRules.step_back_chance(skill, _hurt()):
			_step_back(fwd)
	if is_cunning() and p.guard_up and now() - p.guard_since > 0.9 and dist < 1.8 and not shoved_guard:
		shoved_guard = true
		if randf() < 0.6:
			say("Shove")
			velocity += fwd * 1.5
			Fx.sound(self, "thud", global_position + fwd + Vector3.UP, -2.0)
			p.take_shove(self, fwd)
			return true
	if not p.guard_up:
		shoved_guard = false
	return false


## His next short intention between blows (Footwork).
func _pick_footwork() -> void:
	var f := Footwork.pick(_dice)
	step_intent = f.intent
	if f.turn:
		circle_dir = -circle_dir
	if float(f.pace) >= 0.0:
		step_pace = float(f.pace)
	circle_flip = now() + float(f.beat)


## Where his part in the fight takes him this frame (in SPEED): pressing, flanking, holding off,
## walking in with his line, harrying; a bandit faced by a raised guard, or anyone short of breath,
## gives ground; a cut leg makes him limp; he keeps clear of the men around him.
func _role_move(dist: float, fwd: Vector3, right: Vector3, flanked: bool, winded: bool, dt: float) -> Vector3:
	var move := Vector3.ZERO
	var reach := _fight_reach()
	if role != _role_was:
		_role_was = role
		push = clampf(dist, reach + 0.3, HOLD_FROM)
	if _comes_round():
		move = Vector3.ZERO if role == "wait" else _way_to(target.global_position) * (0.7 if role == "hold" else 1.0)
	elif role == "flank" and not flanked and dist < FLANK_FROM:
		move = _round_the_flank()
	elif role == "hold" and dist > reach + 0.4:
		push = maxf(reach + 0.3, push - HOLD_CLOSE * dt)
		move = _keep_at(push, dist, fwd, right)
	elif role == "wait":
		move = _keep_at(WAIT_AT, dist, fwd, right)
	elif role == "line":
		move = _hold_line(fwd).limit_length(LINE_PACE)   # a steady walk in, never a run
		if shield_model and state == "idle":
			raise_guard(dist > reach + 0.5)   # behind the shield until he is in reach
	elif role == "harry":
		move = _harry(dist, fwd, right)
	elif role == "break":
		move = _press(dist, fwd, right) * BREAK_PACE
	elif role == "captain" and line_guards > 0 and dist > reach + 0.6:
		move = _behind_the_line(fwd)
	else:
		move = _press(dist, fwd, right)
		if role == "captain":
			move = move.limit_length(1.0)   # a captain comes on at a walk, never a run
	if team.begins_with("bandits") and not boss_voice and target.guard_up and dist < reach + 1.9 and backoff_t <= 0.0 and randf() < dt * 1.4:
		backoff_t = randf_range(0.5, 1.1)
	if (backoff_t > 0.0 or winded) and dist < reach + 2.5:
		move = -fwd * 0.7
		if not _open_at(Vector2(global_position.x - fwd.x * 1.2, global_position.z - fwd.z * 1.2)):
			move = right * circle_dir * 0.6   # a wall at his back: round the side instead
	move *= pace * (body.pace_mult() if body else 1.0)
	for f in get_tree().get_nodes_in_group("fighters"):
		if f != self and f != target and not f.dead:
			var away: Vector3 = global_position - f.global_position
			away.y = 0.0
			if away.length() < 1.3:
				move += away.normalized() * (1.3 - away.length()) * 1.5
	return move


## Whether a wall or a table stands between him and his man, so that his part's own footwork (a
## distance kept, a step back, a drift to one side: all measured straight through whatever is
## there) would only walk him into it: he comes round by the way first (a waiting man stands). A
## flanker and a man of a line go to their own places, and find their own ways there.
func _comes_round() -> bool:
	if _target_clear or role == "flank" or role == "line":
		return false
	return not (role == "captain" and line_guards > 0)


## Whether it is his part to strike now: the one in front whenever he can; a flanker from your side
## or back; a holder once he has closed to reach; a waiting man not at all; a harrier once he has
## come round again. Any of them when you are busy with someone else, or he is the last of them.
func _may_strike(dist: float, flanked: bool) -> bool:
	var reach := _fight_reach()
	var busy := target.in_a_swing()
	var alone := get_tree().get_nodes_in_group("fighters").filter(func(f): return f != self and f.team == team and not f.dead).is_empty()
	match role:
		"wait":
			return alone
		"hold", "line":
			return dist <= Spacing.far(reach, false) or busy or alone   # at his post, near enough to step in (_into_reach)
		"captain":
			return dist <= reach + 0.5 or line_guards == 0 or alone
		"flank":
			return flanked or busy or alone
		"harry":
			return now() >= harry_until
	return true


## He commits to the blow he meant to strike (_plan_blow): a feint by his kind, and the tell: a shout, and for a heavy a flare along the weapon
## (Fx.heavy_glint). Its breath is paid as it falls (_attack_step), so a feint costs him nothing.
func _start_attack() -> void:
	raise_guard(false)   # a man swinging is open: his guard (a line's shield, held until you are in reach) comes down
	if _next_blow.is_empty():
		_plan_blow()
	atk_heavy = bool(_next_blow.heavy)
	if role == "harry":
		harry_until = now() + randf_range(HARRY_OFF_FOR.x, HARRY_OFF_FOR.y)   # one blow, then out and round
		circle_dir = -circle_dir
	atk_feint = atk_heavy and randf() < float(T.feint)   # a heavy drawn to bait your guard, turned into a light
	hold_left = randf_range(0.04, 0.09) if atk_heavy else 0.0   # the held beat at the top of a heavy
	if told_wide:
		hold_left = SwingTell.hang(atk_heavy, _swing_pace() * _tell())
	atk_landed = false
	atk_swooshed = false
	_tip_out = 0.0
	_set_state("attack")
	var anim := str(_next_blow.anim)
	_next_blow = {}
	_play(anim, 0.25, 1.0)
	var no_block := atk_heavy and randf() < unblockable_chance
	atk_unblockable = no_block
	voice("call" if no_block else ("taunt" if atk_heavy else "effort"), 4.0 if no_block else 0.0)
	if atk_heavy:
		_douse()
		glint = Fx.heavy_glint(sword, no_block)
	next_attack = now() + 99.0


# ------------------------------------------------------------------ his part in the fight
# As the browser version's squads (raid-ai.js, squad): the parts are dealt out each second (the
# bridge), and each part is its own way of fighting, not only a way of waiting a turn.
#   press  comes at you face to face
#   flank  goes wide round to your side or back, and strikes only from there (or when you are busy
#          with another, or he is the last)
#   hold   stands off and closes a pace at a time, and strikes only once he is in reach
#   wait   hangs back out of it until a part falls to him

## Whether he is at your side or back: behind the line of your shoulders.
func _on_flank() -> bool:
	if target == null:
		return false
	var to_me := global_position - target.global_position
	to_me.y = 0.0
	var face := target.facing()
	face.y = 0.0
	return to_me.length() > 0.01 and face.normalized().dot(to_me.normalized()) < -0.15


## Going wide round to your back (on his side of you), by the ways round walls.
func _round_the_flank() -> Vector3:
	var face := target.facing()
	face.y = 0.0
	var back := -face.normalized()
	var side := Vector3.UP.cross(back) * circle_dir
	var spot := target.global_position + (back * 0.8 + side * 0.6).normalized() * maxf(_fight_reach() + 1.2, FLANK_RING)
	var to := spot - global_position
	to.y = 0.0
	return _way_to(spot) * clampf(to.length() / 2.0, 0.4, 1.6)


## Standing off at a distance, drifting from side to side.
func _keep_at(range_m: float, dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	if now() > circle_flip:
		circle_flip = now() + randf_range(1.5, 3.5)
		circle_dir = -circle_dir
	if dist > range_m + 6.0:
		return _way_to(target.global_position) * 1.5
	var drift := right * circle_dir * 0.35
	if dist > range_m + 0.6:
		return _way_to(target.global_position) * 0.7 + drift
	if dist < range_m - 0.6:
		return -fwd * 0.6 + drift
	return drift


## In his place in the line (Formation): shoulder to shoulder with the others, walking in together
## to just outside his reach, then holding there. Never a run.
func _hold_line(fwd: Vector3) -> Vector3:
	var d := line_dir if line_dir != Vector3.ZERO else fwd
	var side := Vector3.UP.cross(d)
	var spot := target.global_position - d * (_fight_reach() + LINE_GAP) + side * line_slot * line_spacing
	return _walk_to(spot)


## A harrier: in quick for one blow, then out of reach and round to the other side, and in again.
func _harry(dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	if now() < harry_until:
		var out := -fwd if dist < _fight_reach() + HARRY_OUT else Vector3.ZERO
		return (out + right * circle_dir).limit_length(1.3)
	return _press(dist, fwd, right) * HARRY_PACE


## A captain: behind the middle of his line, until you come near him, or the line falls.
func _behind_the_line(fwd: Vector3) -> Vector3:
	var d := line_dir if line_dir != Vector3.ZERO else fwd
	return _walk_to(target.global_position - d * (_fight_reach() + LINE_GAP + CAPTAIN_BEHIND))


## Walking (never running) to a place, round walls; a place inside a wall becomes the nearest open
## ground.
func _walk_to(spot: Vector3) -> Vector3:
	var open := _open_near(Vector2(spot.x, spot.z))
	spot = Vector3(open.x, spot.y, open.y)
	var to := spot - global_position
	to.y = 0.0
	if to.length() < 0.25:
		return Vector3.ZERO
	return _way_to(spot) * clampf(to.length() * 0.8, 0.25, 1.0)


## Face to face: in from range round what is in the way, then the footwork at the edge of the
## reach of the blow he means to strike (Spacing). Waiting a turn to swing, he hangs back a little.
## A man who backs away from him he follows straight, with no footwork, until he has him.
func _press(dist: float, fwd: Vector3, right: Vector3) -> Vector3:
	var waiting := is_waiting()
	var reach := _fight_reach()
	var near := Spacing.near(reach, waiting)
	var far := Spacing.far(reach, waiting)
	if dist > far + 2.5:
		return _way_to(target.global_position) * 1.6
	if dist > far or not _target_clear:
		return _way_to(target.global_position)
	if dist < near - Spacing.TOO_NEAR:
		return -fwd * 0.8
	if not waiting and _away_speed(fwd) > Spacing.BACKING and dist > reach - Spacing.SPARE:
		return fwd * 1.6
	match step_intent:
		"drift":
			return (right * circle_dir + fwd * (0.25 if dist > near else 0.0)) * step_pace
		"in":
			return fwd * 0.8 * step_pace if dist > near - 0.2 else right * circle_dir * 0.4
		"out":
			return -fwd * 0.6 * step_pace
		"rush":
			return fwd * step_pace if dist > near - 0.3 else Vector3.ZERO
	return Vector3.ZERO


## How much of his life is gone, 0..1.
func _hurt() -> float:
	return clampf(1.0 - health / maxf(max_health, 1.0), 0.0, 1.0)


## Stepping back out of reach of a blow he sees coming: a quick hop back, then giving ground.
func _step_back(fwd: Vector3) -> void:
	velocity += -fwd * 4.0
	backoff_t = maxf(backoff_t, 0.5)


## Seen you, but not set on blood (standoff): he faces you, keeps his distance, drifts and warns
## you off. A wary man has had enough if you crowd him or will not go away; a timid one runs if
## you press him.
func _stand_off(dist: float, fwd: Vector3, right: Vector3, dt: float) -> void:
	warn_t += dt
	if standoff == 1 and (dist < crowd or (warn_t > OUTSTAYED and dist < WARN_NEAR)):
		provoked.emit(self)
		return
	if standoff == 2 and dist < TIMID_RUN and backoff_t <= 0.0:
		backoff_t = randf_range(5.0, 8.0)
		voice("fear")
	if randf() < dt * 0.3:
		voice("taunt", -3.0)
	if now() > circle_flip:
		circle_flip = now() + randf_range(1.5, 3.5)
		circle_dir = -circle_dir
	if backoff_t > 0.0:
		# running for it: face the way he runs
		var way := _way_to(global_position - fwd * 6.0)
		_face(way, dt, 8.0)
		_idle_move(way * SPEED * 1.4, dt)
		return
	var keep := WARY_KEEP if standoff == 1 else TIMID_KEEP
	var s := -0.75 if dist < keep - 1.0 else (0.5 if dist > keep + 2.5 else 0.0)
	_idle_move((right * circle_dir * 0.2 + fwd * s) * SPEED * pace, dt)


## His fastest, m/s: your run at his load, a touch under (Burden.top_speed), so a man who flees can
## be caught by one lighter than he is.
func top_speed() -> float:
	return Burden.top_speed(Player.RUN, pace, load_kg)


func _idle_move(v: Vector3, dt: float) -> void:
	var before := Vector3(velocity.x, 0, velocity.z)
	if state != "attack" and now() < _dodge_until:
		v = _dodge * maxf(v.length(), DODGE_PACE)   # stuck: a step to get clear of what holds him
	# weight has momentum, as yours does (Burden): a heavy man is slower to get going, to stop and
	# to turn, and cannot run as fast, so lighter men catch him up. A blow's step-through is quick
	# whatever he carries.
	var rate := Burden.accel(load_kg) if v.length() > before.length() else Burden.decel(load_kg)
	if state == "attack":
		rate = maxf(rate, 14.0)
	else:
		v = v.limit_length(top_speed())
	var wish := v
	var flat := before.move_toward(v, rate * dt)
	velocity.x = flat.x
	velocity.z = flat.z
	# lean into the movement: forward when setting off or rushing, back when braking, into the side-step
	if dt > 0.0 and not dead:
		var acc := global_transform.basis.inverse() * ((flat - before) / dt)
		var vel_local := global_transform.basis.inverse() * flat
		var want_pitch := clampf(acc.z * 0.02 + vel_local.z * 0.025, -0.14, 0.14)
		var want_roll := clampf(-acc.x * 0.015 - vel_local.x * 0.02, -0.1, 0.1)
		lean = lean.lerp(Vector2(want_pitch, want_roll), 1.0 - pow(0.004, dt))
		if model and state != "hurt":
			model.rotation.x = lean.x
			model.rotation.z = lean.y
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * dt
	move_and_slide()
	if state != "attack" and not dead:
		_watch_step(dt, Vector3.ZERO if _at_his_footwork() else wish)
	if state == "idle" and not dead:
		_locomotion()


## Whether he is in a fight, near his man with nothing between them: there he shuffles and is
## jostled by the men beside him, and is not to be taken for a man held fast.
func _at_his_footwork() -> bool:
	return engaged and _target_clear and target != null and is_instance_valid(target) and global_position.distance_to(target.global_position) < FOOTWORK_WITHIN


## Whether he is getting where he means to go (StuckWatch). Held fast, he finds his way afresh from
## where he really stands and steps to one side, then the other, then back and round
## (StuckWatch.way_out), until he is clear. Counted for the test runs.
func _watch_step(dt: float, going: Vector3) -> void:
	var before := watch.stretches
	var held := watch.feed(dt, going.length(), map_pos())
	tally.stretches += watch.stretches - before
	if not held:
		return
	tally.stuck += 1
	var was := route.corners.slice(0, 2)
	var was_goal := route.goal
	var against := _pressed_against()
	route.forget()
	var step := StuckWatch.step(StuckWatch.way_out(watch.in_a_row), Vector2(going.x, going.z))
	_dodge = Vector3(step.x, 0.0, step.y)
	_dodge_until = now() + StuckWatch.SIDESTEP_FOR
	if watch.in_a_row >= StuckWatch.GIVE_UP and reseat():
		watch.in_a_row = 0
	if trace:
		print("STUCK %.1f %s %s at (%.1f, %.1f) %d in a row, against %s, going to %s by %s" % [now(), display_name, role, global_position.x, global_position.z, watch.in_a_row, against, str(was_goal), str(was)])


## What he is pressed against, for the trace: "a man", or the piece of the world, or "nothing".
func _pressed_against() -> String:
	for i in get_slide_collision_count():
		var met := get_slide_collision(i)
		if absf(met.get_normal().y) > 0.7:
			continue
		var what := met.get_collider() as Node
		if what is Fighter:
			return "a man"
		return str(what.get_parent().name) if what else "something"
	return "nothing"


## A man who stands where no man can (in a wall he was set down in, or pushed into) is put on the
## open ground nearest him. True if he was moved.
func reseat() -> bool:
	if nav == null or nav.open_at(map_pos()):
		return false
	var open := nav.nearest_open(map_pos())
	if not nav.open_at(open):
		return false
	global_position = Vector3(open.x, global_position.y, open.y)
	velocity = Vector3.ZERO
	route.forget()
	return true


## The walk, back-step or strafe clip for how he is actually moving, at its pace.
func _locomotion() -> void:
	var local := global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	var spd := local.length()
	var want := idle_anim
	var clip_speed := 1.0
	if spd > 0.35:
		var fwd := -local.z
		var side := local.x
		if absf(fwd) >= absf(side):
			want = gait + (("run" if spd > 2.6 else "walk") if fwd > 0.0 else "back")
		else:
			want = gait + ("strafe_r" if side > 0.0 else "strafe_l")
		clip_speed = MoveBook.pace(want.trim_prefix("fm/"))
	if want != loco_anim:
		loco_anim = want
		_play(want, 0.22)
	if ap.speed_scale > 0.0:
		ap.speed_scale = clampf(spd / clip_speed, 0.6, 1.6) if want != idle_anim else 1.0


# ------------------------------------------------------------------ a puppet (co-op)
# On a guest's machine every enemy is a puppet of the host's man; on every machine another
# player's body is a puppet of that player (avatar_of). A puppet moves and plays what the wire says
# (RaidSync); a blow or a shove on it goes to where its mind is.

## A man's pose from the wire (PartyWire.POSE).
func take_pose(p: Dictionary) -> void:
	_net = p
	_net_t = now()
	health = float(p.get("hp", 1.0)) * max_health
	if avatar_of < 0:
		if body == null:
			body = Body.new()   # only to be seen (the HUD's figure): the host's man takes the blows
		body.take_shares(p.get("parts", []))
	var knows := str(p.get("pip", "unaware"))   # what the host's man knows: a blow on him unawares is a backstab here too
	engaged = knows != "unaware"
	awareness = 0.0 if knows == "unaware" else Senses.SURE


## A player's state from the wire (PartyWire.PLAYER), for that player's body.
func take_player(p: Dictionary) -> void:
	_net = p
	_net_t = now()
	if bool(p.guard) != guard_up:
		raise_guard(bool(p.guard))
	guard_since = now() - float(p.held)


## A puppet falls when its mind's body falls, wherever that is.
func puppet_dies() -> void:
	if not dead:
		_die(null)


func receive_blow(blow: Blow) -> String:
	if not puppet:
		return super(blow)
	if dead:
		return "miss"
	if puppet_struck.is_valid():
		puppet_struck.call(self, blow)
	return "block" if guard_up and not blow.unblockable else "hit"


func cleave_through(blow: Blow) -> void:
	if not puppet:
		super(blow)
	elif puppet_struck.is_valid() and not dead:
		puppet_struck.call(self, blow)


func take_shove(from: Fighter, dir: Vector3) -> String:
	if not puppet:
		return super(from, dir)
	if puppet_shoved.is_valid() and not dead:
		puppet_shoved.call(self, from, dir)
	return "staggered"


func is_crouched() -> bool:
	return avatar_of >= 0 and bool(_net.get("crouch", false))


func in_a_swing() -> bool:
	return avatar_of >= 0 and int(_net.get("phase", 0)) != 0


func swing_seen() -> Dictionary:
	if avatar_of >= 0 and int(_net.get("phase", 0)) == Player.Phase.CHARGE:
		return {"id": avatar_of * 1000000 + int(_net.swing), "held": float(_net.pt) + (now() - _net_t), "reach": float(_net.reach)}
	if avatar_of < 0 or int(_net.get("phase", 0)) != Player.Phase.WINDUP:
		return {}
	return {"id": avatar_of * 1000000 + int(_net.swing), "left": float(_net.windup) - float(_net.pt) - (now() - _net_t), "reach": float(_net.reach)}


func _puppet_step(dt: float) -> void:
	state_t += dt
	if dead:
		if not _corpse_to.is_empty():
			_lie_toward(1.0 - exp(-18.0 * dt))
		return
	if _net.is_empty():
		return
	var at := Vector3(float(_net.x), float(_net.y), float(_net.z))
	if avatar_of >= 0:
		at += Vector3(float(_net.vx), 0.0, float(_net.vz)) * minf(now() - _net_t, 0.2)   # where they will be by now
	var before := global_position
	global_position = at if before.distance_to(at) > 4.0 else before.lerp(at, 1.0 - exp(-14.0 * dt))
	rotation.y = lerp_angle(rotation.y, float(_net.yaw), 1.0 - exp(-14.0 * dt))
	velocity = (global_position - before) / maxf(dt, 0.001)
	if avatar_of >= 0:
		velocity = Vector3(float(_net.vx), 0.0, float(_net.vz))
		_avatar_pose(dt)
	else:
		_man_pose()
	_puppet_steps(dt)


## Footfalls by how fast the puppet goes (it never stands on the floor of its own accord).
func _puppet_steps(dt: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	if v < 0.6:
		_stride = 0.6
		return
	_stride += (STEP_CADENCE + STEP_CADENCE_PACE * v) * dt
	if _stride >= 1.0:
		_stride -= 1.0
		footfall(v)


## The clip the host's man plays, as far through it as he is; the bare state where he has no player.
func _man_pose() -> void:
	var clip := str(_net.clip)
	guard_up = bool(_net.g)
	if ap == null:
		state = clip
		return
	if clip == "" or not ap.has_animation(clip):
		return
	var sp := float(_net.sp)
	var anim := ap.get_animation(clip)
	var want := float(_net.t) + (now() - _net_t) * sp
	want = fposmod(want, maxf(anim.length, 0.01)) if anim.loop_mode != Animation.LOOP_NONE else minf(want, anim.length)
	if String(ap.current_animation) != clip:
		ap.play(clip, 0.15)
		ap.seek(want, true)
	elif absf(ap.current_animation_position - want) > 0.25:
		ap.seek(want, true)
	ap.speed_scale = sp


## A player's body: walking, running and side-stepping by how they move, their guard up, and a
## swing of their kind's own when they swing (the moves the enemy's men use).
func _avatar_pose(dt: float) -> void:
	if model:
		model.position.y = lerpf(model.position.y, -0.3 if is_crouched() else 0.0, 1.0 - exp(-10.0 * dt))
	var phase := int(_net.phase)
	if int(_net.swing) != _net_swing and phase >= 1:
		_net_swing = int(_net.swing)
		var pool: Array = T.heavy if bool(_net.heavy) and not (T.heavy as Array).is_empty() else T.light
		if not pool.is_empty():
			_set_state("attack")
			_play(str(pool[0]), 0.12, 1.3)
			loco_anim = ""
			return
	if state == "attack":
		if _move_playing().is_empty() or _move_done() >= 0.92 or (phase == 0 and state_t > 0.4):
			_set_state("idle")
		else:
			return
	if guard_up:
		var guard := _guard_anim()
		if loco_anim != guard:
			loco_anim = guard
			_play(guard, 0.12)
		return
	_locomotion()


# ------------------------------------------------------------------ a fallen body, the same everywhere (co-op)
# The host's ragdoll is the one that counts: the host sends where its bones are while it falls and
# once it lies still (RaidSync), and a guest's puppet lies the same way.

## Where his fallen body lies, bone by bone: the skeleton's place in the world (12 numbers), then
## each ragdoll bone (RAG) in the skeleton's space as a position and a turn (7 each).
func corpse_pose() -> Array:
	if skel == null:
		return []
	var t := skel.global_transform
	var out: Array = [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
		t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
	for r in RAG:
		var bi := skel.find_bone(r[0])
		var bone := skel.get_bone_global_pose(bi) if bi >= 0 else Transform3D()
		var q := bone.basis.get_rotation_quaternion()
		out.append_array([bone.origin.x, bone.origin.y, bone.origin.z, q.x, q.y, q.z, q.w])
	return out


## The host's fallen body (corpse_pose): this puppet's lies the same way, eased there as it falls,
## or at once (snap) for a body that lay there before you came.
func take_corpse(pose: Array, snap := false) -> void:
	if skel == null or pose.size() < 12 + RAG.size() * 7:
		return
	if not dead:
		_die(null)   # the body can be heard of before the death itself
	_corpse_told = true
	if ap:
		ap.active = false
	for c in skel.get_children():
		if c is SkeletonModifier3D:
			(c as SkeletonModifier3D).active = false   # a dead man's hands let go of his weapon
	_corpse_skel = Transform3D(Basis(Vector3(pose[0], pose[1], pose[2]), Vector3(pose[3], pose[4], pose[5]), Vector3(pose[6], pose[7], pose[8])),
		Vector3(pose[9], pose[10], pose[11]))
	for i in RAG.size():
		var bi := skel.find_bone(RAG[i][0])
		if bi < 0:
			continue
		var k := 12 + i * 7
		var q := Quaternion(float(pose[k + 3]), float(pose[k + 4]), float(pose[k + 5]), float(pose[k + 6]))
		_corpse_to[bi] = Transform3D(Basis(q.normalized() if q.length() > 0.001 else Quaternion.IDENTITY), Vector3(pose[k], pose[k + 1], pose[k + 2]))
	if snap:
		_lie_toward(1.0)


## A body that lay there before you came (a guest dropping in): it lies as it fell, quietly.
func lie_as(pose: Array) -> void:
	dead = true
	health = 0.0
	guard_up = false
	collision_layer = 0
	collision_mask = LAYER_WORLD
	_set_state("dead")
	_corpse_told = true
	take_corpse(pose, true)


## Moves the body this share of the way to where the host's lies (1: all the way). Bones go in RAG
## order, each after the bone it hangs from.
func _lie_toward(w: float) -> void:
	skel.global_transform = skel.global_transform.interpolate_with(_corpse_skel, w)
	for bi in _corpse_to:
		skel.set_bone_global_pose(bi, skel.get_bone_global_pose(bi).interpolate_with(_corpse_to[bi], w))
