class_name PauseMenu
extends Control
## The raid's pause menu (Stage 5 step 3, Draft 30): Esc pauses the game with
## RESUME and QUIT TO MOTHERSHIP. Quitting asks first ("counts as a death"),
## then the raid ends as a death with cause "abandoned". Keys: Esc resumes
## (or backs out of the confirm), Up and Down move, Enter picks; or click.
## Runs while the tree is paused. Placeholder UI (mockup in
## docs/plans/stage-05-step3-plan.html); cues ui_select and run_lost. In the
## entry (`entry`) the second button, GO IN NOW, goes straight to the raid.

signal resumed
signal quit_confirmed

enum Mode {
	PAUSED,
	CONFIRM,
}

const FOCUS := Color(0.208, 0.839, 0.663)
const DANGER := Color(1, 0.42, 0.604)
const PLAIN := Color(0.85, 0.83, 0.78)
const NOTE := Color(0.635, 0.62, 0.584)
const WARN := Color(1, 0.56, 0.56)

var mode: Mode = Mode.PAUSED
## The highlighted button: 0 the top one, 1 the bottom one.
var focus: int = 0
## Your gun's name for the confirm ("" with the freebie kit).
var gun_name: String = ""
## The entry's pause (Stage 6, D9): the second button goes straight to
## the raid with the buffs held, with no confirm (nothing is lost).
var entry: bool = false
## Where the cues play (the camera).
var cue_at := Vector2.ZERO

@onready var _title: Label = $Box/Title
@onready var _note: Label = $Box/Note
@onready var _top: Button = $Box/Top
@onready var _bottom: Button = $Box/Bottom


func _ready() -> void:
	visible = false
	_top.pressed.connect(_pick.bind(0))
	_bottom.pressed.connect(_pick.bind(1))
	_show()


func open() -> void:
	# Its parent (the HUD layer) is not a sized Control: fill the screen so
	# the dim covers the game.
	position = Vector2.ZERO
	size = get_viewport_rect().size
	mode = Mode.PAUSED
	focus = 0
	visible = true
	get_tree().paused = true
	_show()


func is_open() -> bool:
	return visible


func resume() -> void:
	_cue(&"ui_select")
	_close()
	resumed.emit()


func ask_quit() -> void:
	_cue(&"ui_select")
	mode = Mode.CONFIRM
	focus = 1
	_show()


func back() -> void:
	_cue(&"ui_select")
	mode = Mode.PAUSED
	focus = 1
	_show()


func quit() -> void:
	_close()
	_cue(&"run_lost")
	quit_confirmed.emit()


func title_text() -> String:
	return _title.text


func note_text() -> String:
	return _note.text


func button_text(index: int) -> String:
	return (_top if index == 0 else _bottom).text


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if mode == Mode.CONFIRM:
			back()
		else:
			resume()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		focus = 1 - focus
		_cue(&"ui_select")
		_show()
	elif event.is_action_pressed("ui_accept"):
		_pick(focus)
	else:
		return
	get_viewport().set_input_as_handled()


func _pick(index: int) -> void:
	if mode == Mode.PAUSED:
		if index == 0:
			resume()
		elif entry:
			_cue(&"ui_select")
			_close()
			quit_confirmed.emit()
		else:
			ask_quit()
	elif index == 0:
		quit()
	else:
		back()


func _close() -> void:
	visible = false
	get_tree().paused = false


func _show() -> void:
	if _title == null:
		return
	if mode == Mode.PAUSED:
		_title.text = "PAUSED"
		_note.label_settings.font_color = NOTE
		_note.text = (
			"The entry is frozen. GO IN NOW keeps your buffs."
			if entry
			else "Oxygen and the swarm are frozen."
		)
		_top.text = "RESUME  [Esc]"
		_bottom.text = "GO IN NOW" if entry else "QUIT TO MOTHERSHIP"
	else:
		_title.text = "QUIT THIS RUN?"
		_note.label_settings.font_color = WARN
		var what: String = "your %s, your supplies and " % gun_name if not gun_name.is_empty() else ""
		_note.text = "This counts as a death. You lose %severything you carry." % what
		_top.text = "QUIT, IT'S LOST"
		_bottom.text = "BACK  [Esc]"
	_paint(_top, 0, mode == Mode.CONFIRM)
	_paint(_bottom, 1, false)


func _paint(button: Button, index: int, danger: bool) -> void:
	var colour: Color = (
		(DANGER if danger else FOCUS)
		if index == focus
		else (DANGER if danger else PLAIN)
	)
	button.add_theme_color_override("font_color", colour)
	button.add_theme_color_override("font_hover_color", DANGER if danger else FOCUS)
	button.text = ("> " if index == focus else "") + button.text


func _cue(id: StringName) -> void:
	CueBus.play(id, cue_at)
