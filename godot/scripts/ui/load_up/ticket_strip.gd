class_name TicketStrip
extends Control
## The strip along the foot of the LAUNCH BAY (Draft 67). It has one place and says the
## one thing that matters now: the item you point at or picked, on paper, with
## PUT ON and SELL; else what just happened; else what you track and your quest,
## with the button that finishes it.

const LEFT := 14.0
const LINES: Array[float] = [4.0, 22.0, 40.0]

signal put_on
signal sell
signal act

## `sells` for something worth nothing that can still go.
const TOSS := -1

var _paper: bool = false
var _edge: Color = UiStyle.BRAND
var _title: Label
var _chip: Label
var _aside: Label
var _words: Array[Label] = []
var _put_on: Button
var _sell: Button
var _act: Button


func _ready() -> void:
	_title = ScreenParts.styled(self, "", &"PaperTitleS")
	_title.position = Vector2(LEFT, LINES[0])
	_chip = ScreenParts.chip(self, "", UiStyle.BRAND)
	_aside = ScreenParts.styled(self, "", &"PaperText")
	for k: int in 2:
		var line: Label = ScreenParts.styled(self, "", &"PaperText")
		line.clip_text = true
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_words.append(line)
	_put_on = _button("PutOn", "PUT ON", put_on, &"")
	_sell = _button("Sell", "SELL", sell, &"")
	_act = _button("Act", "", act, &"PrimarySmall")


func _button(called: String, words: String, does: Signal, kind: StringName) -> Button:
	var made: Button = ScreenParts.button(self, words, does.emit, kind)
	made.name = called
	made.position.y = 10
	return made


func put_on_button() -> Button:
	return _put_on


func sell_button() -> Button:
	return _sell


func act_button() -> Button:
	return _act


func text() -> String:
	var shown := PackedStringArray()
	for label: Label in [_title, _chip, _aside, _words[0], _words[1]]:
		if label.visible and not label.text.is_empty():
			shown.append(label.text)
	return "\n".join(shown)


## An item on paper. `sells` is what SELL would pay, 0 for no button, TOSS to
## throw it out for nothing.
func show_item(
	title: String,
	chip: String,
	colour: Color,
	aside: String,
	lines: PackedStringArray,
	can_wear: bool,
	sells: int,
) -> void:
	_start(true, UiStyle.BRAND)
	_title.text = title.to_upper()
	_chip.show()
	_chip.text = chip.to_upper()
	ScreenParts.paint_chip(_chip, colour)
	_aside.text = aside
	_say(lines, can_wear, sells, "")


## Several things picked, on paper.
func show_many(title: String, names: String, sells: int) -> void:
	_start(true, UiStyle.BRAND)
	_title.text = title.to_upper()
	_say(PackedStringArray([names, ""]), false, sells, "")


## Words on the plate with a coloured edge. `lead` is a title before the first
## line; `does` the words on the button, "" for none.
func show_plain(lead: String, lines: PackedStringArray, edge: Color, does: String = "") -> void:
	_start(false, edge)
	_title.text = lead.to_upper()
	_title.add_theme_color_override("font_color", edge)
	_say(lines, false, 0, does)


func _start(on_paper: bool, edge: Color) -> void:
	_paper = on_paper
	_edge = edge
	_chip.hide()
	_aside.text = ""
	_title.theme_type_variation = &"PaperTitleS" if on_paper else &"TitleS"
	_title.remove_theme_color_override("font_color")
	_words[0].theme_type_variation = &"PaperText" if on_paper else &""
	_words[1].theme_type_variation = &"PaperMuteText" if on_paper else &"MuteText"
	queue_redraw()


## Places the lines and buttons, and gives the words the room that is left.
func _say(lines: PackedStringArray, can_wear: bool, sells: int, does: String) -> void:
	_put_on.visible = can_wear
	_sell.visible = sells != 0
	_sell.text = "THROW OUT" if sells < 0 else "SELL +%s" % MothershipScreen.group(sells)
	_act.visible = not does.is_empty()
	_act.text = does
	var right: float = size.x - 10.0
	for button: Button in [_act, _sell, _put_on]:
		if button.visible:
			button.size = Vector2(maxf(button.get_combined_minimum_size().x, 100.0), 40)
			right -= button.size.x
			button.position.x = right
			right -= 6.0
	_title.clip_text = false
	_title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_title.reset_size()
	var after: float = _title.position.x + _title.get_combined_minimum_size().x + 8.0
	_chip.reset_size()
	_chip.position = Vector2(after, LINES[0])
	if _chip.visible:
		after += _chip.get_combined_minimum_size().x + 8.0
	_aside.position = Vector2(after, LINES[0])
	_keep_clear(right - 4.0)
	for k: int in _words.size():
		_words[k].text = lines[k] if k < lines.size() else ""
		_words[k].position = Vector2(LEFT, LINES[k + 1])
		_words[k].size = Vector2(right - LEFT - 4.0, 20)


## The first line never runs under the buttons: the aside goes first, then the
## name is cut short.
func _keep_clear(right: float) -> void:
	_aside.reset_size()
	if _aside.position.x + _aside.get_combined_minimum_size().x > right:
		_aside.text = ""
	var chip_wide: float = 0.0
	if _chip.visible:
		chip_wide = _chip.get_combined_minimum_size().x + 8.0
	var room: float = right - LEFT - chip_wide
	var wide: float = _title.get_combined_minimum_size().x
	if wide > room:
		_title.clip_text = true
		_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.size.x = minf(wide, room)
	_chip.position.x = LEFT + _title.size.x + 8.0


func _draw() -> void:
	if _paper:
		draw_rect(Rect2(Vector2(3, 3), size), UiStyle.SHADOW)
		draw_rect(Rect2(Vector2.ZERO, size), UiStyle.PAPER)
		return
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.PLATE)
	draw_rect(Rect2(0, 0, 4, size.y), _edge)
