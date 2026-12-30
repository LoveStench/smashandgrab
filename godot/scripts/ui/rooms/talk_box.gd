class_name TalkBox
extends Control
## Somebody close up, and what they say (Draft 94): the picture on the left, their
## words on paper, one button. The words appear as they are said; a click finishes
## a line, the button (or Enter) goes on, and on the last line it does the deed it
## names. It never asks anything: you do not speak.

signal ended

const PAPER := Rect2(264, 396, 664, 130)
const PORTRAIT_AT := Vector2(40, 284)
const NAME := Rect2(286, 406, 440, 26)
const WORDS := Rect2(286, 434, 440, 60)
const CHIPS := Vector2(286, 494)
## With a reward to show the paper is this much taller, so the words have room over it.
const PAY_ROOM := 52.0
const GO := Rect2(746, 452, 164, 48)
const LETTERS_A_SECOND := 60.0
const DIM := Color(0.0, 0.0, 0.0, 0.55)

var npc: String = ""
var _name: String = ""
var _lines := PackedStringArray()
var _at: int = 0
var _said: float = 0.0
var _last_word: String = "LEAVE"
var _does: Callable
## What was just paid, or null.
var _paid: QuestNotice
var _catalog: ItemCatalog
var _words: Label
var _go: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_words = ScreenParts.styled(self, "", &"LargeText", true)
	_words.add_theme_constant_override("line_spacing", -4)
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_go = ScreenParts.button(self, "", go_on, &"PrimaryButton")
	_go.position = GO.position
	_go.size = GO.size
	hide()


## Says `lines`; the button on the last one reads `last_word` and calls `does`
## (then the talk ends, unless `does` said something more).
func say(
	who: NpcDef,
	lines: PackedStringArray,
	last_word: String,
	does: Callable = Callable(),
) -> void:
	npc = who.id
	_name = who.name
	_lines = lines
	_last_word = last_word
	_does = does
	_paid = null
	_at = 0
	_place_words()
	show()
	_show_line()


## Puts what `notice` brought under the words.
func show_pay(notice: QuestNotice, catalog: ItemCatalog) -> void:
	_paid = notice
	_catalog = catalog
	_place_words()


## How far the top of the paper stands over its usual place.
func _up() -> float:
	return PAY_ROOM if _paid != null else 0.0


## Where the words may be: all the way down to the reward, if there is one.
func words_box() -> Rect2:
	var top := Vector2(0, _up())
	return Rect2(WORDS.position - top, WORDS.size + top)


## How tall the words are, all of them shown.
func words_high() -> float:
	return _words.get_line_count() * (_words.get_line_height() - 4.0)


func _place_words() -> void:
	_words.position = words_box().position
	_words.size = words_box().size
	queue_redraw()


func is_open() -> bool:
	return visible


func words() -> String:
	return _lines[_at] if _at < _lines.size() else ""


func go_button() -> Button:
	return _go


func is_said() -> bool:
	return _words.visible_ratio >= 1.0


func finish_line() -> void:
	_said = words().length()
	_words.visible_ratio = 1.0


func go_on() -> void:
	if _at + 1 < _lines.size():
		_at += 1
		CueBus.play(&"ui_select")
		_show_line()
		return
	var does: Callable = _does
	_does = Callable()
	hide()
	if does.is_valid():
		does.call()
	if not visible:
		ended.emit()


func close() -> void:
	if visible:
		_does = Callable()
		hide()
		ended.emit()


func _show_line() -> void:
	_said = 0.0
	_words.text = words()
	_words.visible_characters = 0
	_words.add_theme_color_override("font_color", CrewFaces.ink(npc))
	_go.text = _last_word if _at + 1 >= _lines.size() else "MORE"
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or is_said():
		return
	var before: int = int(_said)
	_said += delta * LETTERS_A_SECOND
	_words.visible_characters = int(_said)
	if int(_said) >= words().length():
		finish_line()
	if before == 0 and int(_said) > 0:
		CueBus.play(&"talk_line")


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		finish_line()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM)
	var top := Vector2(0, _up())
	var paper := Rect2(PAPER.position - top, PAPER.size + top)
	draw_rect(Rect2(paper.position + Vector2(4, 4), paper.size), UiStyle.SHADOW)
	draw_rect(paper, CrewFaces.paper(npc))
	draw_texture_rect_region(
		CrewFaces.PORTRAITS,
		Rect2(PORTRAIT_AT, CrewFaces.PORTRAIT),
		CrewFaces.portrait(npc),
	)
	Ink.say(self, _name, Rect2(NAME.position - top, NAME.size), &"TitleM", CrewFaces.ink(npc))
	if _paid != null:
		RewardChips.draw(self, CHIPS, _paid, _catalog)
