class_name Palette
extends RefCounted
## Every colour the UI and the world's markers use, by meaning. Colour drives interaction:
##   green   you can: an open exit, a ready quest, enough of something
##   amber   you can, at a cost or with care: a toll, a low meter, an unsearched container
##   red     you can't, or danger: a closed exit, a hostile enemy, empty
##   gold    the story wants this: quest items, rewards, bosses
##   blue    locked or cold: needs a key
## Factions and traders each have their own colour, used on cards, enemy sashes and messages.

const BG := Color("14100c")
const PANEL := Color("241c14")        # old oak
const PANEL_HI := Color("33281b")     # tooled leather
const BORDER := Color("6a5636")       # tarnished brass
const GILT := Color("d2ad5c")         # the gold leaf of a heading and of a frame's inner rule
const RUBRIC := Color("b5412f")       # the red a scribe writes what matters in
const TEXT := Color("e8dcc6")
const TEXT_DIM := Color("a39580")
const TEXT_FAINT := Color("6b6258")
const EMBER := Color("e0893a")

const GOOD := Color("7fc86a")
const WARN := Color("e8c84a")
const BAD := Color("d0493c")
const GOLD := Color("f0c95a")
const COLD := Color("6f9cc4")

const HEALTH := Color("a8302a")

## What a screen is dimmed with while something stands over it: the deeper, the more it is the only thing to look at.
const DIM_LIGHT := Color(0, 0, 0, 0.6)              # the pause menu over a world still to be seen
const DIM_MODAL := Color(0, 0, 0, 0.72)             # an overlay in the camp or the main menu
const DIM_DEEP := Color(0, 0, 0, 0.78)              # the settings
const DIM_SCREEN := Color(0.02, 0.02, 0.02, 0.82)   # the inventory, which fills the screen itself

const FACTIONS := {
	"host": Color("c0392b"),
	"bandits": Color("d07a2a"),
	"order": Color("dce6f0"),
	"mamluks": Color("d9b23a"),
}

const TRADERS := {
	"maud": Color("c9935a"),
	"ysolde": Color("a274c0"),
	"osric": Color("93a8b3"),
	"anselm": Color("5fae94"),
	"brand": Color("7d93b8"),
}

## Item tiles are tinted by category so a grid reads at a glance.
const CATEGORY_TINT := {
	"weapon": Color("4d3434"), "head": Color("38404c"), "body": Color("38404c"), "legs": Color("38404c"),
	"pack": Color("4a3f2c"), "belt": Color("4a3f2c"), "case": Color("4a3f2c"), "med": Color("50303a"),
	"food": Color("3c4a2b"), "mat": Color("483c2b"), "tool": Color("3c3c3c"), "valuable": Color("4d4524"),
	"key": Color("2b4248"), "quest": Color("5a4826"),
}

## The border shows what an item is worth: grey, green, blue, purple, gold.
const VALUE_TIERS := [[20.0, Color("6b6258")], [60.0, Color("6f9a5a")], [150.0, Color("5a86b0")], [350.0, Color("9a6ab8")], [INF, Color("e0b850")]]

## Each player's colour in co-op (their sash, their name), by party member.
const PLAYERS := [Color("5b8fd0"), Color("d0a24a"), Color("8fc06a"), Color("c070b0")]

const EXIT_STATE := {"open": GOOD, "conditional": WARN, "closed": BAD}
const QUEST_STATE := {"locked": TEXT_FAINT, "active": WARN, "ready": GOOD, "done": Color("5a5248")}
const SEVERITY := {"threat": BAD, "info": WARN, "good": GOOD, "quest": GOLD}

## Containers in the world glow by what is left in them.
const CONTAINER := {"unsearched": Color("e8a040"), "searched": Color("8a6a3a"), "empty": Color("3a3632"),
	"locked": COLD, "quest": GOLD, "body": Color("c86450")}

## The pip above an enemy's head: what they know about you.


static func faction(faction_id: String) -> Color:
	return FACTIONS.get(faction_id, TEXT_DIM)


static func trader(trader_id: String) -> Color:
	return TRADERS.get(trader_id, TEXT_DIM)


static func value_tier(value: float) -> Color:
	for t in VALUE_TIERS:
		if value < float(t[0]):
			return t[1]
	return GOLD


static func category(cat: String) -> Color:
	return CATEGORY_TINT.get(cat, PANEL_HI)


## Green when full, amber when low, red when empty or nearly.
static func meter(frac: float) -> Color:
	if frac >= 0.999:
		return GOOD
	if frac >= 0.34:
		return WARN
	return BAD


static func player(member: int) -> Color:
	return PLAYERS[posmod(member, PLAYERS.size())]
