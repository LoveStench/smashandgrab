class_name SettingsScreen
extends Control
## SETTINGS (Draft 67), from the title and from the pause menu: sound, picture
## and keys. Changes apply at once and are kept for every save slot. Click a
## key, then press the new one; a key in use swaps places. Esc cancels that, or
## goes back. Runs while the game is paused. Rules: GameSettings, KeyBinds.

signal closed

const LEVEL_ROWS: Array[Array] = [
	["everything", "Everything", 98],
	["music", "Music", 130],
	["effects", "Effects", 162],
	["shake", "Screen shake", 286],
	["map", "Map", 356],
]
const HELP := "Changes apply at once and are kept for every save slot."
const WAITING := "Esc cancels. A key in use swaps places."
const PROMPTS: Array[String] = ["KEY FOR UP", "KEY FOR LEFT", "KEY FOR DOWN", "KEY FOR RIGHT"]
const WAYS := MothershipScreen.WAYS

var cue_at := Vector2.ZERO
## The row of KeyBinds.ROWS that waits for a key, or -1; and which of its keys.
var waiting: int = -1
var _part: int = 0
var _bars: Dictionary[String, LevelBar] = { }
var _numbers: Dictionary[String, Label] = { }
var _keys: Array[Button] = []
var _choices: Array[Button] = []

@onready var _help: Label = $Help
@onready var _back: Button = $Back
@onready var _reset: Button = $Reset
@onready var _focus: KeyFocus = $Focus


func _ready() -> void:
	ScreenParts.styled(self, "SOUND", &"TitleS").position = Vector2(24, 70)
	ScreenParts.styled(self, "PICTURE", &"TitleS").position = Vector2(24, 214)
	ScreenParts.styled(self, "KEYS", &"TitleS").position = Vector2(480, 70)
	for row: Array in LEVEL_ROWS:
		_add_level(row[0], row[1], row[2])
	_choice("Window", ["FULL SCREEN", "WINDOW"], 238, _set_window)
	_choice("Flashes", ["REDUCED", "FULL"], 320, _set_flashes)
	for k: int in KeyBinds.ROWS.size():
		_add_key(k)
	_back.pressed.connect(close)
	_reset.pressed.connect(_reset_all)
	_focus.root = self
	refresh()


func _add_level(id: String, title: String, y: float) -> void:
	ScreenParts.label(self, title).position = Vector2(24, y + 3)
	var bar := LevelBar.new()
	bar.name = id.capitalize()
	bar.position = Vector2(130, y)
	bar.moved.connect(_set_level.bind(id))
	add_child(bar)
	_bars[id] = bar
	_numbers[id] = ScreenParts.label(self, "", UiStyle.MUTE)
	_numbers[id].position = Vector2(416, y + 3)


func _choice(title: String, words: Array[String], y: float, does: Callable) -> void:
	ScreenParts.label(self, title).position = Vector2(24, y + 5)
	for k: int in words.size():
		var made: Button = ScreenParts.button(self, words[k], does.bind(k), &"TabButton")
		made.toggle_mode = true
		made.position = Vector2(130 + k * 142, y)
		made.size = Vector2(136, 28)
		_choices.append(made)


func _add_key(index: int) -> void:
	var plate := Panel.new()
	plate.position = Vector2(480, 94 + index * 31)
	plate.size = Vector2(456, 28)
	add_child(plate)
	ScreenParts.label(plate, KeyBinds.ROWS[index][0]).position = Vector2(12, 4)
	var made: Button = ScreenParts.button(plate, "", wait_for.bind(index), &"TabSmall")
	made.toggle_mode = true
	made.position = Vector2(286, 2)
	made.size = Vector2(166, 24)
	_keys.append(made)


func bar(id: String) -> LevelBar:
	return _bars[id]


func key_button(index: int) -> Button:
	return _keys[index]


func refresh() -> void:
	var values: GameSettings = Settings.values
	for id: String in _bars:
		_bars[id].show_value(values.levels[id])
		_numbers[id].text = "%d%%" % values.levels[id]
	_choices[0].set_pressed_no_signal(values.full_screen)
	_choices[1].set_pressed_no_signal(not values.full_screen)
	_choices[2].set_pressed_no_signal(not values.full_flashes)
	_choices[3].set_pressed_no_signal(values.full_flashes)
	for k: int in _keys.size():
		_keys[k].set_pressed_no_signal(k == waiting)
		_keys[k].text = values.binds.row_text(k)
		if k == waiting:
			_keys[k].text = PROMPTS[_part] if KeyBinds.ROWS[k].size() > 2 else "PRESS A KEY"
	_help.text = HELP if waiting < 0 else WAITING


func _set_level(value: int, id: String) -> void:
	Settings.values.set_level(id, value)
	_keep()


func _set_window(index: int) -> void:
	Settings.values.full_screen = index == 0
	_keep()


func _set_flashes(index: int) -> void:
	Settings.values.full_flashes = index == 1
	_keep()


func _reset_all() -> void:
	waiting = -1
	Settings.values.reset()
	_keep()


func _keep() -> void:
	Settings.changed()
	_cue(&"ui_select")
	refresh()


## Waits for the new key of row `index`; the same row again gives up.
func wait_for(index: int) -> void:
	waiting = -1 if waiting == index else index
	_part = 0
	_focus.clear()
	_cue(&"ui_select")
	refresh()


## Every key goes here first while one is waited for.
func _input(event: InputEvent) -> void:
	if waiting < 0 or not visible or not event.is_pressed() or event.is_echo():
		return
	var code: String = KeyBinds.code_of(event)
	if code.is_empty():
		return
	get_viewport().set_input_as_handled()
	var action: String = KeyBinds.ROWS[waiting][_part + 1]
	if event.is_action_pressed("ui_cancel") and action != "pause":
		wait_for(waiting)
		return
	Settings.values.binds.bind(action, code)
	_part += 1
	if _part + 1 >= KeyBinds.ROWS[waiting].size():
		waiting = -1
	_keep()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or waiting >= 0:
		return
	if event is InputEventMouseButton:
		_focus.clear()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		if _focus.is_on():
			_focus.clear()
		else:
			close()
	elif event.is_action_pressed("ui_accept"):
		if not _focus.press():
			close()
	elif not _step(event):
		return
	get_viewport().set_input_as_handled()


func _step(event: InputEvent) -> bool:
	for way: StringName in WAYS:
		if event.is_action_pressed(way, true):
			_focus.step(WAYS[way])
			return true
	return false


func close() -> void:
	waiting = -1
	_cue(&"ui_select")
	closed.emit()


func _cue(id: StringName) -> void:
	CueBus.play(id, cue_at)
