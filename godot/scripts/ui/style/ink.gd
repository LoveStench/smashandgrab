class_name Ink
extends RefCounted
## Brushes for the mothership's drawn screens (Draft 70): words in a box, icons,
## items in their frames, the tracked corner, bars. Everything lands on whole
## pixels. Call them from a _draw.

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const CENTRE := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const FRAMES: Texture2D = preload("res://assets/art/loot/loot_frame.png")
const ICONS: Texture2D = preload("res://assets/art/ui/ui_icons.png")
const CORNER := 14.0


## Words on one line in the middle of `box`, cut off at its end. `kind` is a
## label type of the theme; `px` overrides its size.
static func say(
	on: CanvasItem,
	words: String,
	box: Rect2,
	kind: StringName = &"Label",
	colour: Color = UiStyle.PAPER,
	align: HorizontalAlignment = LEFT,
	px: int = 0,
) -> void:
	var font: Font = UiStyle.font(kind)
	var tall: int = px if px > 0 else size_of(kind)
	var up: float = font.get_ascent(tall)
	var y: float = box.position.y + (box.size.y - up - font.get_descent(tall)) * 0.5 + up
	var at := Vector2(box.position.x, y).round()
	var wide: float = maxf(box.size.x, 1.0)
	draw_line_of(on, font, at, words, align, wide, tall, colour)


static func draw_line_of(
	on: CanvasItem,
	font: Font,
	at: Vector2,
	words: String,
	align: HorizontalAlignment,
	wide: float,
	tall: int,
	colour: Color,
) -> void:
	on.draw_string(font, at, words, align, wide, tall, colour)


## Words over several lines from the top of `box`; returns how tall they are.
static func wrap(
	on: CanvasItem,
	words: String,
	box: Rect2,
	kind: StringName = &"Label",
	colour: Color = UiStyle.PAPER,
	align: HorizontalAlignment = LEFT,
	lines: int = 2,
) -> float:
	var font: Font = UiStyle.font(kind)
	var tall: int = size_of(kind)
	var at := Vector2(box.position.x, box.position.y + font.get_ascent(tall)).round()
	on.draw_multiline_string(font, at, words, align, box.size.x, tall, lines, colour)
	var full: float = font.get_multiline_string_size(words, align, box.size.x, tall, lines).y
	return full


static func size_of(kind: StringName) -> int:
	return ThemeDB.get_project_theme().get_font_size(&"font_size", kind)


static func wide(words: String, kind: StringName = &"Label", px: int = 0) -> float:
	var tall: int = px if px > 0 else size_of(kind)
	return ceilf(UiStyle.font(kind).get_string_size(words, LEFT, -1, tall).x)


static func icon_side(id: String) -> int:
	return UiIcons.FRAME if UiIcons.has(id) else LootIcons.FRAME


## An icon by name, interface or loot, `zoom` times its size, centred on `at`.
static func icon(
	on: CanvasItem,
	id: String,
	at: Vector2,
	zoom: float = 2.0,
	tint: Color = Color.WHITE,
) -> void:
	if not UiIcons.has(id):
		loot(on, LootIcons.frame(id), at, zoom, tint)
		return
	var side: int = UiIcons.FRAME
	var box := Rect2((at - Vector2.ONE * side * zoom * 0.5).round(), Vector2.ONE * side * zoom)
	var from := Rect2(UiIcons.NAMES.find(id) * side, 0, side, side)
	on.draw_texture_rect_region(ICONS, box, from, tint)


## A loot icon by its frame, from the sheet drawn at that size, centred on `at`.
static func loot(
	on: CanvasItem,
	frame: int,
	at: Vector2,
	zoom: float = 2.0,
	tint: Color = Color.WHITE,
) -> void:
	var side: float = LootIcons.FRAME * zoom
	var box := Rect2((at - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side)
	var step: int = LootIcons.step(zoom)
	var from: Rect2 = LootIcons.region(frame, step)
	on.draw_texture_rect_region(LootIcons.SHEETS[step], box, from, tint)


## An item in the frame that says what it is and how rare, centred on `at`: 40 px
## at 2, 60 px at 3.
static func item(
	on: CanvasItem,
	def: ItemDef,
	catalog: ItemCatalog,
	at: Vector2,
	zoom: float = 2.0,
	alpha: float = 1.0,
) -> void:
	var side: float = ItemLook.FRAME * zoom
	var frame := Rect2((at - Vector2.ONE * side * 0.5).round(), Vector2.ONE * side)
	var tint := Color(Rarity.color(def.tier), alpha)
	on.draw_texture_rect_region(FRAMES, frame, ItemLook.region(ItemLook.shape(def)), tint)
	loot(on, ItemLook.icon_frame(def, catalog), at, zoom, Color(1, 1, 1, alpha))


## A gun's own picture centred on `at`. False if it has none.
static func gun(
	on: CanvasItem,
	weapon: String,
	at: Vector2,
	zoom: float,
	tint: Color = Color.WHITE,
) -> bool:
	var frame: int = GunLooks.NAMES.find(weapon)
	if frame < 0:
		return false
	var shown: Vector2 = Vector2(GunLooks.SIZE) * zoom
	var step: int = clampi(roundi(zoom), 1, GunLooks.SHEETS.size())
	var box := Rect2((at - shown * 0.5).round(), shown)
	on.draw_texture_rect_region(GunLooks.SHEETS[step], box, GunLooks.region(frame, step), tint)
	return true


## The yellow corner of a thing you track.
static func corner(on: CanvasItem, at: Vector2, side: float = CORNER) -> void:
	on.draw_colored_polygon(
		PackedVector2Array([at, at + Vector2(side, 0), at + Vector2(0, side)]),
		UiStyle.BRAND,
	)


static func bar(
	on: CanvasItem,
	box: Rect2,
	share: float,
	fill: Color,
	back: Color = UiStyle.SHADOW,
) -> void:
	on.draw_rect(box, back)
	var long: float = roundf(box.size.x * clampf(share, 0.0, 1.0))
	on.draw_rect(Rect2(box.position, Vector2(long, box.size.y)), fill)


## A frame `thick` px wide, drawn inside `box`.
static func edge(on: CanvasItem, box: Rect2, colour: Color, thick: float = 2.0) -> void:
	on.draw_rect(Rect2(box.position, Vector2(box.size.x, thick)), colour)
	on.draw_rect(Rect2(box.position.x, box.end.y - thick, box.size.x, thick), colour)
	on.draw_rect(Rect2(box.position, Vector2(thick, box.size.y)), colour)
	on.draw_rect(Rect2(box.end.x - thick, box.position.y, thick, box.size.y), colour)


## The bits icon and a number after it, from the left of `box` or, for RIGHT, up
## to its end. The number is in the large figures or the small.
static func bits(
	on: CanvasItem,
	words: String,
	box: Rect2,
	large: bool,
	colour: Color = UiStyle.BITS,
	align: HorizontalAlignment = LEFT,
) -> void:
	var kind: StringName = &"LargeText" if large else &"Label"
	var full: float = bits_wide(words, large)
	var x: float = box.position.x
	if align == RIGHT:
		x = box.end.x - full
	elif align == CENTRE:
		x += roundf((box.size.x - full) * 0.5)
	icon(on, "bits", Vector2(x + 8.0, box.get_center().y), 1.0)
	say(on, words, Rect2(x + 20.0, box.position.y, full, box.size.y), kind, colour)


static func bits_wide(words: String, large: bool) -> float:
	return 20.0 + wide(words, &"LargeText" if large else &"Label")
