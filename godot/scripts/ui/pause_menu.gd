class_name PauseMenu
extends Control
## The raid's pause menu (Drafts 30 and 67): pausing freezes the game and shows
## RESUME, SETTINGS and QUIT, and beside them what you track and the bounties on
## this hulk, so this is where you look up what you came for. Quitting asks
## first ("counts as a death"), then the raid ends as a death with cause
## "abandoned". Keys: Esc resumes (or backs out), Up and Down move, Enter picks;
## or click. Runs while the tree is paused. Cues ui_select and run_lost.

signal resumed
signal quit_confirmed
signal lessons_skipped

enum Mode {
	PAUSED,
	CONFIRM,
}

const SETTINGS := preload("res://scenes/ui/settings_screen.tscn")
const SKIP := Rect2(60, 404, 280, 40)
const MOST_HERE := 4
const MOST_PARTS := 4
const MOST_ELSEWHERE := 2

var mode: Mode = Mode.PAUSED
## The highlighted button, from the top.
var focus: int = 0
## Your gun's name for the confirm ("" with the freebie kit).
var gun_name: String = ""
var notes := PauseNotes.new()
## The first run is on: SKIP THE LESSONS is there too.
var has_lessons: bool = false
## Where the cues play (the camera).
var cue_at := Vector2.ZERO
var _settings: SettingsScreen

@onready var _title: Label = $Title
@onready var _note: Label = $Note
@onready var _buttons: Array[Button] = [$First, $Second, $Third]
@onready var _carry: Label = $Carry
@onready var _tracking: VBoxContainer = $Tracking/Box
@onready var _quests: VBoxContainer = $Quests/Box


func _ready() -> void:
	visible = false
	var skip: Button = Button.new()
	add_child(skip)
	skip.position = SKIP.position
	skip.size = SKIP.size
	_buttons.append(skip)
	for k: int in _buttons.size():
		_buttons[k].pressed.connect(_pick.bind(k))
	_show()


func open() -> void:
	# Its parent (the HUD layer) is not a sized Control: fill the screen so
	# the dim covers the game.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	mode = Mode.PAUSED
	focus = 0
	visible = true
	get_tree().paused = true
	_show()
	_show_notes()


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
	focus = 2
	_show()


func quit() -> void:
	_close()
	_cue(&"run_lost")
	quit_confirmed.emit()


## SETTINGS over the menu, still paused.
func open_settings() -> void:
	_cue(&"ui_select")
	_settings = SETTINGS.instantiate()
	_settings.cue_at = cue_at
	_settings.closed.connect(_close_settings)
	add_child(_settings)


func settings() -> SettingsScreen:
	return _settings


func _close_settings() -> void:
	_settings.queue_free()
	_settings = null


func title_text() -> String:
	return _title.text


func note_text() -> String:
	return _note.text


func button_text(index: int) -> String:
	return _buttons[index].text


## Everything written beside the buttons (tests).
func notes_text() -> String:
	var words := PackedStringArray()
	for box: Node in [_tracking, _quests]:
		for label: Node in box.find_children("*", "Label", true, false):
			words.append((label as Label).text)
	return "\n".join(words)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _settings != null:
		return
	var count: int = 2
	if mode == Mode.PAUSED:
		count = 4 if has_lessons else 3
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if mode == Mode.CONFIRM:
			back()
		else:
			resume()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		focus = posmod(focus + (1 if event.is_action_pressed("ui_down") else -1), count)
		_cue(&"ui_select")
		_show()
	elif event.is_action_pressed("ui_accept"):
		_pick(focus)
	else:
		return
	get_viewport().set_input_as_handled()


func _pick(index: int) -> void:
	if mode == Mode.CONFIRM:
		if index == 0:
			quit()
		else:
			back()
		return
	match index:
		0:
			resume()
		1:
			open_settings()
		2:
			ask_quit()
		3:
			skip_lessons()


func skip_lessons() -> void:
	_cue(&"ui_select")
	has_lessons = false
	focus = 0
	lessons_skipped.emit()
	_show()


func _close() -> void:
	visible = false
	get_tree().paused = false


func _show() -> void:
	if _title == null:
		return
	var words: Array[String] = ["RESUME", "SETTINGS", "QUIT AND LOSE IT ALL", ""]
	if has_lessons:
		words[3] = "SKIP THE LESSONS"
	var asks: bool = mode == Mode.CONFIRM
	_title.text = "QUIT THIS RUN?" if asks else "PAUSED"
	_title.theme_type_variation = &"TitleL" if asks else &"TitleXL"
	_note.theme_type_variation = &"WarnText" if asks else &"MuteText"
	_note.text = "Oxygen and the swarm are frozen."
	if asks:
		words = ["QUIT, IT'S LOST", "BACK", "", ""]
		var what: String = "your %s, your supplies and " % gun_name if not gun_name.is_empty() else ""
		_note.text = "This counts as a death. You lose %severything you carry." % what
	for k: int in _buttons.size():
		_buttons[k].visible = not words[k].is_empty()
		ScreenParts.paint_choice(_buttons[k], words[k], k == focus, asks and k == 0)
	_carry.text = "You carry %s bits and %d thing%s." % [
		MothershipScreen.group(notes.bits),
		notes.things,
		"" if notes.things == 1 else "s",
	]


func _show_notes() -> void:
	ScreenParts.clear(_tracking)
	ScreenParts.clear(_quests)
	var title: String = (
		"TRACKING"
		if notes.title.is_empty()
		else "TRACKING: "
		+ notes \
				.title \
				.to_upper()
	)
	ScreenParts.styled(_tracking, title, &"PaperTitleS")
	if notes.title.is_empty():
		ScreenParts.styled(_tracking, PauseNotes.NOTHING_TRACKED, &"PaperText", true)
	for part: PackedStringArray in notes.parts.slice(0, MOST_PARTS):
		var line: HBoxContainer = ScreenParts.row(_tracking)
		for k: int in part.size():
			var kind: StringName = &"PaperMuteText" if k == 1 else &"PaperText"
			var word: Label = ScreenParts.styled(line, part[k], kind)
			word.custom_minimum_size.x = [150, 200, 90][k]
	if notes.enough:
		ScreenParts.styled(_tracking, PauseNotes.ENOUGH, &"PaperText")
	_add_quests("BOUNTIES ON THIS HULK", notes.here, MOST_HERE, UiStyle.QUEST)
	if not notes.elsewhere.is_empty():
		_add_quests("ELSEWHERE", notes.elsewhere, MOST_ELSEWHERE, UiStyle.MUTE)


func _add_quests(head: String, quests: Array[PackedStringArray], most: int, colour: Color) -> void:
	ScreenParts.styled(_quests, head, &"TitleS")
	if quests.is_empty():
		ScreenParts.label(_quests, "None.", UiStyle.MUTE)
	for quest: PackedStringArray in quests.slice(0, most):
		ScreenParts.label(_quests, quest[0], colour)
		ScreenParts.label(_quests, quest[1], UiStyle.MUTE, true)


func _cue(id: StringName) -> void:
	CueBus.play(id, cue_at)
