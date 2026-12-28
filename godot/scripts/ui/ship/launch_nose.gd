class_name LaunchNose
extends Button
## The way to the LAUNCH BAY: the nose of the ship on the MOTHERSHIP, and the one
## bright button there. Only the nose itself takes a click, not its corners.

const WORDS: Array[String] = ["LAUNCH", "BAY"]
const NOTE := "Dress, then fire  [ENTER]"


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	flat = true
	for state: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for change: Signal in [mouse_entered, mouse_exited, button_down, button_up]:
		change.connect(queue_redraw)


func _has_point(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at, shape(0.0))


## The nose, `down` pixels lower.
func shape(down: float) -> PackedVector2Array:
	var tall: float = size.y - UiStyle.LEDGE
	return PackedVector2Array(
		[
			Vector2(0, down),
			Vector2(roundf(size.x * 0.78), down),
			Vector2(size.x, roundf(tall * 0.38) + down),
			Vector2(size.x, roundf(tall * 0.62) + down),
			Vector2(roundf(size.x * 0.78), tall + down),
			Vector2(0, tall + down),
		]
	)


func _draw() -> void:
	var sunk: float = UiStyle.LEDGE if is_pressed() else 0.0
	draw_colored_polygon(shape(UiStyle.LEDGE), UiStyle.BRAND_LEDGE)
	draw_colored_polygon(shape(sunk), UiStyle.BRAND_HOVER if is_hovered() else UiStyle.BRAND)
	var title: Font = get_theme_font(&"font", &"TitleL")
	for k: int in WORDS.size():
		var at := Vector2(18, 42 + 30 * k + sunk)
		draw_string(title, at, WORDS[k], 0, -1, UiStyle.TITLE_L, UiStyle.INK)
	var small: Font = get_theme_font(&"font", &"Label")
	draw_string(small, Vector2(18, 96 + sunk), NOTE, 0, -1, UiStyle.SMALL, UiStyle.INK)
