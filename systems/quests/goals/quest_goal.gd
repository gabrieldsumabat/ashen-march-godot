class_name QuestGoal
extends RefCounted
## One kind of quest objective (QuestDb's "kind"): how far along it is, how it reads, what it wants
## and what claiming it takes. Each kind is its own small class, as the director's objectives are,
## so a new kind of objective is a new file, not a new branch in QuestLog.
## A counted kind tallies raid events while its quest is active (matches); the rest are read live
## from the camp (have).

static var _kinds := {}

var kind: String      # the QuestDb "kind" it answers to
var icon: String      # the glyph it is shown by
var counted: bool     # it tallies raid events while its quest is active (matches), not read from the camp


func _init(kind_id: String, icon_id: String, counts := false) -> void:
	kind = kind_id
	icon = icon_id
	counted = counts


static func of(kind: String) -> QuestGoal:
	if _kinds.is_empty():
		for g: QuestGoal in [KillGoal.new(), BossGoal.new(), HandGoal.new(), VisitGoal.new(), ExtractGoal.new(),
				RescueGoal.new(), RansomGoal.new(), LarderGoal.new(), DayGoal.new(), CartGoal.new(), WorkGoal.new(), BarterGoal.new(),
				TalentGoal.new(), RoadGoal.new()]:
			_kinds[g.kind] = g
	return _kinds.get(kind, null)


func need(o: Dictionary) -> int:
	return int(o.get("n", 1))


## How much of it you have: the tally for a counted kind, the camp's own figure for the rest.
func have(_o: Dictionary, _camp: Campaign, tally: int) -> int:
	return tally


func text(o: Dictionary) -> String:
	return str(o.kind)


## Whether a raid event (QuestLog.apply_raid, of this kind) counts toward the objective.
func matches(_o: Dictionary, _event: Dictionary) -> bool:
	return false


## The item the objective asks you to bring ("" for none): starred, and never sold off.
func wants(_o: Dictionary) -> String:
	return ""


## What claiming the quest takes from you for this objective.
func pay(_o: Dictionary, _camp: Campaign) -> void:
	pass


## " in Dunmere" for an objective tied to a map, "" otherwise.
static func where(o: Dictionary) -> String:
	return " in %s" % MapDb.get_map(o.map).name if o.has("map") else ""
