class_name RaidContainer
extends RefCounted
## Something that can be searched in a raid: a chest, a sack, a body.

const SIZES := {
	"chest": Vector2i(6, 4), "crate": Vector2i(5, 4), "sack": Vector2i(4, 3), "barrel": Vector2i(4, 3),
	"rack": Vector2i(4, 5), "armoury": Vector2i(6, 5), "desk": Vector2i(4, 3), "coffer": Vector2i(5, 4),
	"altar": Vector2i(5, 3), "medchest": Vector2i(5, 3), "toolbox": Vector2i(5, 3), "cache": Vector2i(4, 3),
	"remains": Vector2i(4, 3), "woodpile": Vector2i(4, 4), "herbpatch": Vector2i(3, 2), "cartwreck": Vector2i(5, 4),
	"body": Vector2i(5, 4),
}
const LABELS := {
	"chest": "Iron-bound Chest", "crate": "Crate", "sack": "Sack", "barrel": "Barrel", "rack": "Arms Rack",
	"armoury": "Arms Chest", "desk": "Writing Desk", "coffer": "Strongbox", "altar": "Altar", "medchest": "Physic Chest",
	"toolbox": "Tool Chest", "cache": "Disturbed Earth", "remains": "Old Remains", "woodpile": "Woodpile",
	"herbpatch": "Yarrow Patch", "cartwreck": "Wrecked Cart", "body": "Body",
}

var id: String
var kind: String
var label: String
var pos: Vector2
var grid: ItemGrid
var lock_key := ""
var unlocked := false
var claimed_by := -1      # the party member searching it right now (one at a time)
var searched := false     # someone has opened it
var rifled := false       # an enemy band has taken from it


static func make(container_id: String, container_kind: String, at: Vector2, lock := "") -> RaidContainer:
	var c := RaidContainer.new()
	c.id = container_id
	c.kind = container_kind
	c.label = LABELS.get(container_kind, container_kind.capitalize())
	c.pos = at
	var size: Vector2i = SIZES.get(container_kind, Vector2i(4, 3))
	c.grid = ItemGrid.new(size.x, size.y)
	c.lock_key = lock
	return c


func is_locked() -> bool:
	return lock_key != "" and not unlocked
