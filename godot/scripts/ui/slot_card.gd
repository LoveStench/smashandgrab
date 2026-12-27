class_name SlotCard
extends Panel
## One save slot on the title screen (Draft 31): its rows (bit pool, stash,
## gun, runs, last played), a note ("Last run lost"), or a message for an
## empty, damaged or newer-build slot, and up to two buttons from the
## slot's actions. A save is a paper ticket; an empty slot is bare plate.

signal picked(button: int)

const ACTION_TEXT: Dictionary[SlotSummary.Action, String] = {
	SlotSummary.Action.NEW_GAME: "NEW GAME",
	SlotSummary.Action.CONTINUE: "CONTINUE",
	SlotSummary.Action.DELETE: "DELETE",
	SlotSummary.Action.NEW_GAME_HERE: "NEW GAME HERE",
}
const EDGE_WIDTH := 4

var summary: SlotSummary

@onready var _title: Label = $Title
@onready var _labels: Label = $Labels
@onready var _values: Label = $Values
@onready var _note: Label = $Note
@onready var _message: Label = $Message
@onready var _buttons: Array[Button] = [$Top, $Bottom]


func _ready() -> void:
	for k: int in _buttons.size():
		_buttons[k].pressed.connect(
			func() -> void:
				picked.emit(k),
		)


func show_summary(read: SlotSummary) -> void:
	summary = read
	_title.text = "SLOT %d" % read.slot
	var labels := PackedStringArray()
	var values := PackedStringArray()
	for row: PackedStringArray in read.rows:
		labels.append(row[0])
		values.append(row[1])
	_labels.text = "\n".join(labels)
	_values.text = "\n".join(values)
	_note.text = "Last run lost" if read.lost_run else ""
	_message.text = message_for(read.state)
	_note.add_theme_color_override("font_color", UiStyle.PAPER_WARN)
	var empty: bool = read.state == SaveStore.State.EMPTY
	_title.theme_type_variation = &"TitleM" if empty else &"PaperTitleM"
	_message.theme_type_variation = &"MuteText" if empty else &"PaperText"
	for k: int in _buttons.size():
		_buttons[k].visible = k < read.actions.size()
		if _buttons[k].visible:
			_buttons[k].text = ACTION_TEXT[read.actions[k]]


static func message_for(state: SaveStore.State) -> String:
	match state:
		SaveStore.State.EMPTY:
			return "Empty"
		SaveStore.State.DAMAGED:
			return "Damaged save\nThe save, its backup and its temp file all failed to read. Nothing has been changed."
		SaveStore.State.TOO_NEW:
			return "Saved by a newer version\nThis build can't read it, so it is left alone."
	return ""


func button_count() -> int:
	return summary.actions.size() if summary != null else 0


func action_at(button: int) -> SlotSummary.Action:
	return summary.actions[button]


func button_text(button: int) -> String:
	return _buttons[button].text


## Highlights the card (and `button` on it) when `on`: a thick yellow edge.
func set_focus(on: bool, button: int) -> void:
	var empty: bool = summary != null and summary.state == SaveStore.State.EMPTY
	var box := StyleBoxFlat.new()
	box.anti_aliasing = false
	box.bg_color = UiStyle.PLATE if empty else UiStyle.PAPER
	box.border_color = UiStyle.BRAND if on else box.bg_color
	box.set_border_width_all(EDGE_WIDTH)
	box.shadow_color = UiStyle.SHADOW
	box.shadow_size = 1
	box.shadow_offset = Vector2(3, 3)
	add_theme_stylebox_override("panel", box)
	for k: int in _buttons.size():
		var known: bool = summary != null and k < summary.actions.size()
		var label: String = ACTION_TEXT[summary.actions[k]] if known else ""
		ScreenParts.paint_choice(_buttons[k], label, on and k == button, false)
