class_name PriceBurst
extends Control
## The company's yellow star: a price, or a big event in the raid. One on a
## screen at a time, besides the price on a ticket.

@export var big: String = "":
	set(value):
		big = value
		queue_redraw()
@export var small: String = "":
	set(value):
		small = value
		queue_redraw()
@export var big_size: int = UiStyle.TITLE_L:
	set(value):
		big_size = value
		queue_redraw()
@export_range(8, 24) var points: int = 13
@export_range(0.5, 0.95) var inner: float = 0.84

const RIM := 4.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_colored_polygon(star(size, points, inner, 0.0), UiStyle.INK)
	draw_colored_polygon(star(size, points, inner, RIM), UiStyle.BRAND)
	var title: Font = get_theme_font(&"font", &"TitleM")
	var text: Font = get_theme_font(&"font", &"Label")
	var lift: float = 0.0 if small.is_empty() else 7.0
	var base: float = roundf(size.y * 0.5 + big_size * 0.36 - lift)
	_centred(title, base, big, big_size)
	if not small.is_empty():
		_centred(text, base + 16.0, small, UiStyle.SMALL)


func _centred(font: Font, base: float, words: String, font_size: int) -> void:
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(roundf((size.x - wide) * 0.5), base)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiStyle.INK)


## A star that fills `area`, `inset` pixels in from its edge.
static func star(area: Vector2, tips: int, inner_share: float, inset: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	var half: Vector2 = area * 0.5
	for k: int in tips * 2:
		var reach: float = 1.0 if k % 2 == 0 else inner_share
		var out := Vector2.from_angle(k * PI / tips) * (half - Vector2(inset, inset)) * reach
		made.append((half + out).round())
	return made
