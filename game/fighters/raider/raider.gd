class_name Raider
extends Fighter
## A melee enemy: keeps to the edge of reach, circles, picks a moment, reads your wind-ups to
## guard or parry, shoves you if you hide behind your guard. Every move he makes is one of
## MoveBook's ("fm/" clips); attacks are played with a slowed, readable wind-up.
##
## This file is the man himself: his kind and rank, his orders, how blows and shoves move him, and
## one frame of his life. His parts do the rest: what he notices (RaiderSenses), finding his way
## (RaiderWays), his blows (RaiderBlows), his guard (RaiderDefence), his part in the fight
## (RaiderRoles), his body and clothes (RaiderOutfit), and in co-op his puppet (RaiderPuppet) and
## his corpse (RaiderCorpse).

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

# knocked down
const FALL_TIME := 0.83
const LIE_TIME := 0.6
const RISE_PACE := 1.3
const RISE_TIME := MoveBook.RISE / RISE_PACE

# struck
const BREAKS_BELOW := 0.2      # fodder this hurt may break and run...
const BREAKS := 0.2            # ...this often
const FLINCH := {true: 0.22, false: 0.12}   # how far a light blow rocks him, to the head or chest and elsewhere
const FLINCH_BACK := 1.2       # m/s it knocks him back
const HURT_FOR := 0.7          # seconds at most a staggering blow holds him
const NEXT_AFTER_HURT := Vector2(0.6, 1.2)
const FLEES_FOR := 6.0         # seconds a broken man runs before he is gone
const ENGAGES_IN := Vector2(0.3, 0.8)   # seconds before his first blow once set on
const BOSS_POISE := {"boss": 1.5, "captain": 1.5, "lieutenant": 1.0}
const BOSS_BREATH := {"boss": 2.0, "captain": 2.0, "lieutenant": 1.4}
const BOSS_HARM := {"boss": Vector2(1.2, 1.25), "captain": Vector2(1.2, 1.25)}   # light, heavy

# the fight
const LINE_SPACING := 1.5      # metres between men in a line (Formation)
const WINDED_BELOW := 0.22     # of his breath, he is winded
const FOOTWORK_WITHIN := 4.5   # this near you he is at his footwork, at a fighting pace (Burden.fight_speed); further off he may run
const LOOK_AT_HIS_MAN := 0.25  # seconds between looks at whether anything stands between him and his man
const FACE_TURN := 9.0         # rad/s he turns to face his man
const WINDUP_TURN := 2.5       # and while he winds up
const RECOVER_BACKS := 0.25    # m/s he drifts back while he recovers
const SWING_ACCEL := 14.0      # m/s² at least a blow's step-through gathers, whatever he carries
const ORDER_THERE := 0.6       # metres from his order's place, he is there
const NOTICE_BEHIND := -0.2    # in the arena he notices someone this far round behind him...
const NOTICE_CLOSE := 0.35     # ...or anywhere within this share of his notice range

## Only a few swing at a man at once; the rest circle and wait their turn (horde etiquette).
static var tokens: Array = []
## One blade at a time: fights are a back-and-forth, not a mob. A rushing party (the director's
## "rush" tactic) raises it to two.
static var max_attackers := 1
## Set by a raid: the grid (walls he cannot see through or walk through), the light, the clock.
static var layout: TileLayout = null
## And where a man can stand in it, for finding his way (NavGrid): null where there are no walls.
static var nav: NavGrid = null
static var dusk := 0.0
static var night := 1.0        # how far night has fallen, 0 (dusk) to 1 (RaidState.sky): the raid sets it; dark anywhere else
static var raid_time := 999.0
## Counted for the test runs (--trace): stretches men meant to walk and those they stood stuck
## through (StuckWatch), blows swung, those that came to someone and those checked unswung, and
## the microseconds spent on every man's frame (mind_us) and of that on finding ways (way_us).
static var tally := {"stretches": 0, "stuck": 0, "blows": 0, "landed": 0, "checked": 0, "mind_us": 0, "way_us": 0}
## A blow or a shove that reaches a puppet goes to wherever his mind is (RaidSync):
## (puppet, blow) and (puppet, by, dir).
static var puppet_struck := Callable()
static var puppet_shoved := Callable()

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
var side := ""                 # whose man he is (FactionDb): his side's livery and clothes (WornDb)

# his body
var model: Node3D
var skel: Skeleton3D
var torch_arm: TorchArm        # the torch he carries and the arm that holds it up, if he carries one
var ap: AnimationPlayer
var sword: Sword
var sweep: BladeSweep
var shield_model: ShieldModel
var glint: OmniLight3D
var told_wide := false         # his weapon is held in both hands: its blows are gathered, hung and let fall (SwingTell)
var moves: Dictionary = FORGED.sword   # the set he fights with
var gait := "fm/sword_"        # what his set's gaits are called: + "walk", "run", "back", "strafe_l", "strafe_r"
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
var block_at := -1.0
var block_until := 0.0
var no_block_until := 0.0      # after being baited by a feint
var hitstop_until := 0.0
var backoff_t := 0.0           # giving ground: after a swing, from a raised guard, short of breath
var target_clear := true       # nothing stands between him and his man (looked at a few times a second)
var _target_look := 0.0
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

# his part in the fight (RaiderRoles)
var role := "press"            # "press", "flank", "hold", "wait", "line", "harry", "break" or "captain"
var push := RaiderRoles.HOLD_FROM   # a holding man's distance, closing
var line_dir := Vector3.ZERO   # the way his line faces (Formation)
var line_slot := 0.0           # his place along it, in men from the middle
var line_spacing := LINE_SPACING   # metres between him and the next man (the Order stands closer)
var line_guards := 0           # a captain: how many still stand in his line
var harry_until := 0.0         # a harrier falling back after his blow, until then

# what he notices (RaiderSenses)
var awareness := 0.0
var sees_target := false
var party_sees := false        # one of his party who fights the same foe sees him (Senses.party_knows)
var last_seen := Vector3.ZERO
var lost_t := 0.0
var looking := false
var search_left := 0

# co-op (RaidSync): a man whose mind is on another machine
var puppet := false            # moved and posed from the wire, with no mind of his own here
var net_id := 0
var avatar_of := -1            # a player's body: that party member (whose swings are read as yours)
var fell := false              # dead, and past his last stagger: falling, or lying where he fell
var corpse_from_wire := false  # a guest's puppet: his body falls as the host's did (corpse_pose), not by its own physics

# his parts
var senses := RaiderSenses.new(self)
var ways := RaiderWays.new(self)
var blows := RaiderBlows.new(self)
var defence := RaiderDefence.new(self)
var roles := RaiderRoles.new(self)
var outfit := RaiderOutfit.new(self)
var puppetry := RaiderPuppet.new(self)
var corpse := RaiderCorpse.new(self)


# ------------------------------------------------------------------ whose turn to swing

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


# ------------------------------------------------------------------ the director's orders

## He joins the fight. Whoever set him on it has shown him where you are, so he makes for you,
## not for the last place he himself saw you (which may be nowhere near, or nowhere at all).
func engage() -> void:
	if engaged or dead:
		return
	engaged = true
	_treating = {}   # whatever he was binding waits
	if state == "treat":
		set_state("idle")
	looking = false
	lost_t = 0.0
	if target and is_instance_valid(target) and target.is_inside_tree():
		last_seen = target.global_position
	next_attack = now() + randf_range(ENGAGES_IN.x, ENGAGES_IN.y)
	noticed.emit(self)


func disengage() -> void:
	if dead or not engaged:
		return
	if state == "attack":   # called off in the middle of a blow: the blow is dropped, not left hanging for when he is set on again
		blows.drop()
		set_state("idle")
	engaged = false
	party_sees = false
	standoff = 0
	release_token(self)


## Walk toward the director's order. In a raid he watches as he goes (RaiderSenses): what he half
## sees or hears he goes to look at, and once he is sure of you he commits. In the arena he notices
## anyone in front of him and within notice_range, or anywhere close.
func _follow_order(dt: float) -> void:
	if layout:
		senses.sense(dt)
		if engaged:
			return
		if looking:
			senses.look_about(dt)
			return
	var v := Vector3.ZERO
	if has_order:
		var to := order_pos - global_position
		to.y = 0.0
		if to.length() > ORDER_THERE:
			var way := ways.toward(order_pos)
			v = way * order_speed
			if way != Vector3.ZERO:
				turn_to(way, dt, 5.0)
	walk(v, dt)
	if layout:
		senses.glance(dt, v == Vector3.ZERO)
	if layout or target == null or target.dead or notice_range <= 0.0:
		return
	var to_t := target.global_position - global_position
	var d := to_t.length()
	var ahead := (-global_transform.basis.z).dot(to_t / maxf(d, 0.01))
	if d < notice_range and (ahead > NOTICE_BEHIND or d < notice_range * NOTICE_CLOSE):
		engage()


## Something half seen or heard: he goes to look (RaiderSenses.come_to_look).
func come_to_look(at: Vector3, aware := 0.35, cry := "huh", search := 0) -> void:
	senses.come_to_look(at, aware, cry, search)


## Whether no wall stands between him and a place.
func sees_point(p: Vector3) -> bool:
	return senses.sees_point(p)


static func hear_step(tree: SceneTree, at: Vector3, reach: float) -> void:
	RaiderSenses.hear_step(tree, at, reach)


static func hear(tree: SceneTree, at: Vector3, reach := RaiderSenses.NOISE_REACH) -> void:
	RaiderSenses.hear(tree, at, reach)


static func _open_near(p: Vector2) -> Vector2:
	return RaiderWays.open_near(p)


func _on_flank() -> bool:
	return roles.on_flank()


func reseat() -> bool:
	return ways.reseat()


# ------------------------------------------------------------------ who he is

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
	outfit.build(float(T.get("scale", 1.0)))
	outfit.arm(kit_weapon_model())
	outfit.add_hit_zones()
	idle_anim = T.idle
	play(idle_anim, 0.0)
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


## His numbers: his kind's (TYPES, FactionDb.UNITS), then what his kit makes of them: its weight,
## the weapon he really carries, his armour and helm.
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


## The weapon he really carries (his kit) against his kind's usual one: it lengthens or shortens
## his reach, makes his blows harder or lighter, and quicker or slower to swing (UnitKits.fit).
func _take_up(w: Dictionary) -> void:
	var usual := UnitKits.main_weapon(kind)
	if usual == "" or w.is_empty():
		return
	var fit := UnitKits.fit(ItemDb.def(usual), w)
	T["reach"] = float(T.reach) * fit.reach
	T["atk_pace"] = float(T.atk_pace) * fit.pace
	dmg_light *= fit.harm
	dmg_heavy *= fit.harm


## The weapon in his hand: his kind's, or the one his kit gives him (its own model, else its rig's).
func kit_weapon_model() -> String:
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
	var weapon := kit_weapon_model()
	var set_name := forged_set(weapon, shield_item() != null)
	moves = FORGED[set_name]
	gait = "fm/%s_" % moves.get("gait", set_name)
	told_wide = SwingTell.tells(set_name)
	T["idle"] = moves.idle
	T["guard"] = moves.guard
	T["light"] = [THRUSTS_ONLY[weapon]] if THRUSTS_ONLY.has(weapon) else moves.light
	T["heavy"] = moves.heavy


## A gang's boss or a lieutenant (WarbandBridge): harder to stop and to wear down. A boss shrugs
## off light blows, has twice the breath and strikes harder. How well either fights is his rank's
## (set_rank).
func harden(rank: String) -> void:
	if BOSS_POISE.has(rank):
		poise = maxf(poise, float(BOSS_POISE[rank]))
		max_stamina *= float(BOSS_BREATH[rank])
	if BOSS_HARM.has(rank):
		dmg_light *= (BOSS_HARM[rank] as Vector2).x
		dmg_heavy *= (BOSS_HARM[rank] as Vector2).y
	stamina = max_stamina


func weapon_model() -> String:
	return sword.kind if sword else ""


func dress_as(gang_mark: String, colour: Color, with_sash := true) -> void:
	outfit.dress_as(gang_mark, colour, with_sash)


func strip_to(gear: Dictionary) -> void:
	outfit.strip_to(gear)


func free_hand() -> bool:
	return outfit.free_hand()


func carry_torch() -> void:
	outfit.carry_torch()


func weapon_weight() -> float:
	return float(T.get("weight", 1.0))


func weapon_kg() -> float:
	return float(weapon_def.get("weight", super()))


func carried_kg() -> float:
	return load_kg


func guard_factor() -> float:
	return ShieldRules.guard_of(float(weapon_def.get("guard", 1.0)), shield_def())


func parries_free() -> bool:
	return bool(weapon_def.get("parry_free", false))


func shield_item() -> Item:
	if T.get("weapon", "") in TWO_HANDED:
		return null
	return Loadout.shield_with(kit.get("shield"), kit.get("weapon"))


## A man whose side lets you be: his blows pass through you, as yours through him.
func spares(other: Fighter) -> bool:
	return super(other) or (friendly and other.is_player_side())


## How much of his life is gone, 0..1.
func hurt() -> float:
	return clampf(1.0 - health / maxf(max_health, 1.0), 0.0, 1.0)


# ------------------------------------------------------------------ his moves

func play(anim: String, blend := 0.15, speed := 1.0) -> void:
	if not ap.has_animation(anim):
		return
	ap.play(anim, blend, speed)
	anim_len = ap.get_animation(anim).length / max(speed, 0.01)


func set_state(s: String) -> void:
	state = s
	state_t = 0.0
	if s != "attack":
		douse()


## Back to his stance, the blend this long.
func back_to_idle(blend: float) -> void:
	set_state("idle")
	play(idle_anim, blend)
	loco_anim = idle_anim


## The flare of a heavy blow goes out: the blow has fallen, or was never struck.
func douse() -> void:
	if is_instance_valid(glint):
		glint.queue_free()
	glint = null


## The sword-and-shield guard with a shield on his arm, his own kind's without.
func guard_anim() -> String:
	return str(moves.shield_guard if shield_model else moves.guard)


## The clip of a blow taken: where it landed.
func _hit_anim(zone := "") -> String:
	return str(moves.hit_head if zone == "head" else moves.hit)


# ------------------------------------------------------------------ struck

## Freeze for a beat when a blade bites, then carry on.
func hitstop(t: float) -> void:
	hitstop_until = now() + t
	ap.speed_scale = 0.0
	get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(ap) and state != "attack": ap.speed_scale = 1.0)


## Committed to a big hit: a gold heavy shrugs off anything lighter than a heavy blow; a red
## (unblockable) one cannot be stopped at all.
func resists_stagger(power: float) -> bool:
	if state != "attack" or not blows.heavy:
		return false
	if blows.unblockable:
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
	if T.pool == "fodder" and health < max_health * BREAKS_BELOW and randf() < BREAKS:
		flee()
		return
	# poise: the blow staggers (and interrupts) only if it is strong enough for this enemy.
	# Fodder (poise 0) is knocked out of any swing; elites shrug off light blows and keep coming.
	if last_hit_power >= poise and (heavy or poise <= 0.0):
		blows.drop()
		set_state("hurt")
		play(_hit_anim(zone), 0.08, 1.3)
		next_attack = now() + randf_range(NEXT_AFTER_HURT.x, NEXT_AFTER_HURT.y)
		return
	_flinch(zone)


## A light blow: he flinches without losing the thread (an attack in progress keeps going).
func _flinch(zone: String) -> void:
	var tip := float(FLINCH[zone in ["head", "chest"]]) / (1.0 + poise)
	var tw := create_tween()
	tw.tween_property(model, "rotation:x", -tip, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	velocity += -facing() * FLINCH_BACK
	if state != "attack":
		next_attack = maxf(next_attack, now() + 0.4)


func flee() -> void:
	if dead or state == "flee":
		return
	blows.drop()
	say("Breaks and runs")
	set_state("flee")
	team = "fled"          # out of the fight: no longer counted, no longer struck at
	remove_from_group("fighters")
	loco_anim = ""


func on_staggered(_t: float) -> void:
	if state == "down":
		return
	blows.drop()
	set_state("hurt")
	play(_hit_anim(), 0.08, 1.2)


func on_shield_split() -> void:
	kit.erase("shield")
	if shield_model:
		shield_model.queue_free()
		shield_model = null
	say("Shield splits")


func on_stumble(t: float, push_by: Vector3) -> void:
	# rocked back on the guard: shoved, leaning back, and no swing until the feet are under him
	velocity += push_by
	next_attack = maxf(next_attack, now() + t + 0.15)
	if model and state != "hurt":
		var tw := create_tween()
		tw.tween_property(model, "rotation:x", 0.16 * minf(t / 0.3, 1.5), 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(model, "rotation:x", 0.0, t + 0.1).set_ease(Tween.EASE_IN_OUT)


func on_death(killer: Fighter) -> void:
	blows.drop()
	set_state("dead")
	collision_layer = 0
	collision_mask = LAYER_WORLD
	voice("death")
	play(_hit_anim(), 0.06, 1.0)   # a stagger on the killing blow, then the body goes slack
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))
	await get_tree().create_timer(0.22).timeout
	if not is_instance_valid(self) or corpse.told:
		return
	if corpse_from_wire:
		await get_tree().create_timer(0.8).timeout   # the host's body is on its way; only if it is lost does he fall here
		if not is_instance_valid(self) or corpse.told:
			return
	_fall((global_position - killer.global_position).normalized() if killer and is_instance_valid(killer) else -facing())


## He falls where he stands and lies as he fell: on his back when the blow came from in front of
## him, on his face when it came from behind (MoveBook.FALLS). A fall made beforehand, like every
## other move: a body left to physics flailed.
func _fall(from: Vector3) -> void:
	fell = true
	play(gait + ("fall_back" if from.dot(facing()) < 0.0 else "fall_front"), 0.12, 1.0)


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
	blows.drop()
	raise_guard(false)
	block_at = -1.0
	say("Knocked down")
	voice("oof")
	set_state("down")
	_rising = false
	stagger_t = FALL_TIME + LIE_TIME + RISE_TIME
	velocity += dir * float(ShoveRules.SHOVE_SPEED.down)
	play(gait + "fall_back", 0.06, 1.0)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))


## Down: falling, lying, then getting up; back on his feet he is himself again.
func _lie(dt: float) -> void:
	walk(Vector3.ZERO, dt)
	if not _rising and state_t >= FALL_TIME + LIE_TIME:
		_rising = true
		play(gait + "rise", 0.15, 1.0)
		ap.speed_scale = RISE_PACE
	if state_t >= FALL_TIME + LIE_TIME + RISE_TIME:
		ap.speed_scale = 1.0
		back_to_idle(0.2)
		next_attack = maxf(next_attack, now() + 0.4)


# ------------------------------------------------------------------ one frame of him

func _physics_process(dt: float) -> void:
	var began := Time.get_ticks_usec()
	_live(dt)
	tally.mind_us += Time.get_ticks_usec() - began


## One frame of him: a puppet is moved from the wire; a man of his own mind notices, thinks,
## walks and fights.
func _live(dt: float) -> void:
	if puppet:
		puppetry.step(dt)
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
		walk(Vector3.ZERO, dt)
		return
	if layout and state != "flee":
		senses.sense(dt)
		if not sees_target and not party_sees and not state in ["attack", "hurt", "down"]:
			senses.hunt_lost(dt)
			play_gait()
			return
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var fwd := to.normalized()
	_face_target(fwd, dt)
	if _in_a_state_of_his_own(dist, fwd, dt):
		return
	_fight(dist, fwd, dt)


## Down, swinging, staggered, recovering, broken or behind his guard: each takes the frame.
func _in_a_state_of_his_own(dist: float, fwd: Vector3, dt: float) -> bool:
	match state:
		"down":
			_lie(dt)
		"attack":
			blows.step(dist, fwd, dt)
		"hurt":
			if state_t >= min(anim_len, HURT_FOR) and stagger_t <= 0.0:
				set_state("idle")
				play(idle_anim, 0.2)
			walk(Vector3.ZERO, dt)
		"recover":
			if state_t >= RaiderBlows.RECOVER_TIME:
				set_state("idle")
			walk(-fwd * RECOVER_BACKS, dt)
		"flee":
			_run_for_it(fwd, dt)
		"guard":
			defence.hold_guard(fwd, dt)
		_:
			return false
	return true


## Broken: he runs for the trees, out of the fight, and is gone.
func _run_for_it(fwd: Vector3, dt: float) -> void:
	raise_guard(false)
	walk(-fwd * SPEED * 1.2, dt)
	play_gait()
	if state_t > FLEES_FOR:
		died.emit(self)
		queue_free()


## Face to face with his man: warning him off, answering his swing, raising a guard he meant to,
## or moving by his part in the fight and, when it is his turn and the blow will land, striking.
func _fight(dist: float, fwd: Vector3, dt: float) -> void:
	var right := Vector3.UP.cross(fwd)
	if standoff > 0 and target.is_player_side():
		roles.stand_off(dist, fwd, right, dt)
		return
	if target.is_player_side() and defence.read_your_swing(target, dist, fwd):
		return
	if block_at > 0.0 and now() >= block_at:
		_raise_his_guard()
		return
	if now() > circle_flip:
		_pick_footwork()
	var flanked := roles.on_flank()
	var winded := stamina < max_stamina * WINDED_BELOW
	var away := away_speed(fwd)
	_look_at_his_man()
	var opening := target.stagger_t > 0.0 or (bool(rank_n.punish) and target.in_a_swing() and target.swing_seen().is_empty())
	var giving_ground := (backoff_t > 0.0 or winded) and not opening
	var will_land := target_clear and Spacing.commits(dist, blows.next_reach(), away, blows.next_tell_time(), top_speed())
	var my_turn := roles.may_strike(dist, flanked) and not giving_ground and (now() >= next_attack or opening)
	var step := roles.move(dist, fwd, right, flanked, winded, dt) * SPEED
	if my_turn and not will_land and target_clear and Raider._holders(target) < attacker_limit():
		step = _into_reach(fwd)   # his turn, and his weapon will not reach from where he stands
	if dist < FOOTWORK_WITHIN:
		step = step.limit_length(Spacing.chase_speed(away, Burden.fight_speed(Player.WALK, pace, load_kg), top_speed()))
	walk(step, dt)
	if my_turn and will_land and blows.affordable() and Raider.take_token(self):
		blows.start()


## The guard he meant to raise (RaiderDefence) comes up now.
func _raise_his_guard() -> void:
	block_at = -1.0
	raise_guard(true)
	block_until = now() + randf_range(RaiderDefence.BLOCK_FOR.x, RaiderDefence.BLOCK_FOR.y)
	set_state("guard")
	play(guard_anim(), 0.1, 1.0)


## His turn to strike and his man out of his own weapon's reach (a short axe in a line spaced for
## longer ones, a place in the fight kept just too far off): whatever his part, he steps in until
## the blow he means will land (Spacing.commits).
func _into_reach(fwd: Vector3) -> Vector3:
	return fwd * SPEED * pace * (body.pace_mult() if body else 1.0)


## His next short intention between blows (Footwork).
func _pick_footwork() -> void:
	var f := Footwork.pick(_dice)
	step_intent = f.intent
	if f.turn:
		circle_dir = -circle_dir
	if float(f.pace) >= 0.0:
		step_pace = float(f.pace)
	circle_flip = now() + float(f.beat)


## Out of the fight, he sees to himself (FieldKit): stands, binds a bleed or salves a hurt for as
## long as it takes (ItemUse.seconds), watching all the while. True while he is at it. Set on
## again, or struck, he leaves it half done (engage, on_hurt).
func _dress_wounds(dt: float) -> bool:
	if body == null:
		return false
	if _treating.is_empty():
		var it := FieldKit.pick(meds, body)
		if it == null:
			return false
		_treating = {"item": it, "left": ItemUse.seconds(it)}
		raise_guard(false)
		set_state("treat")
		play(idle_anim, 0.25)
		loco_anim = idle_anim
		Fx.sound(self, "cloth", global_position + Vector3.UP, -4.0)
		say("Binds his wounds")
	if layout:
		senses.sense(dt)
		if engaged:
			return false
	walk(Vector3.ZERO, dt)
	_treating.left = float(_treating.left) - dt
	if float(_treating.left) <= 0.0:
		var it: Item = _treating.item
		if ItemUse.use(it, null, body).used_up:
			meds.erase(it)
		sync_health()
		_treating = {}
		set_state("idle")
	return true


## How fast his man is going from him, m/s (coming at him: less than nothing).
func away_speed(fwd: Vector3) -> float:
	return target.velocity.dot(fwd)


## Whether anything stands between him and his man (a table, a wall's end): looked at a few times
## a second. With something in the way he goes round it, and does not swing across it.
func _look_at_his_man() -> void:
	if nav == null or now() < _target_look:
		return
	_target_look = now() + LOOK_AT_HIS_MAN + ways.route.stagger * 0.2
	var his := target.map_pos()
	target_clear = nav.clear(map_pos(), his) or not nav.open_at(his)


## Faces the target: slowly during a wind-up and while the weapon hangs at its top, not at all once
## the blow is falling, so a sideways dodge takes you out of its arc (as in Vermintide); not at all
## lying where he fell.
func _face_target(fwd: Vector3, dt: float) -> void:
	var rate := FACE_TURN
	if state == "down":
		rate = 0.0
	elif state == "attack":
		rate = 0.0 if blows.falling() else WINDUP_TURN
	turn_to(fwd, dt, rate)


func turn_to(dir: Vector3, dt: float, rate: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * dt))


# ------------------------------------------------------------------ moving his body

## His fastest, m/s: your run at his load, a touch under (Burden.top_speed), so a man who flees can
## be caught by one lighter than he is.
func top_speed() -> float:
	return Burden.top_speed(Player.RUN, pace, load_kg)


## Moves him toward the velocity he wants this frame. Weight has momentum, as yours does (Burden):
## a heavy man is slower to get going, to stop and to turn, and cannot run as fast, so lighter men
## catch him up. A blow's step-through is quick whatever he carries.
func walk(v: Vector3, dt: float) -> void:
	var before := Vector3(velocity.x, 0, velocity.z)
	v = ways.step_for(v)
	var rate := Burden.accel(load_kg) if v.length() > before.length() else Burden.decel(load_kg)
	if state == "attack":
		rate = maxf(rate, SWING_ACCEL)
	else:
		v = v.limit_length(top_speed())
	var wish := v
	var flat := before.move_toward(v, rate * dt)
	velocity.x = flat.x
	velocity.z = flat.z
	_lean_into(before, flat, dt)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * dt
	move_and_slide()
	if state != "attack" and not dead:
		ways.watch_step(dt, Vector3.ZERO if _at_his_footwork() else wish)
	if state == "idle" and not dead:
		play_gait()


## He leans into the movement: forward when setting off or rushing, back when braking, into the
## side-step.
func _lean_into(before: Vector3, flat: Vector3, dt: float) -> void:
	if dt <= 0.0 or dead:
		return
	var acc := global_transform.basis.inverse() * ((flat - before) / dt)
	var vel_local := global_transform.basis.inverse() * flat
	var want_pitch := clampf(acc.z * 0.02 + vel_local.z * 0.025, -0.14, 0.14)
	var want_roll := clampf(-acc.x * 0.015 - vel_local.x * 0.02, -0.1, 0.1)
	lean = lean.lerp(Vector2(want_pitch, want_roll), 1.0 - pow(0.004, dt))
	if model and state != "hurt":
		model.rotation.x = lean.x
		model.rotation.z = lean.y


## Whether he is in a fight, near his man with nothing between them: there he shuffles and is
## jostled by the men beside him, and is not to be taken for a man held fast.
func _at_his_footwork() -> bool:
	return engaged and target_clear and target != null and is_instance_valid(target) and global_position.distance_to(target.global_position) < FOOTWORK_WITHIN


## The walk, back-step or strafe clip for how he is actually moving, at its pace.
func play_gait() -> void:
	var local := global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)
	var spd := local.length()
	var want := idle_anim
	var clip_speed := 1.0
	if spd > 0.35:
		var fwd := -local.z
		var across := local.x
		if absf(fwd) >= absf(across):
			want = gait + (("run" if spd > 2.6 else "walk") if fwd > 0.0 else "back")
		else:
			want = gait + ("strafe_r" if across > 0.0 else "strafe_l")
		clip_speed = MoveBook.pace(want.trim_prefix("fm/"))
	if want != loco_anim:
		loco_anim = want
		play(want, 0.22)
	if ap.speed_scale > 0.0:
		ap.speed_scale = clampf(spd / clip_speed, 0.6, 1.6) if want != idle_anim else 1.0


# ------------------------------------------------------------------ co-op (RaiderPuppet, RaiderCorpse)

func take_pose(p: Dictionary) -> void:
	puppetry.take_pose(p)


func take_player(p: Dictionary) -> void:
	puppetry.take_player(p)


## A puppet falls when its mind's body falls, wherever that is.
func puppet_dies() -> void:
	if not dead:
		_die(null)


func corpse_pose() -> Array:
	return corpse.pose()


func take_corpse(pose: Array, snap := false) -> void:
	corpse.take(pose, snap)


func lie_as(pose: Array) -> void:
	corpse.lie_as(pose)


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
	return puppetry.is_crouched()


func in_a_swing() -> bool:
	return puppetry.in_a_swing()


func swing_seen() -> Dictionary:
	return puppetry.swing_seen()
