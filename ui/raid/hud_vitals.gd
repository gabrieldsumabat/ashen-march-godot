class_name HudVitals
extends RefCounted
## What a HUD shows you of yourself and of the man before you, drawn the same wherever you fight
## (the raid's HUD, the tutorial's): the edges of the screen when you are hit or near death, the
## figure of your body on its leaf of vellum with what is wrong written beside it, your breath as
## a long bar along the bottom of the screen, and the man under your crosshair, named, with the
## figure of his body. Each draws on the HUD it is given (hud: a Control the size of the screen).

# The edges of the screen when you are hit or near death.
const IMPACT_EDGE := 120.0
const IMPACT_ALPHA := 0.45
const HURT_EDGE := 90.0
const HURT_ALPHA := 0.5
const HURT_LOW_FROM := 0.6   # the share of your health gone before the edges redden of themselves
const HURT_LOW_ALPHA := 0.8

# Bottom left: the figure of your body, and what is wrong beside it.
const LEFT := 40.0
const FIGURE_SCALE := 1.25
const FIGURE_LIFT := 54.0
const BESIDE_GAP := 14.0
const FIRST_LINE := 16.0
const LINE_STEP := 22.0
const BAR_AT_LIFT := 112.0     # the plain health bar, for a player with no body yet
const BAR_SIZE := Vector2(300, 12)
const BAR_NAME_LIFT := 122.0
const BAR_ICON_GAP := 16.0
const HURT_BAR_LOW := 0.3      # below this share of health the plain bar is red

# Bottom middle: the breath bar.
const BREATH_WIDE := 520.0
const BREATH_HIGH := 16.0
const BREATH_LIFT := 52.0
const BREATH_FRAME := 4.0
const BREATH_LOW := 0.25
const BREATH_CAP := Vector2(7, 9)   # half the width and height of the lozenge at each end

# Top left: the man under your crosshair.
const FOE_AT := Vector2(40, 64)   # where his figure stands
const FOE_SCALE := 1.0
const FOE_SEEN_FROM := 22.0
const FOE_AIM := 0.92             # how nearly dead ahead he must be (the dot of the look and the line to him)
const FOE_CHEST := 1.2            # metres up from his feet: where the aim is taken
const FOE_NAME_ABOVE := 8.0
const FOE_LINE_STEP := 20.0
const PARTY_NAME_AT := Vector2(-180, 96)   # a man of your party: his name only, from the middle of the screen
const PULSE_RATE := 8.0


## Text with a dark outline, so it reads against bright sky and dark wood alike.
static func text(hud: Control, font: Font, pos: Vector2, words: String, align: HorizontalAlignment, width: float, px: int, col: Color) -> void:
	UiKit.outlined(hud, font, pos, words, align, width, px, col, 5 if px >= 16 else 4, Color(Palette.OUTLINE, Palette.OUTLINE.a * col.a))


## How far a wound's mark has beaten, 0 to 1, by the HUD's own clock.
static func pulse(beat: float) -> float:
	return 0.5 + 0.5 * sin(beat * PULSE_RATE)


static func hurt_edges(hud: Control, p: Player) -> void:
	if p.impact_flash > 0.01:
		_edges(hud, Color(Palette.FLASH_IMPACT, p.impact_flash * IMPACT_ALPHA), IMPACT_EDGE)
	var low := 1.0 - p.health / p.max_health
	var a := maxf(p.hurt_flash * HURT_ALPHA, maxf(0.0, low - HURT_LOW_FROM) * HURT_LOW_ALPHA)
	if a > 0.01:
		_edges(hud, Color(Palette.FLASH_HURT, a), HURT_EDGE)


static func _edges(hud: Control, col: Color, edge: float) -> void:
	var size := hud.size
	hud.draw_rect(Rect2(0, 0, size.x, edge), col)
	hud.draw_rect(Rect2(0, size.y - edge, size.x, edge), col)
	hud.draw_rect(Rect2(0, 0, edge, size.y), col)
	hud.draw_rect(Rect2(size.x - edge, 0, edge, size.y), col)


## The figure of your body on its leaf of vellum, your weapon's name and what is wrong with you
## beside it, worst first: your wounds, then whatever else the HUD knows of (more: [words, colour]
## each). No numbers. A player with no body yet has a plain bar.
static func body(hud: Control, font: Font, p: Player, beat: float, more: Array = []) -> void:
	var size := hud.size
	if p.body == null:
		var at := Vector2(LEFT, size.y - BAR_AT_LIFT)
		var col := Palette.HEALTH if p.health > p.max_health * HURT_BAR_LOW else Palette.BAD
		Icons.draw(hud, "cross", at + Vector2(-BAR_ICON_GAP, BAR_SIZE.y * 0.5), 14.0, col)
		hud.draw_rect(Rect2(at - Vector2(2, 2), BAR_SIZE + Vector2(4, 4)), Palette.SHADE_BAR)
		hud.draw_rect(Rect2(at, Vector2(BAR_SIZE.x * clampf(p.health / p.max_health, 0.0, 1.0), BAR_SIZE.y)), col)
		text(hud, font, Vector2(LEFT, size.y - BAR_NAME_LIFT), p.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.TEXT_DIM)
		return
	var top := size.y - FIGURE_LIFT - (BodyFigure.SIZE.y + BodyFigure.MARGIN) * FIGURE_SCALE
	var at := Vector2(LEFT + BodyFigure.MARGIN * FIGURE_SCALE, top)
	BodyFigure.draw_leaf(hud, at, FIGURE_SCALE)
	BodyFigure.draw_figure(hud, p.body, at, FIGURE_SCALE, pulse(beat))
	var beside := at.x + (BodyFigure.SIZE.x + BodyFigure.MARGIN) * FIGURE_SCALE + BESIDE_GAP
	var sy := top + FIRST_LINE
	text(hud, font, Vector2(beside, sy), p.weapon_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.TEXT_DIM)
	for s: Array in BodyFigure.states(p.body) + more:
		sy += LINE_STEP
		text(hud, font, Vector2(beside, sy), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, s[1])


## Your breath: a long bar along the bottom of the screen, in the middle, ruled round in ink and
## capped at each end like the clasp of a book.
static func breath(hud: Control, p: Player) -> void:
	var size := hud.size
	var bar := Rect2(size.x * 0.5 - BREATH_WIDE * 0.5, size.y - BREATH_LIFT, BREATH_WIDE, BREATH_HIGH)
	var frac := clampf(p.stamina / p.max_stamina, 0.0, 1.0)
	var clasp := Palette.VELLUM_EDGE.lightened(0.25)
	hud.draw_rect(bar.grow(BREATH_FRAME), Palette.SHADE_BACKING)
	hud.draw_rect(bar, Palette.BREATH_BACK)
	hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), Palette.BREATH_FILL if frac > BREATH_LOW else Palette.INJURY_BADLY)
	hud.draw_rect(bar.grow(BREATH_FRAME), clasp, false, 2.0)
	for end: float in [bar.position.x - BREATH_FRAME, bar.end.x + BREATH_FRAME]:
		var c := Vector2(end, bar.position.y + bar.size.y * 0.5)
		hud.draw_colored_polygon(PackedVector2Array([c + Vector2(-BREATH_CAP.x, 0), c + Vector2(0, -BREATH_CAP.y), c + Vector2(BREATH_CAP.x, 0), c + Vector2(0, BREATH_CAP.y)]), clasp)


## The living fighter most nearly dead ahead of you, or null: within `within` metres, and nearer
## the middle of your view than `aim` (the dot of your look and the line to his chest).
static func under_crosshair(p: Player, within := FOE_SEEN_FROM, aim := FOE_AIM) -> Fighter:
	var best: Fighter = null
	var best_dot := aim
	for f in p.get_tree().get_nodes_in_group("fighters"):
		if f == p or f.dead:
			continue
		var to: Vector3 = (f.global_position + Vector3.UP * FOE_CHEST) - p.cam.global_position
		var dot := (-p.cam.global_transform.basis.z).dot(to.normalized())
		if to.length() < within and dot > best_dot:
			best_dot = dot
			best = f
	return best


## The man under your crosshair, top left: his name and his side in its colour, and the figure of
## his body as yours is drawn, so you can choose where to strike. A man of your own party is only
## named. faction_of: (Fighter) -> the side he is of ("" for none).
static func foe(hud: Control, font: Font, p: Player, beat: float, faction_of: Callable) -> void:
	var best := under_crosshair(p)
	if best == null:
		return
	if best is Raider and (best as Raider).avatar_of >= 0:
		text(hud, font, Vector2(hud.size.x * 0.5, 0) + PARTY_NAME_AT, best.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.player((best as Raider).avatar_of))
		return
	var faction := str(faction_of.call(best))
	var col := Palette.faction(faction)
	var own: Color = best.get_meta("boss_colour", Color(0, 0, 0, 0))   # a gang boss's own colour (Muster.look)
	var at := Vector2(FOE_AT.x + BodyFigure.MARGIN * FOE_SCALE, FOE_AT.y)
	var side := str(best.get_meta("side_name", ""))   # his gang's own name, else his side's (Muster)
	if side == "":
		side = FactionDb.faction_name(faction)
	text(hud, font, Vector2(FOE_AT.x, FOE_AT.y - BodyFigure.MARGIN * FOE_SCALE - FOE_NAME_ABOVE), "%s  ·  %s" % [best.display_name, side], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.BODY, Palette.boss_name(own) if own.a > 0.0 else col)
	if best.body == null:
		return
	BodyFigure.draw_leaf(hud, at, FOE_SCALE, own)
	BodyFigure.draw_figure(hud, best.body, at, FOE_SCALE, pulse(beat), true)
	var sy := at.y + FIRST_LINE
	var beside := at.x + (BodyFigure.SIZE.x + BodyFigure.MARGIN) * FOE_SCALE + BESIDE_GAP
	for s in BodyFigure.states(best.body):
		text(hud, font, Vector2(beside, sy), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TextSize.COMPACT, s[1])
		sy += FOE_LINE_STEP
