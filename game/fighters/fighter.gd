class_name Fighter
extends CharacterBody3D
## Shared combat rules for anyone who fights (player, raiders).
## The rules follow Ashen March: a guard covers every side, at a price by the side, a guard raised
## in the last 0.2 s parries and staggers the attacker, a parry earns a quicker, harder riposte,
## blocking costs breath and an empty bar breaks the guard, blows land on body zones with their own
## multipliers. A fighter
## with a Body (the player and every enemy) takes blows on its seven parts instead, through what is
## worn on each: they bleed, break and ruin.

signal event(text: String)
var met_by := ""   # the model of the weapon that last reached him (Sword.kind)
var invincible := false   # an onlooker no blow can touch (the arena's watch)

signal died(who: Fighter)
signal wounded(part: String, what: String)

const LAYER_WORLD := 1
const LAYER_BODIES := 2
const LAYER_HITBOXES := 4

const ZONE_MULT := {"head": 1.4, "chest": 1.0, "stomach": 1.1, "arm": 0.6, "leg": 0.7}
const BLOCKED := {"front": "Blocked", "flank": "Blocked on the flank", "back": "Blocked from behind"}
const STEP_CADENCE := 1.4
const STEP_CADENCE_PACE := 0.18   # more steps a second for each m/s
const STEP_FROM := 0.6            # m/s he must go before his feet are heard; setting off, the first step comes at once
## What a man says of a shove that moves him (ShoveRules.shove's results).
const SHOVED_SAYS := {"down": "Knocked back", "away": "Knocked back", "step": "Gives a step"}

@export var display_name := "Fighter"
@export var team := "raiders"   # blades pass through allies (no friendly fire within a faction)
## "none", "armored" (mail: light cuts glance off; points and maces get through) or "super" (plate:
## only heavies, points and hammers do real harm): BlowRules. The head is always the soft spot...
## unless there is a helm on it.
@export var armor := "none"
@export var helmed := false
## Stagger resistance: a blow staggers us if its stagger power reaches this. 0 = any hit interrupts.
@export var poise := 0.0
var last_hit_power := 0.0
var last_attacker: Fighter   # who the last blow came from (for reactions)
var last_attacked_at := -100.0   # when a blow last came at him (FoeChoice: whoever is cutting at you comes first)
var feint_at := -100.0       # when he last broke off a swing to bait a guard (your feints)
## Co-op (RaidSync): told of every blow that lands on anyone here, (fighter, blow, result), so the
## other machines see it; and of every cry, (fighter, kind).
static var blow_heard := Callable()
static var voiced := Callable()

@export var max_health := 100.0
@export var max_stamina := BreathRules.BREATH   # shallow, so every swing, block and shove bites

var health := 100.0
var stamina := 100.0
var stam_delay := 0.0
var stamina_regen_mult := 1.0   # hunger and thirst slow breath recovery in a raid (Vitals)
var breath_back_mult := 1.0     # your vigor (Progress.mods)
var rocked_mult := 1.0         # how hard a blow on the guard rocks him (Sure Footing)
var riposte_bonus := 0.0       # seconds added to a riposte's moment (Riposte)
var parry_stun := 0.0          # seconds he reels, beyond the usual, when a blow of his is parried (a gang leader's way)
var guard_up := false
var guard_since := -100.0
var stagger_t := 0.0
var stumble_t := 0.0   # rocked by a blocked blow: guard holds, but no attacking or dodging yet
var riposte_t := 0.0
var iframes := 0.0
var dead := false
var hitbox_rids: Array[RID] = []   # so our own blade passes through our own body
var hitboxes: Array[Area3D] = []   # the zones he is struck on
var last_event := ""
var last_event_at := -100.0
var body: Body = null          # seven parts with their own health (Body); null: one pool of health
var speaker := randi() % 8      # whose voice (Sounds.voice): each man keeps his own
var boss_voice := false
var _stride := 0.0
var worn := {}                 # with a body: "head", "body", "legs" -> the armour Item on each
var sword: Sword               # the weapon in his hand, as it is seen and swung
var dice := Dice.new(randi())  # every roll of his own: Muster seeds it from the raid's seed


static func now() -> float:
	return GameClock.seconds


## Where he stands on the map: the ground plane the director, MapDb and the tile layout count in
## (x east, y south).
func map_pos() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func _init() -> void:
	collision_layer = LAYER_BODIES
	collision_mask = LAYER_WORLD | LAYER_BODIES


func fighter_ready() -> void:
	add_to_group("fighters")
	health = max_health
	stamina = max_stamina


## The capsule he stands in: radius r, height h, standing on the ground.
func add_collider(r: float, h: float) -> void:
	var col := CollisionShape3D.new()
	col.shape = Shapes.capsule_shape(r, h)
	col.position.y = h * 0.5
	add_child(col)


func tick_fighter(dt: float) -> void:
	if dead:
		return
	if stam_delay > 0.0:
		stam_delay -= dt
	else:
		stamina = minf(max_stamina, stamina + BreathRules.breath_back(guard_up, stamina_regen_mult * breath_back_mult, dt))
	stagger_t = max(0.0, stagger_t - dt)
	stumble_t = max(0.0, stumble_t - dt)
	riposte_t = max(0.0, riposte_t - dt)
	iframes = max(0.0, iframes - dt)
	_footfalls(dt)
	if body:
		body.tick(dt)
		sync_health()
		if body.is_dead() and not cheats_death():
			_die(null)


func spend(n: float) -> void:
	stamina = max(0.0, stamina - n)
	stam_delay = BreathRules.SPENT_WAIT


## Who the last blow came from, or null if there was none or they are gone (fled off the map, a
## player who left).
func attacker() -> Fighter:
	return last_attacker if is_instance_valid(last_attacker) else null


func say(text: String) -> void:
	last_event = text
	last_event_at = now()
	event.emit(text)
	FightTrace.event(display_name, text)


func raise_guard(up: bool) -> void:
	if up and not guard_up:
		guard_since = now()
	guard_up = up and not dead


func facing() -> Vector3:
	return -global_transform.basis.z


## A blow reaches us. Returns "miss", "parry", "block", "guarddown" (the guard gave way but stopped
## the blow), "guardbreak" (it gave way and part of the blow got through), "glance" (bounced off
## armour) or "hit". A crushing blow (an enemy's flared heavy), blocked, breaks the guard; landed, it
## knocks the wind out of you. Either way: no breath, staggering back.
func receive_blow(blow: Blow) -> String:
	met_by = blow.from.weapon_model() if blow.from else ""
	var result := _receive(blow)
	if blow_heard.is_valid() and result != BlowResult.MISS:
		blow_heard.call(self, blow, result)
	return result


func _receive(blow: Blow) -> String:
	if dead or iframes > 0.0:
		return BlowResult.MISS
	last_attacker = blow.from
	last_attacked_at = now()
	last_hit_power = BlowRules.stagger_power(blow.stagger_power, blow.heavy)
	var to_attacker := (blow.from.global_position - global_position)
	to_attacker.y = 0.0
	to_attacker = to_attacker.normalized()
	var shield := shield_def() if guard_up else {}
	if guard_up and blow.unblockable:
		say("Unblockable!")   # some blows must be dodged
	if guard_up and not blow.unblockable:
		return _on_guard(blow, shield, to_attacker)
	return _struck(blow, ShieldRules.from_front(facing(), to_attacker, shield))


## A blow on a raised guard. It covers every side (as in Vermintide), at a price in breath by the
## side the blow comes from (BlockRules.side_cost): on your guard half from the quarter before
## you and double from the quarter behind. A parry needs you facing the attacker with the guard raised just in time. A
## flared (yellow) heavy can't be held but by a big shield: it smashes the guard aside. Without
## the breath for a blow the guard is beaten down (_beaten_down). to_attacker: flat, normalised.
func _on_guard(blow: Blow, shield: Dictionary, to_attacker: Vector3) -> String:
	var from := blow.from
	var side := BlockRules.side_of(facing(), to_attacker, shield)
	var from_side := BlockRules.side_cost(side, is_player_side())
	var base_cost := guard_cost(from, blow.heavy, from_side)
	var window := ShieldRules.parry_window(shield) + parry_bonus()
	var cost := GuardRules.block_cost(base_cost, blow.crushing)
	match GuardRules.verdict(facing().dot(to_attacker), now() - guard_since, window, blow.crushing, blow.crush, shield, stamina, cost):
		GuardRules.PARRIED:
			say("Parry!")
			from.say("Parried")
			riposte_t = GuardRules.RIPOSTE_TIME + riposte_bonus
			if not parries_free():
				spend(GuardRules.PARRY_COST)
			from.stagger(GuardRules.PARRIED_REEL.x, GuardRules.PARRIED_REEL.y)
			if from.parry_stun > 0.0:
				from.stagger(from.parry_stun)
			on_parried(blow.heavy)
			return BlowResult.PARRY
		GuardRules.SMASHED:
			say("Guard broken!")
			on_blocked(true)
			_broken_by(from)
			return BlowResult.GUARD_DOWN
		GuardRules.CRUSHED:
			say("Crushed through the guard")
			on_guard_broken()
			var landed := _struck(blow, true)
			if not dead:
				stagger(GuardRules.BEATEN_STAGGER)
			return BlowResult.GUARD_BREAK if landed == BlowResult.HIT else landed
		GuardRules.HELD:
			spend(cost)
			stam_delay = BreathRules.BATTERED_WAIT   # a guard under blows that keep coming gets nothing back
			say(BLOCKED[side])
			on_blocked(blow.heavy)
			_stumble_from(from, blow.heavy, side != BlockRules.FRONT)
			_wear_shield(blow.damage * blow.shield_wear)
			return BlowResult.BLOCK
	return _beaten_down(blow)


## A guard without the breath for the blow it meets is beaten down: no breath, the guard gone and
## its owner staggering for a moment. Yours still stops that blow; half of it gets through an
## enemy's (BlockRules.through_beaten).
func _beaten_down(blow: Blow) -> String:
	stamina = 0.0
	stam_delay = BreathRules.BROKEN_WAIT
	say("Guard beaten down")
	on_guard_broken()
	var through := blow.damage * BlockRules.through_beaten(is_player_side())
	if through > 0.0:
		_take(through, blow.zone, blow.from, false, blow.mix, blow.pen, _part_struck(blow) if body else "")
	if not dead:
		stagger(GuardRules.BEATEN_STAGGER)
	return BlowResult.GUARD_BREAK if through > 0.0 else BlowResult.GUARD_DOWN


## A blow that lands: harder from behind, through whatever armour he wears (BlowRules), or skating
## off it; a heavy that lands knocks the wind out of him. A body takes it on one part, through what
## is worn there; without one, his simple armour takes its share.
func _struck(blow: Blow, front: bool) -> String:
	var mult := 1.0 if body else float(ZONE_MULT.get(blow.zone, 1.0))
	if not front:
		mult *= BlowRules.BEHIND_MULT
		say("From behind")
	var part := _part_struck(blow) if body else ""
	var glances := false
	if body:
		glances = BlowRules.glances_worn(_armour_stops(part, "cut", blow.pen), blow.heavy, blow.kind)
	elif armor != "none" and not (blow.zone == "head" and not helmed):
		mult *= BlowRules.through(armor, blow.heavy, blow.kind, blow.pen)
		glances = BlowRules.glances(armor, blow.heavy, blow.kind)
	if glances:
		# the edge skates off: almost nothing gets through, and the blade bounces
		_take(blow.damage * mult, blow.zone, blow.from, true, blow.mix, blow.pen, part)
		say("Glances off armour")
		return BlowResult.GLANCE
	_take(blow.damage * mult, blow.zone, blow.from, false, blow.mix, blow.pen, part)
	if blow.drain > 0.0 and shield_item() == null and not dead:
		stamina = maxf(0.0, stamina - blow.drain)   # a mace knocks the wind out of a man it hits
		stam_delay = maxf(stam_delay, BreathRules.SPENT_WAIT)
	if not dead:
		on_hurt(blow.heavy, blow.zone)
		if blow.crushing:
			_broken_by(blow.from)   # a heavy (yellow or red) that lands knocks the wind out of you
	return BlowResult.HIT


## The weapon, already through his guard, goes on into another part of him: a blow cuts every part
## it crosses. The armour there still turns what it can; it does not stagger him again.
func cleave_through(blow: Blow) -> void:
	if dead:
		return
	if body == null:
		_take(blow.damage * float(ZONE_MULT.get(blow.zone, 1.0)), blow.zone, blow.from, false, blow.mix, blow.pen)
		return
	var part := _part_struck(blow)
	var glances := BlowRules.glances_worn(_armour_stops(part, "cut", blow.pen), blow.heavy, blow.kind)
	_take(blow.damage, blow.zone, blow.from, glances, blow.mix, blow.pen, part)


## All your breath gone, guard down, staggering backwards (harder from a heavier weapon).
func _broken_by(from: Fighter) -> void:
	on_guard_broken()
	stamina = 0.0
	stam_delay = BreathRules.BROKEN_WAIT
	var away := global_position - from.global_position
	away.y = 0.0
	stagger(GuardRules.BROKEN_STAGGER, GuardRules.BROKEN_POWER)
	on_stumble(GuardRules.BROKEN_STAGGER, away.normalized() * BlockRules.push(from.weapon_weight(), 1.0, true) * GuardRules.BROKEN_PUSH)


## mix: what the blow is made of (BlowRules.mix_of); part: which of a body's parts it lands on, if
## already known. The wound is of whichever kind did most harm through the armour.
func _take(amount: float, zone: String, from: Fighter, quiet := false, mix := {"cut": 1.0}, pen := 0.0, part := "") -> void:
	if body:
		if part == "":
			part = body_part(zone, from)
		var by_kind := _through_armour(part, amount, mix, quiet, pen)
		amount = BlowRules.total(by_kind)
		for what in body.wound(part, amount, BlowRules.main_kind(by_kind), dice):
			wounded.emit(part, what)
		sync_health()
		if not quiet:
			say("Hit in the %s (%.0f)" % [Body.NAMES[part], amount])
		if body.is_dead() and not cheats_death():
			_die(from)
		return
	health -= amount
	if not quiet:
		say("Hit in the %s (%.0f)" % [zone, amount])
	if health <= 0.0:
		_die(from)


## What gets through the armour on a part, kind by kind (BlowRules.dealt): kind -> harm. Each kind
## meets it by what it is made of, less as it wears; mail on the arms only if the coat has sleeves.
## Each blow wears it, a blunt one less.
func _through_armour(part: String, amount: float, mix: Dictionary, quiet: bool, pen := 0.0) -> Dictionary:
	var it := _worn_on(part)
	if it == null:
		return BlowRules.dealt(amount, mix, {})
	var by_kind := BlowRules.dealt(amount, mix, it.def(), pen, _wear_share(part, it))
	it.condition = maxf(0.0, it.condition - BlowRules.armour_wear(amount, mix))
	if BlowRules.turned_aside(BlowRules.total(by_kind), amount) and not quiet:
		say("It glances off the helm" if part == "head" else "The armour turns it")
	return by_kind


## The armour Item that covers a part, or null: mail on the arms only if the coat has sleeves.
func _worn_on(part: String) -> Item:
	var slot := "head" if part == "head" else ("legs" if part.ends_with("_leg") else "body")
	var it: Item = worn.get(slot)
	if it == null or not it.def().has("prot") or (part.ends_with("_arm") and not it.def().get("arms", false)):
		return null
	return it


## The share of a blow of this kind the armour on a part stops, as worn as it is.
func _armour_stops(part: String, kind: String, pen := 0.0) -> float:
	var it := _worn_on(part)
	if it == null:
		return 0.0
	return BlowRules.stops_worn(it.def(), kind, pen) * _wear_share(part, it)


## How much of what it stopped new a piece still stops on a part: less as it wears, and a sleeve a
## little less than the coat.
func _wear_share(part: String, it: Item) -> float:
	return Mending.stops_share(it.condition) * (0.8 if part.ends_with("_arm") else 1.0)


## A cry, a grunt, a shout (SoundBook.voice_line), in this man's own voice.
func voice(kind: String, volume_db := 0.0) -> void:
	Sounds.voice(get_parent(), speaker, kind, global_position + Vector3.UP * 1.6, boss_voice, volume_db)
	if voiced.is_valid():
		voiced.call(self, kind)


## Footfalls on whatever is underfoot, quicker and longer the faster he goes.
func _footfalls(dt: float) -> void:
	if dead or not is_on_floor():
		return
	stride(Vector2(velocity.x, velocity.z).length(), dt)


## His stride on by dt at this speed (m/s), and a footfall each time one is done: about two steps a
## second at a walk, a little more at a run (the stride lengthens with speed).
func stride(speed: float, dt: float) -> void:
	if speed < STEP_FROM:
		_stride = STEP_FROM
		return
	_stride += (STEP_CADENCE + STEP_CADENCE_PACE * speed) * dt
	if _stride >= 1.0:
		_stride -= 1.0
		footfall(speed)


func footfall(speed: float) -> void:
	Sounds.step(get_parent(), global_position, Sounds.kit_of(armor), speed)


func _die(from: Fighter) -> void:
	if dead:
		return
	health = 0.0
	dead = true
	guard_up = false
	say("Dead")
	if is_inside_tree():
		Fx.pool(get_parent(), global_position + global_transform.basis.z * Fx.POOL_BEHIND)   # under his back: he falls away from the blow
	on_death(from)
	died.emit(self)


## His health as the share his body has left (a fighter with a Body).
func sync_health() -> void:
	health = max_health * body.total() / body.total_max()


## The part a blow lands on: the one the blade crossed first, if it is known, else by its zone.
func _part_struck(blow: Blow) -> String:
	return blow.part if blow.part in Body.PARTS else body_part(blow.zone, blow.from)


## Which of the seven parts a blow to a hit zone lands on, where the part itself is not known (an
## enemy's blow is aimed at a zone). Arms and legs are on the side the blow came from; a blow at
## the chest sometimes takes the arm instead.
func body_part(zone: String, from: Fighter) -> String:
	var side := "left"
	if from:
		var to := from.global_position - global_position
		side = "right" if to.dot(global_transform.basis.x) > 0.0 else "left"
	match zone:
		"head":
			return "head"
		"stomach":
			return side + "_arm" if dice.chance(0.15) else "belly"
		"leg":
			return side + "_leg"
		"arm":
			return side + "_arm"
	return side + "_arm" if dice.chance(0.3) else "chest"


## power: how hard the thing that staggers us hits (a push about 0.5, a heavy blow 1.0+, a parry 2.0).
func stagger(t: float, power := 1.0) -> void:
	if dead or resists_stagger(power):
		return
	stagger_t = max(stagger_t, t)
	guard_up = false
	on_staggered(t)


# ---- hooks for subclasses
## True while we cannot be knocked out of what we are doing by a blow of this power.
func resists_stagger(_power: float) -> bool:
	return false


func on_hurt(_heavy: bool, _zone: String) -> void:
	pass


## The model of the weapon in his hand (Sword.kind), or "" for none known.
func weapon_model() -> String:
	return sword.kind if sword else ""


## The ItemDb def of the weapon in his hand (its weight, its guard, whether it parries free), or
## {} for none known.
func held_def() -> Dictionary:
	return {}


## Whether the blow his guard last met rang on it: steel on steel, not on a shield's boards or a
## haft, and not struck with wood (Contact).
func guard_rings() -> bool:
	return Contact.rings(met_by, weapon_model(), shield_item() != null)


func on_parried(_heavy: bool) -> void:
	pass


func on_stumble(_t: float, push: Vector3) -> void:
	velocity += push


func on_blocked(_heavy: bool) -> void:
	pass


func on_staggered(_t: float) -> void:
	pass


## The guard gives way: out of breath under a blow, smashed aside by a heavy, or shoved aside.
func on_guard_broken() -> void:
	pass


func on_death(_killer: Fighter) -> void:
	pass


## How heavy the weapon in hand is (1 = an arming sword): heavier weapons knock a blocker about
## more, and brace their own wielder's guard better.
func weapon_weight() -> float:
	return 1.0


## The weapon in hand's weight in kg: how much breath its blows take from a guard (BreathRules).
func weapon_kg() -> float:
	return float(held_def().get("weight", BreathRules.REFERENCE_KG * weapon_weight()))


## How well the weapon in hand guards, as a multiple of what a blocked blow costs (ItemDb "guard").
func guard_factor() -> float:
	return ShieldRules.guard_of(float(held_def().get("guard", 1.0)), shield_def())


## Breath his guard pays to hold a blow from that man (BreathRules.guard_damage): from_side as
## BlockRules.side_cost makes it.
func guard_cost(from: Fighter, heavy: bool, from_side := 1.0) -> float:
	return BreathRules.guard_damage(from.weapon_kg(), heavy, guard_factor(), from_side, body.arms_bad() if body else 0)


## Whether a parry costs him no breath: a sword's (ItemDb "parry_free").
func parries_free() -> bool:
	return bool(held_def().get("parry_free", false))


## Seconds added to his parry window (your guard skill).
func parry_bonus() -> float:
	return 0.0


## Whether he has not seen who comes at him (a blow on him is an ambush).
func is_unaware() -> bool:
	return false


## A blow that would kill him does not, this once (Hard to Kill). False for most.
func cheats_death() -> bool:
	return false


## How far off he is seen, as a share (your fieldcraft and Low Profile, Senses).
func seen_mult() -> float:
	return 1.0


## Whether his blows pass through another, as through his own side: no friendly fire.
func spares(other: Fighter) -> bool:
	return other == self or other.team == team or other.invincible


## Whether he stands with the players (you, and in co-op the others): whom the enemy hunts, lets be
## or reads the swings of.
func is_player_side() -> bool:
	return team == "player"


func is_crouched() -> bool:
	return false


## A swing of his that another man can see coming, while it winds up: {"id": which swing, "left":
## seconds until it falls, "reach": how far it reaches as he holds it, "heavy": whether it is one
## (left out: a light)}; a heavy he is holding back has "held" (seconds held) in place of "left";
## {} when there is none.
func swing_seen() -> Dictionary:
	return {}


## Whether he is anywhere in a swing (winding up, striking, recovering): busy, and open.
func in_a_swing() -> bool:
	return false


## The shield on his arm, if his weapon leaves a hand free for it (Loadout.shield_with).
func shield_item() -> Item:
	return null


func shield_def() -> Dictionary:
	var s := shield_item()
	return s.def() if s else {}


## A blow stopped on the shield wears it (ShieldRules.shield_wear); worn through, it splits.
func _wear_shield(damage: float) -> void:
	var s := shield_item()
	if s == null:
		return
	s.condition = maxf(0.0, s.condition - ShieldRules.shield_wear(damage))
	if s.condition <= 0.0:
		Fx.sound(self, "crack", global_position + Vector3.UP * 1.2, 0.0)
		on_shield_split()


## His shield split and fell away.
func on_shield_split() -> void:
	pass


## What he wears and carries, kg: how hard he is to shove, and how hard he shoves (ShoveRules.shove).
func carried_kg() -> float:
	return 0.0


## A shove from someone (ShoveRules): weight against weight. On a raised guard it costs breath and
## braces him a step; if the breath is not there, the guard is knocked aside. A man deep in a heavy
## swing keeps coming unless he goes down. Returns what it did.
func take_shove(from: Fighter, dir: Vector3) -> String:
	if dead:
		return "unmoved"
	last_attacker = from
	var guarded := guard_up
	if guarded:
		var cost := ShoveRules.shove_breath(from.carried_kg(), carried_kg())
		if stamina >= cost:
			spend(cost)
			stam_delay = BreathRules.BATTERED_WAIT
			say("Shoved on the guard")
		else:
			stamina = 0.0
			stam_delay = BreathRules.BROKEN_WAIT
			raise_guard(false)
			guarded = false
			say("Guard shoved aside")
			on_guard_broken()
	var res := ShoveRules.shove(from.carried_kg(), carried_kg(), guarded)
	if res != "down" and resists_stagger(ShoveRules.SHOVE_POWER):
		say("Shoved, but keeps coming")
		return res
	shoved(res, dir)
	return res


## A shove landed (ShoveRules.shove): knocked down, knocked back, a step, or nothing. dir: away
## from the shover.
func shoved(result: String, dir: Vector3) -> void:
	if not SHOVED_SAYS.has(result):
		say("Unmoved")
		return
	tell_shoved(result)
	stagger(ShoveRules.SHOVE_STAGGER[result], ShoveRules.SHOVE_POWER)
	sent_back(dir * float(ShoveRules.SHOVE_SPEED[result]))


## What he says of a shove that moves him.
func tell_shoved(result: String) -> void:
	say(SHOVED_SAYS[result])


## A shove sends him back by this much velocity.
func sent_back(by: Vector3) -> void:
	velocity += by


## A blocked blow still lands like a hit (BlockRules): the blocker is shoved back and stunned for a
## moment. Unlike a stagger the guard stays up, but there is no attacking or dodging until they
## find their feet.
func _stumble_from(from: Fighter, heavy: bool, behind := false) -> void:
	var t := BlockRules.stun(from.weapon_weight(), weapon_weight(), heavy, behind) * rocked_mult
	var away := global_position - from.global_position
	away.y = 0.0
	stumble_t = maxf(stumble_t, t)
	on_stumble(t, away.normalized() * BlockRules.push(from.weapon_weight(), weapon_weight(), heavy, behind) * rocked_mult)


## A hitbox on this fighter: an Area3D on the hitbox layer that knows its owner and zone.
func make_hitbox(parent: Node3D, zone: String, shape: Shape3D, offset := Transform3D()) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = LAYER_HITBOXES
	a.collision_mask = 0
	a.monitoring = false
	a.monitorable = true
	a.set_meta("fighter", self)
	a.set_meta("zone", zone)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = offset
	a.add_child(cs)
	parent.add_child(a)
	hitbox_rids.append(a.get_rid())
	hitboxes.append(a)
	return a
