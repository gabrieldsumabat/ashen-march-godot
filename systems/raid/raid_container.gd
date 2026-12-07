class_name RaidContainer
extends RefCounted
## Something that can be searched in a raid: a chest, a sack, a body.

const SIZES := {
	"chest": Vector2i(6, 4), "crate": Vector2i(5, 4), "sack": Vector2i(4, 3), "barrel": Vector2i(4, 3),
	"rack": Vector2i(4, 5), "armoury": Vector2i(6, 5), "desk": Vector2i(4, 3), "coffer": Vector2i(5, 4),
	"altar": Vector2i(5, 3), "medchest": Vector2i(5, 3), "toolbox": Vector2i(5, 3), "cache": Vector2i(4, 3),
	"remains": Vector2i(4, 3), "woodpile": Vector2i(4, 4), "herbpatch": Vector2i(3, 2), "cartwreck": Vector2i(5, 4),
	"courier": Vector2i(4, 3), "body": Vector2i(5, 4), "hoard": Vector2i(6, 5),
}
const LABELS := {
	"chest": "Iron-bound Chest", "crate": "Crate", "sack": "Sack", "barrel": "Barrel", "rack": "Arms Rack",
	"armoury": "Arms Chest", "desk": "Writing Desk", "coffer": "Strongbox", "altar": "Altar", "medchest": "Medicine Chest",
	"toolbox": "Tool Chest", "cache": "Disturbed Earth", "remains": "Old Remains", "woodpile": "Woodpile",
	"herbpatch": "Yarrow Patch", "cartwreck": "Wrecked Cart", "courier": "Dead Courier", "body": "Body", "hoard": "The Band's Hoard",
}
## Searched by hand: no lid to lift, you go through his clothes or the sack (it sounds of cloth and
## leather, not a hinge).
const BY_HAND := ["body", "courier", "remains", "sack", "herbpatch"]
const DEEPEST := 12            # rows its grid is made at most, to hold what must go in it (hold)

var id: String
var kind: String
var label: String
var where := ""                   # where it is, for the log: "at the Smithy", "in a cottage"
var place := ""                   # the kind of place it stands in (LootTables.PLACES): what it holds, who comes for it
var pos: Vector2
var grid: ItemGrid
var born := 0.0                    # when it came to be (a body: when the man fell), in raid seconds
var lock_key := ""
var unlocked := false
var claimed_by := -1      # the party member searching it right now (one at a time)
var searched := false     # someone has opened it
var rifled := false       # an enemy band has taken from it
var gear := {}            # a body: slot -> Item, what the man wore (Loadout.SLOTS)
var side := ""            # a body: the side the man was of (FactionDb), or "" (you, a trader)
var changes := 0          # taken from by someone else (a party stripping it): an open view rebuilds


## What it is and where, for the log: "a sack in a cottage", "an iron-bound chest at the Mill".
func described() -> String:
	return Wording.a(label.to_lower()) + (" " + where if where != "" else "")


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


## Puts everything in it, its grid made a row deeper at a time until it all fits (DEEPEST rows at
## most): a man who carried a sack of his party's haul has more on him than his pockets held.
## Returns what still did not fit.
func hold(items: Array[Item]) -> Array[Item]:
	var left := LootRoller.fill(grid, items)
	while not left.is_empty() and grid.height < DEEPEST:
		grid.height += 1
		left = LootRoller.fill(grid, left)
	return left


## Nothing left in it, worn or loose (a belt or pack still on a body counts while it holds anything).
func is_empty() -> bool:
	return grid.is_empty() and gear.is_empty()


## Takes what a body wore in that slot (null if nothing).
func take_gear(slot: String) -> Item:
	var it: Item = gear.get(slot)
	gear.erase(slot)
	return it


## Puts something back on a body, if that slot is free and it belongs there.
func put_gear(slot: String, item: Item) -> bool:
	if gear.has(slot) or Loadout.slot_for(item) != slot:
		return false
	gear[slot] = item
	return true


func by_hand() -> bool:
	return BY_HAND.has(kind)


func is_locked() -> bool:
	return lock_key != "" and not unlocked
