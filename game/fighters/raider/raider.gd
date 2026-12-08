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

# knocked down
const FALL_TIME := 0.83
const LIE_TIME := 0.6
const RISE_PACE := 1.3
const RISE_TIME := MoveKeys.RISE / RISE_PACE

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

# the fight
const LINE_SPACING := 1.5      # metres between men in a line (Formation)
const FOOTWORK_WITHIN := 4.5   # this near you he is at his footwork, at a fighting pace (Burden.fight_speed); further off he may run
const FACE_TURN := 9.0         # rad/s he turns to face his man
const WINDUP_TURN := 2.5       # and while he winds up
const RECOVER_BACKS := 0.25    # m/s he drifts back while he recovers
const SWING_ACCEL := 14.0      # m/s² at least a blow's step-through gathers, whatever he carries
const ORDER_THERE := 0.6       # metres from his order's place, he is there
const NOTICE_BEHIND := -0.2    # in the arena he notices someone this far round behind him...
const NOTICE_CLOSE := 0.35     # ...or anywhere within this share of his notice range
const FLOOR_SNAP := 0.1        # metres a step down that he is kept to the ground over (the engine's own)
const HELD_FOR_GOOD := 1 << 60 # a physics frame that never comes: until release (hold_all)
const AT_REST := 0.01          # m/s: slower than this on the ground, he is standing, and his body is not moved at all
const DEAD_SETTLES := 1.0      # seconds after he falls that his body is still set against the world; then it lies where it is

## Only a few swing at a man at once; the rest circle and wait their turn (horde etiquette).
static var tokens: Array = []
## One blade at a time: fights are a back-and-forth, not a mob. A rushing party (the director's
## "rush" tactic) raises it to two.
static var max_attackers := 1
## Set by a raid: the grid (walls he cannot see through or walk through), the light, the clock.
static var layout: TileLayout = null
## And where a man can stand in it, for finding his way (NavGrid): null where there are no walls.
static var nav: NavGrid = null
## And the lie of its land (Relief): flat where there is none.
static var land := Relief.new()
## The physics frame through which every man holds still (hold_a_frame): -1, none.
static var held_through := -1
## Where the players are, for sparing the men far from all of them (RaiderFar): the raid sets it each frame.
static var eyes := PackedVector3Array()
static var dusk := 0.0
static var night := 1.0        # how far night has fallen, 0 (dusk) to 1 (RaidState.sky): the raid sets it; dark anywhere else
static var raid_time := 999.0
## A blow or a shove that reaches a puppet goes to wherever his mind is (RaidSync):
## (puppet, blow) and (puppet, by, dir).
static var puppet_struck := Callable()
static var puppet_shoved := Callable()

@export var parry_skill := 0.3

# what he is
var kind := "raider"
var T: Dictionary = {}         # his kind's numbers (RaiderRoster.TYPES), as his kit changes them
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
# a gang leader's way (GangLeaders, Muster.lead):
var never_blocks := false      # he never raises a guard: he dodges or springs back instead
var dodge_share := -1.0        # the share of the blows he would guard that he dodges; -1: his rank's
var recover_mult := 1.0        # times how long he stands open after a swing
var swing_breath := 1.0        # times the breath his swings take
var finisher := false          # he goes first for a man reeling or down
var keeps_reach := false       # he keeps his foe at the end of his weapon and will not swing close in
var hooks := false             # his heavy on a guard drags it aside, landing it trips (the foe reels)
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
var moves: Dictionary = RaiderRoster.FORGED.sword   # the set he fights with
var gait := "fm/sword_"        # what his set's gaits are called: + "walk", "run", "back", "strafe_l", "strafe_r"
var idle_anim := "fm/sword_guard"
var loco_anim := ""
var anim_len := 1.0
var lean := Vector2.ZERO       # body lean from movement (pitch, roll)

# the fight
var target: Fighter
var state := RaiderState.IDLE
var state_t := 0.0
var next_attack := 1.5
var circle_dir := 1.0
var block_at := -1.0
var block_until := 0.0
var dodge_at := -1.0           # when the dodge he means comes (RaiderDefence), else -1
var dodge_ready_at := 0.0      # and when he may dodge again
var dodge_way := Vector3.ZERO  # which way it takes him
var backoff_t := 0.0           # giving ground: after a swing, from a raised guard, short of breath
var target_clear := true       # nothing stands between him and his man (looked at a few times a second)
var _rising := false

# the director's orders: in a raid it moves a party until one of them notices you (engaged =
# false); in the arena everyone starts engaged
var meds: Array[Item] = []     # what he carries to dress his wounds (FieldKit); left on his body
var friendly := false          # his side lets you be (Standing): he watches you but does not set on you unless struck
var home_ground := {}          # {"pos": Vector2, "radius"}: the only place he sets on you (the lord's men, their hall); {} anywhere
var keeps_to := {}             # {"pos": Vector2, "radius"}: the ground his party holds, which he leaves to look at nothing (RaidDirector.ground_kept); {} none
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
var role := CombatRole.PRESS
var push := RaiderRoles.HOLD_FROM   # a holding man's distance, closing
var line_dir := Vector3.ZERO   # the way his line faces (Formation)
var line_slot := 0.0           # his place along it, in men from the middle
var line_spacing := LINE_SPACING   # metres between him and the next man (the Order stands closer)
var line_guards := 0           # a captain: how many still stand in his line
var harry_until := 0.0         # a harrier falling back after his blow, until then
var parry_odds_bonus := 0.0    # his kind's surer parry (FactionDb "parry"): he parries whatever his rank
var parry_time := 0.0          # seconds his kind adds to his parry window (FactionDb "parry_time": the halqa)
var patience := 1.0            # times the pause before his next blow (FactionDb "patience")
var dodges := false            # he springs back after a light blow, and from blows, rather than block (the halqa)
var anchor: Raider = null      # the man his party keeps near (a knight: PartyFight), or null
var dueling := false           # a royal mamluk who has gone in to duel the best of the foe (PartyFight)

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
var medic := RaiderMedic.new(self)
var distance := RaiderFar.new(self)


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
	medic.stop()   # whatever he was binding waits
	if state == RaiderState.TREAT:
		set_state(RaiderState.IDLE)
	looking = false
	lost_t = 0.0
	if target and is_instance_valid(target) and target.is_inside_tree():
		last_seen = target.global_position
	next_attack = now() + dice.range_f(ENGAGES_IN.x, ENGAGES_IN.y)
	noticed.emit(self)


func disengage() -> void:
	if dead or not engaged:
		return
	if state == RaiderState.ATTACK:   # called off in the middle of a blow: the blow is dropped, not left hanging for when he is set on again
		blows.drop()
		set_state(RaiderState.IDLE)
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


func reseat() -> bool:
	return ways.reseat()


# ------------------------------------------------------------------ who he is

func _ready() -> void:
	if kit.is_empty() and not puppet and UnitKits.has(kind):
		kit = UnitKits.roll(kind, dice.fork("kit"))   # every man wears something, whatever made him
	_read_kind()
	set_rank(CombatRank.of(kind))
	pace = dice.range_f(0.9, 1.1) * float(T.pace)
	fighter_ready()
	grow_body()
	wounded.connect(_on_wounded)
	if not puppet:
		meds = FieldKit.roll(dice)
	_take_forged_moves()
	outfit.build(float(T.get("scale", 1.0)))
	outfit.arm(kit_weapon_model())
	outfit.add_hit_zones()
	idle_anim = T.idle
	play(idle_anim, Blend.AT_ONCE)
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
## his parries, shoves and feints (from 4), and his breath.
func set_rank(n: int) -> void:
	combat_rank = clampi(n, 1, CombatRank.MOST)
	rank_n = CombatRank.numbers(combat_rank)
	skill = float(rank_n.skill)
	heavy_chance = float(rank_n.heavy)
	unblockable_chance = float(rank_n.red)
	parry_skill = float(rank_n.parry)
	T["feint"] = float(rank_n.feint)
	max_stamina = CombatRank.breath(combat_rank, kind)
	stamina = max_stamina


## Whether he parries, shoves and feints (rank 4 and up).
func is_cunning() -> bool:
	return CombatRank.is_cunning(combat_rank)


## Seconds his kind adds to his parry window (a halqa's).
func parry_bonus() -> float:
	return parry_time


## A wound that changes how he fights.
func _on_wounded(part: String, what: String) -> void:
	if part.ends_with("_leg") and what in ["broken", "ruined"]:
		say("Limping")
	elif part.ends_with("_arm") and what in ["broken", "ruined"]:
		say("His arm hangs")


## His numbers: his kind's (TYPES, FactionDb.UNITS), then what his kit makes of them: its weight,
## the weapon he really carries, his armour and helm.
func _read_kind() -> void:
	T = (RaiderRoster.TYPES.get(kind, RaiderRoster.TYPES.raider) as Dictionary).duplicate()
	display_name = T.name
	armor = T.armor
	helmed = T.helmed
	poise = T.poise
	var unit: Dictionary = FactionDb.UNITS.get(kind, {})
	view = float(unit.get("view", view))
	load_kg = UnitKits.expected_load(kind)
	weapon_def = ItemDb.def(UnitKits.main_weapon(kind)) if UnitKits.main_weapon(kind) != "" else {}
	var edge := 1.0
	if not kit.is_empty():
		load_kg = UnitKits.weight_of(kit)
		if kit.has("weapon"):
			weapon_def = (kit.weapon as Item).def()
			edge = (kit.weapon as Item).condition
		if kit.has("body"):
			armor = str((kit.body as Item).def().get("armor", armor))
		helmed = kit.has("head") and int((kit.head as Item).def().get("cls", 0)) >= 2
	_take_up(weapon_def, edge)


## The weapon in his hand makes his blows, by the rule that makes yours (WeaponStats): how hard they
## land at its edge, how far they reach (to the near side of the man he strikes) and how quickly they
## come.
func _take_up(w: Dictionary, edge: float) -> void:
	dmg_light = WeaponStats.blow_harm(w, false, edge)
	dmg_heavy = WeaponStats.blow_harm(w, true, edge)
	T["reach"] = WeaponStats.reach(w) + BlowReach.BODY
	T["atk_pace"] = 1.0 / WeaponStats.pace(w)


## The weapon in his hand: his kind's, or the one his kit gives him (its own model, else its rig's).
func kit_weapon_model() -> String:
	if not kit.has("weapon"):
		return str(T.weapon)
	var rig: Dictionary = Weapons.ALL.get(str(weapon_def.get("rig", "")), {})
	return str(weapon_def.get("model", rig.get("model", T.weapon)))


## Every man fights with the moves made from scratch, in the set his weapon is held in.
func _take_forged_moves() -> void:
	var weapon := kit_weapon_model()
	var set_name := RaiderRoster.forged_set(weapon, shield_item() != null)
	moves = RaiderRoster.FORGED[set_name]
	gait = "fm/%s_" % moves.get("gait", set_name)
	told_wide = SwingTell.tells(set_name)
	T["idle"] = moves.idle
	T["guard"] = moves.guard
	T["light"] = [RaiderRoster.THRUSTS_ONLY[weapon]] if RaiderRoster.THRUSTS_ONLY.has(weapon) else moves.light
	T["heavy"] = moves.heavy


## A gang's boss or a lieutenant (WarbandBridge): harder to stop. A boss shrugs off light blows;
## his blows are his weapon's and his breath his rank's, as anyone's (set_rank).
func harden(rank: String) -> void:
	if BOSS_POISE.has(rank):
		poise = maxf(poise, float(BOSS_POISE[rank]))
	stamina = max_stamina


func weapon_model() -> String:
	return sword.kind if sword else ""


func dress_as(gang_mark: String, colour: Color, with_sash := true, own_cloth := Color.WHITE, own_pieces := {}) -> void:
	outfit.dress_as(gang_mark, colour, with_sash, own_cloth, own_pieces)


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
	if T.get("weapon", "") in RaiderRoster.TWO_HANDED:
		return null
	return Loadout.shield_with(kit.get("shield"), kit.get("weapon"))


## A man whose side lets you be: his blows pass through you, as yours through him. Sides that will
## not quarrel (FactionDb.will_quarrel: the church's two and everyone else) pass through each other
## too, so a bandit walking past the Order's fight with the Sultan's men is not cut down in it.
func spares(other: Fighter) -> bool:
	if super(other) or (friendly and other.is_player_side()):
		return true
	return other is Raider and not other.is_player_side() and not FactionDb.will_quarrel(side, (other as Raider).side)


## How much of his life is gone, 0..1.
func hurt() -> float:
	return clampf(1.0 - health / maxf(max_health, 1.0), 0.0, 1.0)


## Short of breath (RaiderRoles.WINDED_BELOW of his bar): he gives ground with his guard down.
func winded() -> bool:
	return stamina < max_stamina * RaiderRoles.WINDED_BELOW


# ------------------------------------------------------------------ his moves

func play(anim: String, blend := Blend.SETTLE, speed := 1.0) -> void:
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
	set_state(RaiderState.IDLE)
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

func is_unaware() -> bool:
	return not engaged and awareness < Senses.SUSPECT


## Freeze for a beat when a blade bites, then carry on.
func hitstop(t: float) -> void:
	blows.hitstop_until = now() + t
	ap.speed_scale = 0.0
	get_tree().create_timer(t).timeout.connect(func(): if is_instance_valid(ap) and state != RaiderState.ATTACK: ap.speed_scale = 1.0)


## Committed to a big hit: a gold heavy shrugs off anything lighter than a heavy blow; a red
## (unblockable) one cannot be stopped at all.
func resists_stagger(power: float) -> bool:
	if state != RaiderState.ATTACK or not blows.heavy:
		return false
	if blows.unblockable:
		return true
	return power < 1.0


func on_hurt(heavy: bool, zone: String) -> void:
	medic.stop()   # struck while binding a wound: he leaves it
	if friendly and last_attacker != null and last_attacker.is_player_side():
		friendly = false   # struck: whatever his side thinks of you, he does not let that be
	engage()
	if standoff > 0:
		provoked.emit(self)
	if state == RaiderState.DOWN:
		voice("pain" if heavy else "oof")   # struck where he lies: he stays down
		return
	if resists_stagger(last_hit_power):
		voice("oof")
		say("Unflinching")   # he takes the wound but the blow keeps coming
		return
	voice("pain" if heavy else "oof")
	if T.pool == "fodder" and health < max_health * BREAKS_BELOW and dice.chance(BREAKS):
		flee()
		return
	# poise: the blow staggers (and interrupts) only if it is strong enough for this enemy.
	# Fodder (poise 0) is knocked out of any swing; elites shrug off light blows and keep coming.
	if last_hit_power >= poise and (heavy or poise <= 0.0):
		blows.drop()
		set_state(RaiderState.HURT)
		play(_hit_anim(zone), Blend.FLINCH, 1.3)
		next_attack = now() + dice.range_f(NEXT_AFTER_HURT.x, NEXT_AFTER_HURT.y)
		return
	_flinch(zone)


## A light blow: he flinches without losing the thread (an attack in progress keeps going).
func _flinch(zone: String) -> void:
	var tip := float(FLINCH[zone in ["head", "chest"]]) / (1.0 + poise)
	var tw := create_tween()
	tw.tween_property(model, "rotation:x", -tip, 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(model, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	velocity += -facing() * FLINCH_BACK
	if state != RaiderState.ATTACK:
		next_attack = maxf(next_attack, now() + 0.4)


func flee() -> void:
	if dead or state == RaiderState.FLEE:
		return
	blows.drop()
	say("Breaks and runs")
	set_state(RaiderState.FLEE)
	team = "fled"          # out of the fight: no longer counted, no longer struck at
	remove_from_group("fighters")
	loco_anim = ""


func on_staggered(_t: float) -> void:
	if state == RaiderState.DOWN:
		return
	blows.drop()
	set_state(RaiderState.HURT)
	play(_hit_anim(), Blend.FLINCH, 1.2)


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
	if model and state != RaiderState.HURT:
		var tw := create_tween()
		tw.tween_property(model, "rotation:x", 0.16 * minf(t / 0.3, 1.5), 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(model, "rotation:x", 0.0, t + 0.1).set_ease(Tween.EASE_IN_OUT)


func on_death(killer: Fighter) -> void:
	blows.drop()
	set_state(RaiderState.DEAD)
	collision_layer = 0
	collision_mask = LAYER_WORLD
	voice("death")
	play(_hit_anim(), Blend.FELLED, 1.0)   # a stagger on the killing blow, then the body goes slack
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
## him, on his face when it came from behind (MoveKeys.FALLS). A fall made beforehand, like every
## other move: a body left to physics flailed.
func _fall(from: Vector3) -> void:
	fell = true
	play(gait + ("fall_back" if from.dot(facing()) < 0.0 else "fall_front"), Blend.BRISK, 1.0)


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
	set_state(RaiderState.DOWN)
	_rising = false
	stagger_t = FALL_TIME + LIE_TIME + RISE_TIME
	velocity += dir * float(ShoveRules.SHOVE_SPEED.down)
	play(gait + "fall_back", Blend.FELLED, 1.0)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			Sounds.bodyfall(get_parent(), global_position, Sounds.kit_of(armor)))


## Down: falling, lying, then getting up; back on his feet he is himself again.
func _lie(dt: float) -> void:
	walk(Vector3.ZERO, dt)
	if not _rising and state_t >= FALL_TIME + LIE_TIME:
		_rising = true
		play(gait + "rise", Blend.SETTLE, 1.0)
		ap.speed_scale = RISE_PACE
	if state_t >= FALL_TIME + LIE_TIME + RISE_TIME:
		ap.speed_scale = 1.0
		back_to_idle(Blend.EASE)
		next_attack = maxf(next_attack, now() + 0.4)


# ------------------------------------------------------------------ one frame of him

func _physics_process(dt: float) -> void:
	if Engine.get_physics_frames() <= held_through:
		return
	var began := Time.get_ticks_usec()
	if not puppet:
		distance.step(dt, eyes)
	_live(dt)
	FightTrace.mind_us += Time.get_ticks_usec() - began


## Every man holds still for the physics frame that follows this one. Called when anyone has just
## been given a body (WarbandBridge) or the world has just been settled (RaidBuilder): until the
## physics world has taken its next step, every question a man puts to it (a move, a ray) costs a
## thousand times what it should, and a party's coming froze the game for half a second
## (measured 2026-12-07; why the engine does it is not known). A sixtieth of a second standing
## still is not seen.
static func hold_a_frame() -> void:
	held_through = maxi(held_through, Engine.get_physics_frames() + 1)


## Every man holds still until release: a raid is being built round them, and has not begun (RaidScene).
static func hold_all() -> void:
	held_through = HELD_FOR_GOOD


## The raid begins: every man is let go, after the frame the physics world takes them in by.
static func release() -> void:
	held_through = Engine.get_physics_frames() + 1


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
		if state_t < DEAD_SETTLES:   # a body that has lain a moment is moved no more: to move it is to move all that hangs on it, every frame, for nothing
			move_and_slide()
		return
	if FieldKit.may_dress(engaged) and state != RaiderState.FLEE and medic.dress_wounds(dt):
		return
	if not engaged and state != RaiderState.FLEE:
		_follow_order(dt)
		return
	if target == null or target.dead:
		walk(Vector3.ZERO, dt)
		return
	if layout and state != RaiderState.FLEE:
		senses.sense(dt)
		if not sees_target and not party_sees and not state in [RaiderState.ATTACK, RaiderState.HURT, RaiderState.DOWN]:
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
	roles.fight(dist, fwd, dt)


## Down, swinging, staggered, recovering, broken or behind his guard: each takes the frame.
func _in_a_state_of_his_own(dist: float, fwd: Vector3, dt: float) -> bool:
	match state:
		RaiderState.DOWN:
			_lie(dt)
		RaiderState.ATTACK:
			blows.step(dist, fwd, dt)
		RaiderState.HURT:
			if state_t >= min(anim_len, HURT_FOR) and stagger_t <= 0.0:
				set_state(RaiderState.IDLE)
				play(idle_anim, Blend.EASE)
			walk(Vector3.ZERO, dt)
		RaiderState.RECOVER:
			if state_t >= RaiderBlows.RECOVER_TIME * recover_mult:
				set_state(RaiderState.IDLE)
			walk(-fwd * RECOVER_BACKS, dt)
		RaiderState.FLEE:
			_run_for_it(fwd, dt)
		RaiderState.GUARD:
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


## How fast his man is going from him, m/s (coming at him: less than nothing).
func away_speed(fwd: Vector3) -> float:
	return target.velocity.dot(fwd)


## Faces the target: slowly during a wind-up and while the weapon hangs at its top, not at all once
## the blow is falling, so a sideways dodge takes you out of its arc (as in Vermintide); not at all
## lying where he fell.
func _face_target(fwd: Vector3, dt: float) -> void:
	var rate := FACE_TURN
	if state == RaiderState.DOWN:
		rate = 0.0
	elif state == RaiderState.ATTACK:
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
	if state == RaiderState.ATTACK:
		rate = maxf(rate, SWING_ACCEL)
	else:
		v = v.limit_length(top_speed())
	var wish := v
	var flat := before.move_toward(v, rate * dt)
	velocity.x = flat.x
	velocity.z = flat.z
	_lean_into(before, flat, dt)
	if _at_rest(flat):
		pass
	elif not distance.far:
		velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * dt
		move_and_slide()
	elif distance.due:
		_far_stride(dt)
	if state != RaiderState.ATTACK and not dead:
		ways.watch_step(dt, Vector3.ZERO if _at_his_footwork() else wish)
	if state == RaiderState.IDLE and not dead:
		play_gait()


## A far man's move (RaiderFar): one stride for the frames it covers, on his own beat, and held
## to the ground over as long a step.
func _far_stride(dt: float) -> void:
	var frames := float(FarMen.STRIDE)
	var falling := not is_on_floor()
	var fall := velocity.y - 20.0 * dt * frames
	velocity = Vector3(velocity.x, fall if falling else -0.5 / frames, velocity.z) * frames
	floor_snap_length = FLOOR_SNAP * frames
	move_and_slide()
	floor_snap_length = FLOOR_SNAP
	velocity.x /= frames
	velocity.z /= frames
	velocity.y = velocity.y / frames if falling else -0.5


## Whether he is standing on the ground and going nowhere: his body is then not moved at all.
## Moving a man moves every hit zone, bone and piece of kit hung on him, which is nearly all a man
## costs each frame (0.33 ms of 0.35, measured 2026-12-07), and most men at any moment are
## standing at a post.
func _at_rest(going: Vector3) -> bool:
	return is_on_floor() and going.length_squared() < AT_REST * AT_REST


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
	if model and state != RaiderState.HURT:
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
		play(want, Blend.GAIT)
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
		return BlowResult.MISS
	if puppet_struck.is_valid():
		puppet_struck.call(self, blow)
	return BlowResult.BLOCK if guard_up and not blow.unblockable else BlowResult.HIT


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


## A player's body on the wire swings as the wire says (RaiderPuppet); any other man as he does.
func in_a_swing() -> bool:
	return puppetry.in_a_swing() if avatar_of >= 0 else state == RaiderState.ATTACK


## His wind-up as another man sees it coming, so the enemy read each other's blows as they read yours.
func swing_seen() -> Dictionary:
	return puppetry.swing_seen() if avatar_of >= 0 else blows.seen()


## Whether you are where he would set on you: anywhere, unless he keeps to his own ground (home_ground).
func on_his_ground(f: Fighter) -> bool:
	if home_ground.is_empty():
		return true
	return Vector2(f.global_position.x, f.global_position.z).distance_to(home_ground.pos) <= float(home_ground.radius)


## Whether he may go to look at a place: anywhere, unless his party holds ground he keeps to (keeps_to).
func may_go_to(at: Vector3) -> bool:
	return keeps_to.is_empty() or Vector2(at.x, at.z).distance_to(keeps_to.pos) <= float(keeps_to.radius)


## The share of the blows he would guard that he dodges: his own (a gang leader's way) or his rank's.
func dodge_odds() -> float:
	return dodge_share if dodge_share >= 0.0 else float(rank_n.get("dodge", 0.0))
