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

## What is wrong with a body (BodyFigure), the surgeon's colours: a part by how hurt it is, then
## what is amiss with it.
const INJURY_WHOLE := Color(0.38, 0.56, 0.44)      # verdigris
const INJURY_HURT := Color(0.82, 0.62, 0.24)       # ochre
const INJURY_BADLY := Color(0.74, 0.22, 0.15)      # vermilion
const INJURY_RUINED := Color(0.13, 0.09, 0.07)     # lamp-black
const BLEED_HEAVY := Color("#ff4a3a")
const BLEED := Color("#d0483a")
const FRACTURE := Color("#d0a03a")
const PAIN := Color("#c9906a")
const FLASH_IMPACT := Color(0.02, 0.015, 0.01)     # the screen's edges when a blow lands
const FLASH_HURT := Color(0.6, 0.02, 0.0)          # and when you are near death

## Vellum and ink: the leaf the body is drawn on, the breath bar, and the parchment map (M).
const VELLUM := Color(0.62, 0.54, 0.38, 0.9)
const VELLUM_EDGE := Color(0.42, 0.34, 0.2)
const LEAF_STAIN := 0.45           # how far a boss's colour stains the vellum his wounds are drawn on
const BOSS_NAME_LIGHT := 0.3       # how much a boss's colour is lightened for his name
const FIGURE_INK := Color(0.17, 0.11, 0.07)
const BREATH_FILL := Color(0.74, 0.67, 0.5)        # pale vellum, not a bright yellow
const BREATH_BACK := Color(0.16, 0.12, 0.08, 0.9)
const MAP_PAPER := Color("#c2b186")
const MAP_FRAME := Color("#5a4a30")
const MAP_LABEL_BACK := Color(0.76, 0.69, 0.53, 0.8)
const MAP_INK := Color("#2e2416")
const MAP_YOU := Color("#f2e9d0")
## Tile kind -> its colour on the map.
const MAP_TILES := [Color("#b3a274"), Color("#c7b68a"), Color("#a88c5e"), Color("#a39c8e"), Color("#3a3128"), Color("#4a3524"), Color("#6f7a4c"), Color("#8fa8ae"),
	Color("#909a62"), Color("#5f7f8c"), Color("#6a5f50"), Color("#9a8a62"), Color("#b0a898"), Color("#7a2a1c"), Color("#a8a060"), Color("#77736a"), Color("#7d6a48")]

## What the camp's small pictures (CampPictures) are made of.
const MATERIAL_WOOD := Color(0.42, 0.28, 0.16)
const MATERIAL_WOOD_LIGHT := Color(0.6, 0.42, 0.24)
const MATERIAL_WOOD_DARK := Color(0.26, 0.17, 0.1)
const MATERIAL_IRON := Color(0.46, 0.47, 0.5)
const MATERIAL_IRON_DARK := Color(0.2, 0.21, 0.23)
const MATERIAL_FIRE := Color(0.98, 0.5, 0.12)
const MATERIAL_FLAME := Color(1.0, 0.85, 0.35)
const MATERIAL_LEAF := Color(0.34, 0.55, 0.24)
const MATERIAL_LEAF_DARK := Color(0.2, 0.36, 0.15)
const MATERIAL_SOIL := Color(0.28, 0.19, 0.11)
const MATERIAL_PARCHMENT := Color(0.86, 0.78, 0.6)
const MATERIAL_WAX := Color(0.7, 0.14, 0.12)
const MATERIAL_GOLD := Color(0.86, 0.69, 0.3)
const MATERIAL_CLAY := Color(0.66, 0.4, 0.26)
const MATERIAL_LINEN := Color(0.8, 0.74, 0.6)
const MATERIAL_SKY := Color(0.86, 0.84, 0.68)
const MATERIAL_CLOAK := Color("6e7378")            # the grey cloak of the company
const MATERIAL_SKIN := Color("c89a72")
const PICTURE_INK := Color(0.09, 0.06, 0.04, 0.85)   # the pen every solid shape is inked round with

## Shades laid under things so they read: a tray under a grid, a backing under a meter, an outline round text.
const SHADE_TRAY := Color(0.05, 0.04, 0.03, 0.55)
const SHADE_BAR := Color(0, 0, 0, 0.5)
const SHADE_BACKING := Color(0, 0, 0, 0.55)
const SHADE_ARROW := Color(0, 0, 0, 0.8)
const OUTLINE := Color(0, 0, 0, 0.85)
const CROSSHAIR := Color(1, 1, 1, 0.55)

## The test arena's own HUD (scenes/arena_hud.gd).
const ARENA_HEALTH := Color(0.62, 0.1, 0.07, 0.9)
const ARENA_BREATH := Color(0.78, 0.7, 0.32, 0.9)

## The colours a shield is painted in for the gear check (scenes/gear_check.gd).
const SHIELD_PAINTS := [Color("6b4a2b"), Color("d8d2c4"), Color("2f4a7a")]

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


## The vellum a body is drawn on, stained with a boss's colour if he has one (transparent: plain).
static func leaf(tint: Color) -> Color:
	if tint.a <= 0.0:
		return VELLUM
	var stained := VELLUM.lerp(tint, LEAF_STAIN)
	stained.a = VELLUM.a
	return stained


## A boss's name in his own colour, made light enough to read over the dark.
static func boss_name(colour: Color) -> Color:
	return colour.lightened(BOSS_NAME_LIGHT)
