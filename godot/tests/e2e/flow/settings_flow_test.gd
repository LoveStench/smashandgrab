extends GdUnitTestSuite
## SETTINGS (Draft 67): a change is in force at once and kept, a key is picked
## by pressing it, and Esc gives up without changing it.

const SCREEN := preload("res://scenes/ui/settings_screen.tscn")

var _cues: Array[StringName] = []
var _root: String
var _was: String
var _runner: GdUnitSceneRunner
var _screen: SettingsScreen


func before_test() -> void:
	_cues.clear()
	_root = SaveScratch.make()
	_was = Settings.path
	Settings.path = _root.path_join("settings.cfg")
	Settings.values.reset()
	CueBus.cue.connect(_record_cue)
	_screen = auto_free(SCREEN.instantiate())
	_runner = scene_runner(_screen)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Settings.path = _was
	Settings.values.load_from(_was)
	Settings.apply()
	SaveScratch.remove(_root)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _saved() -> GameSettings:
	var values := GameSettings.new()
	values.load_from(Settings.path)
	return values


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


## Which row of SETTINGS an action is on.
func _row(action: String) -> int:
	for k: int in KeyBinds.ROWS.size():
		if KeyBinds.ROWS[k][1] == action:
			return k
	return -1


func test_settings_music_level_reaches_its_bus_and_the_file() -> void:
	_screen.bar("music").moved.emit(50)
	var bus: int = AudioServer.get_bus_index(Settings.MUSIC)
	assert_float(AudioServer.get_bus_volume_db(bus)).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_int(_saved().levels["music"]).is_equal(50)
	assert_array(_cues).contains([&"ui_select"])


func test_settings_zero_is_silent() -> void:
	_screen.bar("effects").moved.emit(0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(Settings.EFFECTS))).is_true()


func test_settings_pressed_key_is_bound_and_kept() -> void:
	_screen.key_button(_row("stim")).pressed.emit()
	assert_str(_screen.key_button(_row("stim")).text).is_equal("PRESS A KEY")
	await _key(KEY_H)
	assert_str(_screen.key_button(_row("stim")).text).is_equal("H")
	assert_str(Settings.key("stim")).is_equal("H")
	assert_str(_saved().binds.codes["stim"]).is_equal("K%d" % KEY_H)


func test_settings_esc_gives_up_and_keeps_the_key() -> void:
	var before: String = Settings.key("stim")
	_screen.key_button(_row("stim")).pressed.emit()
	await _key(KEY_ESCAPE)
	assert_int(_screen.waiting).is_equal(-1)
	assert_str(Settings.key("stim")).is_equal(before)


func test_settings_move_asks_for_four_keys() -> void:
	_screen.key_button(0).pressed.emit()
	for code: Key in [KEY_I, KEY_J, KEY_K, KEY_L]:
		await _key(code)
	assert_int(_screen.waiting).is_equal(-1)
	assert_str(_screen.key_button(0).text).is_equal("I J K L")


func test_settings_reset_all_puts_everything_back() -> void:
	_screen.bar("shake").moved.emit(10)
	(_screen.get_node("Reset") as Button).pressed.emit()
	assert_float(Settings.shake()).is_equal(1.0)
	assert_int(_saved().levels["shake"]).is_equal(100)
