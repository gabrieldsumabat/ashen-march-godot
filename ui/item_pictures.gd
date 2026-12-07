class_name ItemPictures
extends RefCounted
## Every item's picture. A thing with a forged model (every weapon, shield and piece of armour) is
## shown as a photograph of that model (tools/bake_item_pictures.gd, assets/ui/items/<id>.png), so
## what is in the stash is the thing you will hold. Everything else (a loaf, a sack, a ring) is an
## icon of the game-icons.net set (tools/make_item_icons.gd, assets/ui/icons/<id>.png; credited in
## assets/CREDITS.md), a white shape drawn in the item's own colour over its shadow.

const PHOTOS := "res://assets/ui/items/%s.png"
const ICONS := "res://assets/ui/icons/%s.png"
const SHOWS_AT := 0.62   # how bright an icon must be to read on a dark tile
const STEEL := Color("#a3a9af")   # an icon's colour unless TINTS names another
const ICON_SIDE := 0.84  # of the picture's shorter side
const SHADOW := Color(0, 0, 0, 0.6)
const SHADOW_OFFSET := Vector2(1.5, 2.0)
const LIFT_TOWARD := Color("#e8dcc6")
## item id -> the colour its icon is drawn in
const TINTS := {
	"sack": "#9c8a66", "satchel": "#6b4a2b", "rucksack": "#5a4a34", "pack_frame": "#4a3a2a", "rope_belt": "#a08a58",
	"leather_belt": "#5a3d25", "pouch_belt": "#3a2a1c", "baldric": "#2a1f16", "turnip": "#c8b8c0", "salt_pork": "#9a5a4a",
	"venison": "#7a3a34", "grain": "#b39a5e", "honey": "#c89a3a", "timber": "#7a5632", "nails": "#70757a",
	"iron_ingot": "#5f656b", "cloth": "#c9c0a6", "rope": "#a08a58", "herbs": "#6f8a4a", "leather": "#6a4a2e",
	"pitch": "#1c1814", "charcoal": "#2a2826", "tallow": "#cdbf96", "flint": "#5a5a58", "wheel": "#5a4026",
	"coin": "#b9b9b0", "tally": "#8a6a42", "silver_ring": "#c9c9c0", "rosary": "#6b4a2b", "comb": "#e0d8c0",
	"amber": "#c8862a", "candlestick": "#8a8f94", "goblet": "#c9c9c0", "spice": "#7a3b20", "saffron": "#c8641e",
	"silk": "#7b2f4a", "reliquary": "#b89a3e", "psalter": "#2a3f5a", "chalice": "#c8a83a", "gold_cross": "#c8a83a",
	"silver_dish": "#c9c9c0", "tapestry": "#5a2a3a", "dispatch": "#d8cfae", "writ": "#d8cfae",
	"cart_frame": "#8a6238", "cart_axle": "#6e5a40", "cart_wheels": "#6a4a2c", "cart_fittings": "#80868c",
}

static var _photos := {}   # item id -> its photograph, or null
static var _icons := {}    # item id -> its icon, or null


## The photograph of an item's forged model, or null for an item that has none.
static func photograph(item_id: String) -> Texture2D:
	if not _photos.has(item_id):
		var path := PHOTOS % item_id
		_photos[item_id] = load(path) if ResourceLoader.exists(path) else null
	return _photos[item_id]


## The icon of an item that has no forged model, or null for an item that has none.
static func icon(item_id: String) -> Texture2D:
	if not _icons.has(item_id):
		var path := ICONS % item_id
		_icons[item_id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[item_id]


## The colour an icon is drawn in: the item's own, lifted until it shows on a dark tile.
static func shown_in(own: Color) -> Color:
	var lifted := own.lerp(LIFT_TOWARD, 0.3)
	return lifted if lifted.v >= SHOWS_AT else Color.from_hsv(lifted.h, lifted.s * 0.8, SHOWS_AT)


## Draws the item's picture to fill r. rotated: the item lies on its side in the grid.
static func draw(ci: CanvasItem, item_id: String, r: Rect2, rotated := false) -> void:
	var photo := photograph(item_id)
	if photo:
		if rotated:
			ci.draw_set_transform(r.position + Vector2(r.size.x, 0), PI / 2.0, Vector2.ONE)
			ci.draw_texture_rect(photo, Rect2(Vector2.ZERO, Vector2(r.size.y, r.size.x)), false)
		else:
			ci.draw_texture_rect(photo, r, false)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var shape := icon(item_id)
	if shape:
		var side := minf(r.size.x, r.size.y) * ICON_SIDE
		var at := Rect2(r.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		ci.draw_texture_rect(shape, Rect2(at.position + SHADOW_OFFSET, at.size), false, SHADOW)
		ci.draw_texture_rect(shape, at, false, shown_in(Color(TINTS.get(item_id, STEEL))))
