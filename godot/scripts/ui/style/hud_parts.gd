class_name HudParts
extends RefCounted
## What the raid HUD is made of (docs/ui-style.md §7): a dark plate in a thin
## steel frame, a bar, a bold arrow, and words in one font.

const BAR_BACK := Color("0c0a0e")
const STEEL := Color("7e848e")
const STEEL_LIGHT := Color("b0b6c0")
const STEEL_DARK := Color("3a3e46")
const ARROW := Vector2(26, 24)
const ARROW_EDGE := 2.0
## How far back the notch in an arrow reaches, as a share of its length.
const NOTCH := 0.3
const OUTLINE := 4


static func plate(on: CanvasItem, box: Rect2) -> void:
	on.draw_style_box(ThemeDB.get_project_theme().get_stylebox(&"panel", &"HudPlate"), box)


## `trail` is the share just lost, still showing in white.
static func bar(
	on: CanvasItem,
	box: Rect2,
	share: float,
	colour: Color,
	trail: float = 0.0,
) -> void:
	on.draw_rect(box, STEEL_DARK)
	var well: Rect2 = box.grow(-1.0)
	on.draw_rect(well, BAR_BACK)
	if trail > share:
		on.draw_rect(_part(well, trail), RaidPalette.HEALTH_LAG)
	var fill: Rect2 = _part(well, share)
	if fill.size.x < 1.0:
		return
	on.draw_rect(fill, colour)
	on.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2)), Color(1, 1, 1, 0.28))
	var foot := Vector2(fill.position.x, fill.end.y - 3.0)
	on.draw_rect(Rect2(foot, Vector2(fill.size.x, 3)), Color(0, 0, 0, 0.25))


## How many pixels of a `width` wide bar are filled: while this stays the same the
## bar looks the same, and need not be drawn again.
static func filled(width: float, share: float) -> int:
	return roundi((width - 2.0) * clampf(share, 0.0, 1.0))


static func _part(well: Rect2, share: float) -> Rect2:
	return Rect2(well.position, Vector2(roundf(well.size.x * clampf(share, 0.0, 1.0)), well.size.y))


## A solid arrow with a black edge, its middle at `at`. No box behind it.
static func arrow(
	on: CanvasItem,
	at: Vector2,
	ahead: Vector2,
	colour: Color,
	area: Vector2 = ARROW,
) -> void:
	var shape: PackedVector2Array = arrow_shape(at.round(), ahead, area)
	for edge: PackedVector2Array in Geometry2D.offset_polygon(
		shape,
		ARROW_EDGE,
		Geometry2D.JOIN_MITER,
	):
		on.draw_colored_polygon(edge, UiStyle.INK)
	on.draw_colored_polygon(shape, colour)


static func arrow_shape(at: Vector2, ahead: Vector2, area: Vector2) -> PackedVector2Array:
	var side: Vector2 = ahead.orthogonal() * area.y * 0.5
	var tail: Vector2 = at - ahead * area.x * 0.5
	return PackedVector2Array(
		[at + ahead * area.x * 0.5, tail + side, tail + ahead * area.x * NOTCH, tail - side]
	)


static func wide(line: String, font_size: int = UiStyle.SMALL) -> float:
	return UiStyle.font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Words with a black outline; `at` is the left, middle or right of the baseline.
static func words(
	on: CanvasItem,
	at: Vector2,
	line: String,
	colour: Color,
	font_size: int = UiStyle.SMALL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	outline: int = OUTLINE,
) -> void:
	var from: Vector2 = at
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		from.x -= wide(line, font_size) * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		from.x -= wide(line, font_size)
	from = from.round()
	var font: Font = UiStyle.font()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	if outline > 0:
		on.draw_string_outline(font, from, line, left, -1, font_size, outline, UiStyle.INK)
	on.draw_string(font, from, line, left, -1, font_size, colour)
