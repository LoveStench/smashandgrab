class_name CompanySign
extends Control
## The slanted sign at the top of a screen. Plain, it is worn steel with the
## screen's name (Draft 96). With an aisle it is a department: a steel tab with
## the number, then the name on the character's accent colour.

const SLANT := 10.0
const TAB := 84.0
const PAD := 24.0

@export var title: String = "":
	set(value):
		title = value
		update_minimum_size()
		queue_redraw()
@export var aisle: int = 0:
	set(value):
		aisle = value
		update_minimum_size()
		queue_redraw()
@export var accent: Color = UiStyle.STEEL:
	set(value):
		accent = value
		queue_redraw()
@export var title_size: int = UiStyle.TITLE_L


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	var wide: float = _font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	return Vector2(ceilf(wide) + PAD * 2.0 + _start(), title_size + 20.0)


func _draw() -> void:
	var tall: float = size.y - UiStyle.LEDGE
	draw_colored_polygon(slab(0.0, UiStyle.LEDGE, size.x, tall), Color.BLACK)
	var plain: bool = accent == UiStyle.STEEL
	if plain:
		Steel.plate(self, Rect2(0, 0, size.x, tall), SLANT, SLANT)
	else:
		draw_colored_polygon(slab(0.0, 0.0, size.x, tall), accent)
	var base: float = roundf(tall * 0.5 + title_size * 0.36)
	var at := Vector2(_start() + PAD, base)
	var ink: Color = UiStyle.PAPER if plain else UiStyle.INK
	draw_string(_font(), at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, ink)
	if aisle > 0:
		_draw_tab(tall)


func _draw_tab(tall: float) -> void:
	Steel.plate(self, Rect2(0, 0, TAB, tall), SLANT, SLANT)
	var text: Font = get_theme_font(&"font", &"Label")
	var number: String = str(aisle)
	draw_string(text, Vector2(20, 17), "AISLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiStyle.PAPER)
	var at := Vector2(28, tall - 7.0)
	draw_string(_font(), at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.TITLE_M, UiStyle.PAPER)


func _start() -> float:
	return TAB if aisle > 0 else 0.0


func _font() -> Font:
	return get_theme_font(&"font", &"TitleM")


## A block leaning right by SLANT, inside `wide`.
static func slab(x: float, y: float, wide: float, tall: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(x + SLANT, y),
			Vector2(x + wide, y),
			Vector2(x + wide - SLANT, y + tall),
			Vector2(x, y + tall),
		]
	)
