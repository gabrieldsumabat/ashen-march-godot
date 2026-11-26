class_name Party
extends RefCounted
## Co-op. The game is single player with optional drop-in co-op on the host's session (decided
## 2026-11-26). The host's machine owns the raid: the map, the loot and the director. Guests join
## the host's session, at camp or mid-raid, bring their own kit and take home what they carry.
## The campaign that moves on (day, quests, factions) is the host's.
## This is the session logic only; the network transport that carries PartyWire messages is not
## built yet.

const MAX_MEMBERS := 4
const DIFFICULTY_PER_GUEST := 0.35

var members: Array[PartyMember] = []
var raid_active := false
var map_id := ""
var host_start := ""
var _next_id := 0


static func solo(host_name: String) -> Party:
	var p := Party.new()
	var m := p._add(host_name)
	m.is_host = true
	return p


func host() -> PartyMember:
	for m in members:
		if m.is_host:
			return m
	return null


func member(member_id: int) -> PartyMember:
	for m in members:
		if m.id == member_id:
			return m
	return null


func size() -> int:
	return members.size()


func why_not_join() -> String:
	if members.size() >= MAX_MEMBERS:
		return "The party is full"
	if host() == null:
		return "There is no host"
	return ""


## A guest joins. In a raid they drop in where the host came in. Returns their id, or -1.
func join(guest_name: String) -> int:
	if why_not_join() != "":
		return -1
	var m := _add(guest_name)
	if raid_active:
		m.in_raid = true
		m.dropped_in = true
		m.start_id = host_start
	return m.id


## A guest leaving mid-raid is "left": they keep what they carry but get nothing for getting
## out. The host leaving ends the session: every guest still up is left too.
func leave(member_id: int) -> void:
	var m := member(member_id)
	if m == null:
		return
	if m.is_host:
		for g in members:
			if g.in_raid and g.outcome == "":
				g.outcome = "left"
		members.clear()
		raid_active = false
		return
	if raid_active and m.in_raid and m.outcome == "":
		m.outcome = "left"
	members.erase(m)


func start_raid(raid_map_id: String, start_id: String) -> void:
	raid_active = true
	map_id = raid_map_id
	host_start = start_id
	for m in members:
		m.in_raid = true
		m.outcome = ""
		m.dropped_in = false
		m.start_id = start_id


## Someone got out or fell. The world runs on for the rest (on the host's machine, even if the
## host is the one who is out).
func mark_out(member_id: int, outcome: String) -> void:
	var m := member(member_id)
	if m and m.in_raid and m.outcome == "":
		m.outcome = outcome


func members_up() -> Array[PartyMember]:
	var out: Array[PartyMember] = []
	for m in members:
		if m.in_raid and m.outcome == "":
			out.append(m)
	return out


func everyone_out() -> bool:
	return members_up().is_empty()


func end_raid() -> void:
	raid_active = false
	for m in members:
		m.in_raid = false
		m.dropped_in = false


## How much harder a raid is for this many players (the director adds parties and fodder).
func difficulty() -> float:
	return 1.0 + DIFFICULTY_PER_GUEST * (members.size() - 1)


func _add(member_name: String) -> PartyMember:
	var m := PartyMember.new()
	m.id = _next_id
	_next_id += 1
	m.name = PartyWire.clean_name(member_name)
	members.append(m)
	return m
