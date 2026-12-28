extends GdUnitTestSuite
## Which key does what (Draft 67): codes, swapping and the input map.

var _binds: KeyBinds


func before_test() -> void:
	_binds = KeyBinds.new()


func after_test() -> void:
	KeyBinds.new().apply()


func test_binds_every_action_ships_with_a_key() -> void:
	for action: String in KeyBinds.actions():
		assert_bool(KeyBinds.is_code(_binds.codes[action])) \
				.override_failure_message(action) \
				.is_true()


func test_binds_free_key_is_taken() -> void:
	_binds.bind("stim", "K%d" % KEY_H)
	assert_str(_binds.codes["stim"]).is_equal("K%d" % KEY_H)


func test_binds_key_in_use_swaps() -> void:
	var stim: String = _binds.codes["stim"]
	var grenade: String = _binds.codes["grenade"]
	_binds.bind("stim", grenade)
	assert_array([_binds.codes["stim"], _binds.codes["grenade"]]).is_equal([grenade, stim])


func test_binds_same_key_again_changes_nothing() -> void:
	var before: Dictionary = _binds.codes.duplicate()
	_binds.bind("stim", _binds.codes["stim"])
	assert_dict(_binds.codes).is_equal(before)


func test_binds_bad_code_or_action_is_ignored() -> void:
	var before: Dictionary = _binds.codes.duplicate()
	for code: String in ["", "K", "Q12", "Kx"]:
		_binds.bind("stim", code)
	_binds.bind("fly", "K%d" % KEY_H)
	assert_dict(_binds.codes).is_equal(before)


func test_binds_code_of_reads_keys_and_mouse_buttons() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	assert_str(KeyBinds.code_of(key)).is_equal("K%d" % KEY_Q)
	assert_str(KeyBinds.code_of(click)).is_equal("M%d" % MOUSE_BUTTON_RIGHT)
	assert_str(KeyBinds.code_of(InputEventMouseMotion.new())).is_empty()


func test_binds_names_are_what_the_player_reads() -> void:
	assert_str(KeyBinds.name_of("M%d" % MOUSE_BUTTON_LEFT)).is_equal("LEFT CLICK")
	assert_str(KeyBinds.name_of("K%d" % KEY_ESCAPE)).is_equal("ESC")
	assert_str(KeyBinds.name_of("K%d" % KEY_SPACE)).is_equal("SPACE")
	assert_str(KeyBinds.name_of("")).is_equal("NONE")


func test_binds_apply_moves_the_action_in_the_input_map() -> void:
	_binds.bind("stim", "K%d" % KEY_H)
	_binds.apply()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_H
	key.pressed = true
	assert_bool(key.is_action_pressed("stim")).is_true()
	key.physical_keycode = KEY_Q
	assert_bool(key.is_action_pressed("stim")).is_false()
