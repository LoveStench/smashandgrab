class_name LicencesScreen
extends Control
## The Licences screen (CLAUDE.md, Draft 31): every third-party credit and
## licence text from data/licences.json (built from the asset manifest), the
## in-house count, and the Godot engine's licence and components. Up/Down
## and Page Up/Down scroll; Esc or BACK closes. Placeholder UI.

signal closed

const LINE_STEP := 40
const PAGE_STEP := 300

var cue_at := Vector2.ZERO

@onready var _scroll: ScrollContainer = $Scroll
@onready var _text: Label = $Scroll/Text
@onready var _back: Button = $Back


func _ready() -> void:
	_back.pressed.connect(close)


## Shows `data` (GameData.licences()) with the engine's own licence.
func open(data: Dictionary) -> void:
	_text.text = LicenceList.display_text(
		data,
		Engine.get_license_text(),
		Engine.get_copyright_info(),
	)
	_scroll.scroll_vertical = 0


func text() -> String:
	return _text.text


func scroll_position() -> int:
	return _scroll.scroll_vertical


func close() -> void:
	CueBus.play(&"ui_select", cue_at)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("ui_down"):
		_scroll.scroll_vertical += LINE_STEP
	elif event.is_action_pressed("ui_up"):
		_scroll.scroll_vertical -= LINE_STEP
	elif event.is_action_pressed("ui_page_down"):
		_scroll.scroll_vertical += PAGE_STEP
	elif event.is_action_pressed("ui_page_up"):
		_scroll.scroll_vertical -= PAGE_STEP
	else:
		return
	get_viewport().set_input_as_handled()
