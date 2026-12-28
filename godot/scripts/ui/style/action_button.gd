class_name ActionButton
extends Button
## The one bright button on a screen. When it can't be used, `block` says why
## on the button itself, so the player never has to guess. A `note` is a second
## line under its words: where a launch goes, what it costs.

@export var big: bool = false

var reason: String = ""
var note: String = "":
	set(value):
		note = value
		_paint()


func _init() -> void:
	theme_type_variation = &"PrimaryButton"
	focus_mode = Control.FOCUS_NONE


func block(why: String) -> void:
	reason = why
	disabled = true
	_paint()


func unblock() -> void:
	reason = ""
	disabled = false
	_paint()


func _paint() -> void:
	if disabled and not reason.is_empty():
		theme_type_variation = &"BlockedButton"
	elif note.is_empty():
		theme_type_variation = &"PrimaryButton"
	else:
		theme_type_variation = &"PrimaryLaunch" if big else &"PrimaryNote"
	queue_redraw()


func _draw() -> void:
	var words: String = note if reason.is_empty() else reason
	if words.is_empty():
		return
	var font: Font = get_theme_font(&"font", &"Label")
	var size_px: int = UiStyle.SMALL
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var at := Vector2(roundf((size.x - wide) * 0.5), size.y - 13.0)
	if is_pressed() and reason.is_empty():
		at.y += UiStyle.LEDGE
	var colour: Color = UiStyle.INK if reason.is_empty() else UiStyle.WARN_TEXT
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, colour)
