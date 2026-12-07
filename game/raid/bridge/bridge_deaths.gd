class_name BridgeDeaths
extends RefCounted
## What becomes of the men who fall or go: a death goes back to the director (and to the ledger if
## a player struck it), the dead become searchable bodies with what they carried, men the director
## killed off-stage fall where they stand, and a party that walked off the map is taken out of the
## world once you can't see it. Nobody is ever left aiming at a body that no longer exists.

const LEAVE_UNSEEN := 25.0   # metres: a party that has left is taken off the map once no player is this near

var bridge: WarbandBridge


func _init(owner_bridge: WarbandBridge) -> void:
	bridge = owner_bridge


func on_died(who: Fighter, band_id: int, index: int) -> void:
	var director := bridge.director
	var b := director.band(band_id)
	if b == null:
		return
	var at := who.map_pos()
	var by := who.attacker()
	var by_player := bridge.is_player(by)
	var unit := b.units[index]
	director.report_death(band_id, index, by_player, at, bridge.band_of(by))
	bridge.alarms.note_death(b, band_id, at, who.global_position)
	if by_player:
		var member: int = bridge.member_of.call(by) if bridge.member_of.is_valid() else 0
		var boss := b.boss_id if index == 0 else ""
		bridge.raid.record_kill(member, unit, b.faction, boss, b.who() if index == 0 and b.leader_rank == "boss" else "")
		bridge.kill_made.emit(member, {"unit": unit, "faction": b.faction, "boss": boss})
	drop_body(b, index, who.global_position, (who as Raider).kit if who is Raider else {}, (who as Raider).meds if who is Raider else [])
	# the rest of the party re-forms around who is left
	if b.engaged:
		var roles := b.roles()
		var list: Array = bridge.bodies.get(band_id, [])
		for i in list.size():
			if list[i] and not list[i].dead:
				list[i].role = roles[i]
	bridge.killed.emit(b, index)


## A fallen man's body: his pockets and the dressings he did not use (meds), a boss's purse and
## keepsakes, what he carried of his party's haul (Warband.fallen_share: the last man all that is
## left of it), and the kit he wore (kit: what he was dressed in; rolled afresh if he never had a
## body).
func drop_body(b: Warband, index: int, at3: Vector3, kit := {}, meds: Array = []) -> void:
	var raid := bridge.raid
	var dice := bridge.dice
	var unit := b.units[index]
	var items := LootRoller.roll(FactionDb.UNITS[unit].loot, raid.tier, dice)
	for m in meds:
		items.append(m)   # the dressings he did not use (FieldKit)
	if index == 0 and FactionDb.BOSSES.has(b.boss_id):
		var boss: Dictionary = FactionDb.BOSSES[b.boss_id]
		items.append_array(LootRoller.roll(boss.loot, raid.tier, dice))
		for extra in boss.extra:
			if not raid.spent.has(extra):
				items.append(Item.found(extra))
	items.append_array(b.fallen_share(index))
	var label := "%s (%s)" % [b.title if index == 0 and b.title != "" else FactionDb.unit_name(unit), Wording.sentence(b.gang_name) if b.gang_name != "" else FactionDb.faction_name(b.faction)]
	var gear: Dictionary = kit if not kit.is_empty() else UnitKits.roll(unit, dice, UnitKits.overrides(b, unit, -1))
	var id := raid.add_body(Vector2(at3.x, at3.z), items, label, gear, b.faction)
	bridge.body_dropped.emit(id)


## Members the director killed off-stage (a fight far from you) fall where they stand.
func drop_offstage_dead(b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and not b.alive[i]:
			drop_body(b, i, r.global_position, r.kit, r.meds)
			remove(r)
			list[i] = null


## A party that walked off the map: its bodies go once you can't see them.
func leave(_b: Warband, list: Array) -> void:
	for i in list.size():
		var r: Raider = list[i]
		if r and not r.dead and not bridge.near_a_player(r.global_position, LEAVE_UNSEEN):
			remove(r)
			list[i] = null


## A man who breaks and runs frees himself once he is out of sight; nothing may touch him after.
func forget_freed() -> void:
	for list: Array in bridge.bodies.values():
		for i in list.size():
			var who: Variant = list[i]
			if typeof(who) == TYPE_OBJECT and not is_instance_valid(who):
				list[i] = null


## Takes a body out of the world. Anyone fighting him turns back to you first, so no fighter is
## left aiming at something that no longer exists.
func remove(r: Raider) -> void:
	for list in bridge.bodies.values():
		for other in list:
			if other and is_instance_valid(other) and other != r and other.target == r:
				other.retarget(bridge.nearest_player(other.global_position))
	r.queue_free()
