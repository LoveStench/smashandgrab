class_name ActionButton
extends Button
## The one bright button on a screen. When it can't be used, `block` says why
## on the button itself, so the player never has to guess.

var reason: String = ""


func _init() -> void:
	theme_type_variation = &"PrimaryButton"
	focus_mode = Control.FOCUS_NONE


func block(why: String) -> void:
	reason = why
	disabled = true
	theme_type_variation = &"BlockedButton"
	queue_redraw()


func unblock() -> void:
	reason = ""
	disabled = false
	theme_type_variation = &"PrimaryButton"
	queue_redraw()


func _draw() -> void:
	if reason.is_empty():
		return
	var font: Font = get_theme_font(&"font", &"Label")
	var size_px: int = UiStyle.SMALL
	var wide: float = font.get_string_size(reason, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var at := Vector2(roundf((size.x - wide) * 0.5), size.y - 13.0)
	draw_string(font, at, reason, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, UiStyle.WARN_TEXT)
