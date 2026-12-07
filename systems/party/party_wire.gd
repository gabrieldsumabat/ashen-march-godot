class_name PartyWire
extends RefCounted
## The messages party members send each other, as JSON text. Nothing that arrives from another
## machine is trusted: each message must be a known kind with known fields, every number is
## forced into range, names and ids are stripped to safe characters, and items must be items this
## game knows. Anything else is refused with a reason.
## A field's type is a word ("name", "id", "clip", "text", "int", "seed", "float", "bool", "ids",
## "floats", "items", "grid"), a Dictionary (an object with those fields, all required) or an
## Array holding one type (a list of them).

const PROTOCOL := 4
const MAX_TEXT := 1000000
const MAX_ITEMS := 200
const MAX_LIST := 512
const MAX_WORDS := 300
const COORD_LIMIT := 10000.0
const INT_LIMIT := 1000000
const SEED_MOST := 0xFFFFFFFF   # a seed is a 32-bit hash: never clamped as an int is
const WORDS := ["name", "id", "clip", "text", "int", "seed", "float", "bool", "ids", "floats", "items", "grid"]

## One of the enemy's men, as the host made him: enough for another machine to give him the same body.
const MAN := {"id": "int", "kind": "id", "slots": "ids", "kit": "items", "shirt": "floats", "paint": "floats",
	"mark": "id", "team": "id", "name": "text", "style": "id", "faction": "id", "side": "text", "rank": "id", "x": "float", "z": "float", "yaw": "float"}
## Where a man is and what he is doing, many times a second.
const POSE := {"id": "int", "x": "float", "y": "float", "z": "float", "yaw": "float", "clip": "clip", "t": "float",
	"sp": "float", "g": "bool", "hp": "float", "parts": "floats"}
## A player's body and swing, many times a second.
const PLAYER := {"member": "int", "x": "float", "y": "float", "z": "float", "yaw": "float", "pitch": "float",
	"vx": "float", "vz": "float", "crouch": "bool", "guard": "bool", "held": "float", "swing": "int", "phase": "int",
	"windup": "float", "pt": "float", "cut": "clip", "heavy": "bool", "reach": "float", "dead": "bool"}
## What a player wears and carries in hand, sent when it changes.
const LOOK := {"member": "int", "name": "name", "rig": "id", "slots": "ids", "kit": "items"}
## A container as it stands: where it is, what it is, what it holds.
const BOX := {"id": "id", "kind": "id", "x": "float", "z": "float", "lock": "id", "where": "text", "place": "id",
	"label": "text", "searched": "bool", "unlocked": "bool", "rifled": "bool", "born": "float", "grid": "grid",
	"slots": "ids", "gear": "items"}
const CAPTIVE := {"key": "id", "id": "id", "name": "text", "x": "float", "z": "float", "by": "int"}
const HELD := {"exit": "id", "by": "id"}
const BLOW := {"man": "int", "zone": "id", "dmg": "float", "heavy": "bool", "crushing": "bool", "unblockable": "bool",
	"kind": "id", "stagger": "float", "pen": "float", "part": "text", "cleave": "bool", "mix": "floats", "crush": "bool", "drain": "float", "shield_wear": "float"}

const KINDS := {
	# the session
	"hello": {"protocol": "int", "name": "name"},
	"welcome": {"member": "int"},
	"refused": {"why": "text"},
	"roster": {"members": [{"id": "int", "name": "name", "host": "bool", "up": "bool"}]},
	"gone": {"member": "int"},
	# a raid being built: the host says one is coming, a guest that it has built it, the host that it begins
	"loading": {"map": "id"},
	"loaded": {},
	"go": {},
	# a raid, from the host
	"raid": {"member": "int", "map": "id", "start": "id", "seed": "seed", "day": "int", "duration": "float",
		"elapsed": "float", "road": "id", "turned": "ids", "boxes": [BOX], "captives": [CAPTIVE], "held": [HELD], "men": [MAN],
		"fallen": [{"man": MAN, "pose": "floats"}]},
	"band": {"faction": "id", "x": "float", "z": "float", "men": [MAN]},
	"men": {"poses": [POSE]},
	"died": {"id": "int", "x": "float", "z": "float"},
	"corpse": {"id": "int", "pose": "floats", "still": "bool"},
	"voice": {"id": "int", "line": "id"},
	"blow": {"id": "int", "result": "id", "x": "float", "y": "float", "z": "float"},
	"say": {"who": "text", "line": "text", "faction": "id"},
	"clock": {"t": "float", "held": [HELD]},
	"box": BOX,
	"opened": {"container": "id", "ok": "bool", "why": "text", "key": "id"},
	"freed": {"captive": "id", "by": "int"},
	"turned": {"key": "id"},
	"kill": {"unit": "id", "faction": "id", "boss": "id"},
	"struck": BLOW,
	"shoved": {"man": "int", "x": "float", "z": "float"},
	# players, both ways
	"pl": PLAYER,
	"look": LOOK,
	# from a guest
	"hit": BLOW,
	"struck_back": {"man": "int", "result": "id"},
	"open": {"container": "id", "keys": "ids"},
	"close": {"container": "id", "grid": "grid", "slots": "ids", "gear": "items"},
	"free": {"captive": "id"},
	"out": {"outcome": "id", "exit": "id"},
}


static func encode(kind: String, payload: Dictionary) -> String:
	assert(KINDS.has(kind), "unknown message kind " + kind)
	return JSON.stringify({"k": kind, "p": payload})


## {"ok": true, "kind", "payload"} or {"ok": false, "error"}.
static func decode(text: String) -> Dictionary:
	if text.length() > MAX_TEXT:
		return _refuse("too long")
	var json := JSON.new()
	if json.parse(text) != OK:
		return _refuse("not a message")
	var raw: Variant = json.data
	if not raw is Dictionary:
		return _refuse("not a message")
	var kind := str(raw.get("k", ""))
	if not KINDS.has(kind):
		return _refuse("unknown kind")
	if not raw.get("p") is Dictionary:
		return _refuse("no payload")
	var payload := {}
	for field in KINDS[kind]:
		var v: Variant = raw.p.get(field)
		if v == null:
			return _refuse("missing " + field)
		var clean: Variant = _clean(KINDS[kind][field], v)
		if clean == null:
			return _refuse("bad " + field)
		payload[field] = clean
	if kind == "hello" and int(payload.protocol) != PROTOCOL:
		return _refuse("another version of the game")
	return {"ok": true, "kind": kind, "payload": payload}


static func clean_name(v: Variant) -> String:
	var s := str(v).strip_edges()
	var out := ""
	for ch in s:
		if ch == " " or ch == "-" or ch == "'" or (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	out = out.strip_edges().left(16)
	return out if out != "" else "Stranger"


## Gear (slot -> Item) as the wire carries it: slot names and items side by side.
static func gear_out(gear: Dictionary) -> Dictionary:
	var slots := []
	var items := []
	for s in gear:
		if gear[s] is Item:
			slots.append(str(s))
			items.append((gear[s] as Item).to_dict())
	return {"slots": slots, "kit": items}


## Back from slot names and items to slot -> Item (what is left over on either side is dropped).
static func gear_in(slots: Array, items: Array) -> Dictionary:
	var gear := {}
	for i in mini(slots.size(), items.size()):
		var it := Item.from_dict(items[i]) if items[i] is Dictionary else null
		if it:
			gear[str(slots[i])] = it
	return gear


static func _clean(kind: Variant, v: Variant) -> Variant:
	if kind is Dictionary:
		return _clean_object(kind, v)
	if kind is Array:
		if not v is Array or (v as Array).size() > MAX_LIST:
			return null
		var out := []
		for e in v:
			var c: Variant = _clean(kind[0], e)
			if c == null:
				return null
			out.append(c)
		return out
	match kind:
		"name":
			return clean_name(v) if v is String else null
		"id":
			return _clean_id(v, false)
		"clip":
			return _clean_id(v, true)
		"text":
			if not v is String:
				return null
			var s := ""
			for ch in (v as String).left(MAX_WORDS):
				if ch.unicode_at(0) >= 32:
					s += ch
			return s
		"int":
			if not (v is float or v is int):
				return null
			return clampi(int(v), -INT_LIMIT, INT_LIMIT)
		"seed":
			if not (v is float or v is int):
				return null
			return clampi(int(v), 0, SEED_MOST)
		"float":
			if not (v is float or v is int) or is_nan(float(v)) or is_inf(float(v)):
				return null
			return clampf(float(v), -COORD_LIMIT, COORD_LIMIT)
		"bool":
			return v if v is bool else null
		"ids":
			if not v is Array or (v as Array).size() > MAX_LIST:
				return null
			var ids := []
			for e in v:
				var c: Variant = _clean_id(e, false)
				if c == null:
					return null
				ids.append(c)
			return ids
		"floats":
			if not v is Array or (v as Array).size() > MAX_LIST:
				return null
			var nums := []
			for e in v:
				var c: Variant = _clean("float", e)
				if c == null:
					return null
				nums.append(c)
			return nums
		"items":
			if not v is Array or (v as Array).size() > MAX_ITEMS:
				return null
			var items := []
			for raw in v:
				var it := Item.from_dict(raw) if raw is Dictionary else null
				if it == null:
					return null
				items.append(it.to_dict())
			return items
		"grid":
			if not v is Dictionary:
				return null
			var g := ItemGrid.new(clampi(int(v.get("w", 1)), 1, 40), clampi(int(v.get("h", 1)), 1, 60))
			if g.load_from(v) > 0:
				return null
			return g.to_dict()
	return null


static func _clean_object(schema: Dictionary, v: Variant) -> Variant:
	if not v is Dictionary:
		return null
	var out := {}
	for field in schema:
		var raw: Variant = v.get(field)
		if raw == null:
			return null
		var c: Variant = _clean(schema[field], raw)
		if c == null:
			return null
		out[field] = c
	return out


static func _clean_id(v: Variant, slash: bool) -> Variant:
	if not v is String:
		return null
	var s: String = v
	if s.length() > 60:
		return null
	for ch in s:
		if not (ch == "_" or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or (slash and ch == "/")):
			return null
	return s


static func _refuse(why: String) -> Dictionary:
	return {"ok": false, "error": why}
