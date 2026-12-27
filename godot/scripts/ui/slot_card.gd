class_name SlotCard
extends Panel
## One save slot on the title screen (Draft 31): its rows (bit pool, stash,
## gun, runs, last played), a note ("Last run lost"), or a message for an
## empty, damaged or newer-build slot, and up to two buttons from the
## slot's actions. Placeholder UI.

signal picked(button: int)

const ACTION_TEXT: Dictionary[SlotSummary.Action, String] = {
	SlotSummary.Action.NEW_GAME: "NEW GAME",
	SlotSummary.Action.CONTINUE: "CONTINUE",
	SlotSummary.Action.DELETE: "DELETE",
	SlotSummary.Action.NEW_GAME_HERE: "NEW GAME HERE",
}
const FOCUS := Color(0.208, 0.839, 0.663)
const BAD := Color(1, 0.42, 0.604)
const EDGE := Color(0.149, 0.165, 0.2)
const PLAIN := Color(0.85, 0.83, 0.78)
const WARN := Color(1, 0.56, 0.56)
const MUTE := Color(0.435, 0.424, 0.4)

var summary: SlotSummary

@onready var _title: Label = $Title
@onready var _labels: Label = $Labels
@onready var _values: Label = $Values
@onready var _note: Label = $Note
@onready var _message: Label = $Message
@onready var _buttons: Array[Button] = [$Top, $Bottom]


func _ready() -> void:
	add_theme_stylebox_override("panel", get_theme_stylebox("panel").duplicate())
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
	_message.label_settings.font_color = MUTE if read.state == SaveStore.State.EMPTY else WARN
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


## Highlights the card (and `button` on it) when `on`.
func set_focus(on: bool, button: int) -> void:
	var bad: bool = (
		summary != null
		and (summary.state == SaveStore.State.DAMAGED or summary.state == SaveStore.State.TOO_NEW)
	)
	(get_theme_stylebox("panel") as StyleBoxFlat).border_color = (
		FOCUS
		if on
		else (BAD if bad else EDGE)
	)
	for k: int in _buttons.size():
		var lit: bool = on and k == button
		_buttons[k].add_theme_color_override("font_color", FOCUS if lit else PLAIN)
		_buttons[k].add_theme_color_override("font_hover_color", FOCUS)
		var label: String = (
			ACTION_TEXT[summary.actions[k]]
			if (summary != null and k < summary.actions.size())
			else ""
		)
		_buttons[k].text = ("> " if lit else "") + label
