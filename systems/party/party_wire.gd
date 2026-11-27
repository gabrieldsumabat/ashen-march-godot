class_name PartyWire
extends RefCounted
## The messages party members send each other, as JSON text. Nothing that arrives from another
## machine is trusted: each message must be a known kind with known fields, every number is
## forced into range, names and ids are stripped to safe characters, and items must be items this
## game knows. Anything else is refused with a reason.

const PROTOCOL := 1
const MAX_TEXT := 60000
const MAX_ITEMS := 200
const COORD_LIMIT := 10000.0

## field -> type: "name", "id", "int", "float", "items"
const KINDS := {
	"hello": {"protocol": "int", "name": "name"},
	"welcome": {"member": "int", "map": "id", "start": "id", "seed": "int", "day": "int"},
	"pos": {"x": "float", "y": "float", "z": "float", "yaw": "float"},
	"open": {"container": "id"},
	"close": {"container": "id"},
	"take": {"container": "id", "slot": "int"},
	"put": {"container": "id", "items": "items"},
	"hit": {"band": "int", "member": "int", "damage": "float"},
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


static func _clean(kind: String, v: Variant) -> Variant:
	match kind:
		"name":
			return clean_name(v) if v is String else null
		"id":
			if not v is String:
				return null
			var s: String = v
			if s.length() > 40:
				return null
			for ch in s:
				if not (ch == "_" or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")):
					return null
			return s
		"int":
			if not (v is float or v is int):
				return null
			return clampi(int(v), -1000000, 1000000)
		"float":
			if not (v is float or v is int) or is_nan(float(v)) or is_inf(float(v)):
				return null
			return clampf(float(v), -COORD_LIMIT, COORD_LIMIT)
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
	return null


static func _refuse(why: String) -> Dictionary:
	return {"ok": false, "error": why}
