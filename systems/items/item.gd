class_name Item
extends RefCounted
## One item, or one stack of them, as it exists in a grid. The kind of item lives in ItemDb;
## this holds only what differs between two of the same kind.

var id: String
var count := 1
var condition := 1.0          # items that wear (cond)
var uses := 0                 # items with uses (pool)
var found_in_raid := false    # taken from a raid, not bought: some quests accept only these
var rotated := false
var contents: ItemGrid = null # packs, belts, key rings


static func make(item_id: String, n := 1) -> Item:
	assert(ItemDb.has(item_id), "unknown item " + item_id)
	var it := Item.new()
	it.id = item_id
	var d := ItemDb.def(item_id)
	it.count = clampi(n, 1, ItemDb.stack_size(item_id))
	if d.has("pool"):
		it.uses = int(d.pool)
	if d.has("box"):
		it.contents = ItemGrid.new(int(d.box[0]), int(d.box[1]), d.get("only", ""))
		it.contents.holds_gear = false
	return it


static func found(item_id: String, n := 1) -> Item:
	var it := make(item_id, n)
	it.found_in_raid = true
	return it


func def() -> Dictionary:
	return ItemDb.def(id)


func category() -> String:
	return ItemDb.category(id)


func display_name() -> String:
	return ItemDb.display_name(id)


func width() -> int:
	return int(def().h) if rotated else int(def().w)


func height() -> int:
	return int(def().w) if rotated else int(def().h)


func is_square() -> bool:
	return int(def().w) == int(def().h)


func value() -> float:
	var d := def()
	var v := float(d.value) * count
	if d.get("cond", false):
		v *= 0.3 + 0.7 * condition
	if d.has("pool"):
		v *= float(uses) / float(d.pool)
	if contents:
		v += contents.total_value()
	return v


func weight() -> float:
	var w := float(def().weight) * count
	if contents:
		w += contents.total_weight()
	return w


func can_stack_with(other: Item) -> bool:
	return other != self and other.id == id and ItemDb.is_stackable(id) and other.found_in_raid == found_in_raid


func room_in_stack() -> int:
	return ItemDb.stack_size(id) - count


## Takes n off this stack as a new item of its own.
func split(n: int) -> Item:
	assert(n > 0 and n < count)
	var piece := Item.make(id, n)
	piece.found_in_raid = found_in_raid
	count -= n
	return piece


func to_dict() -> Dictionary:
	var d := {"id": id, "n": count}
	if def().get("cond", false):
		d.cond = condition
	if def().has("pool"):
		d.uses = uses
	if found_in_raid:
		d.fir = true
	if rotated:
		d.rot = true
	if contents:
		d.contents = contents.to_dict()
	return d


## Rebuilds an item from saved or received data. Unknown ids come back as null, and every
## number is forced into its range, because the data may have come from a file or a peer.
static func from_dict(d: Dictionary) -> Item:
	var item_id := str(d.get("id", ""))
	if not ItemDb.has(item_id):
		return null
	var it := Item.make(item_id, SaveRead.whole_at(d, "n", 1))
	var def_d := it.def()
	if def_d.get("cond", false):
		it.condition = clampf(SaveRead.number_at(d, "cond", 1.0), 0.0, 1.0)
	if def_d.has("pool"):
		it.uses = clampi(SaveRead.whole_at(d, "uses", int(def_d.pool)), 0, int(def_d.pool))
	it.found_in_raid = bool(d.get("fir", false))
	it.rotated = bool(d.get("rot", false)) and not it.is_square()
	if it.contents and d.get("contents") is Dictionary:
		it.contents.load_from(d.contents)
	return it
