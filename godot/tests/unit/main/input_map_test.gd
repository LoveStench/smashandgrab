extends GdUnitTestSuite
## Guards the raid input map from DESIGN.md §4. The launch takes no input
## (Draft 50).

const KEY_ACTIONS := {
	"move_up": KEY_W,
	"move_down": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"dash": KEY_SPACE,
	"stim": KEY_Q,
	"grenade": KEY_E,
	"interact": KEY_F,
	"weapon_1": KEY_1,
	"weapon_2": KEY_2,
	"pause": KEY_ESCAPE,
	"pick_slot_1": KEY_1,
	"pick_slot_2": KEY_2,
	"pick_slot_3": KEY_3,
	"slot_delete": KEY_DELETE,
	"mothership_tab_1": KEY_1,
	"mothership_tab_2": KEY_2,
	"mothership_tab_3": KEY_3,
	"mothership_tab_4": KEY_4,
	"buff_pick_1": KEY_1,
	"buff_pick_6": KEY_6,
}

const MOUSE_ACTIONS := {
	"fire": MOUSE_BUTTON_LEFT,
	"melee": MOUSE_BUTTON_RIGHT,
	"weapon_next": MOUSE_BUTTON_WHEEL_DOWN,
	"weapon_prev": MOUSE_BUTTON_WHEEL_UP,
}


func test_input_map_key_actions_use_design_keys() -> void:
	for action: String in KEY_ACTIONS:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_ACTIONS[action]
		assert_bool(InputMap.event_is_action(event, action, true)) \
				.override_failure_message("%s should be bound to %s"
		% [action, OS.get_keycode_string(KEY_ACTIONS[action])]) \
				.is_true()


func test_input_map_mouse_actions_use_design_buttons() -> void:
	for action: String in MOUSE_ACTIONS:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_ACTIONS[action]
		assert_bool(InputMap.event_is_action(event, action, true)) \
				.override_failure_message("%s should be bound to mouse button %d"
		% [action, MOUSE_ACTIONS[action]]) \
				.is_true()


func test_input_map_has_no_reload_action() -> void:
	assert_bool(InputMap.has_action("reload")).is_false()


func test_input_map_debug_tuning_is_f3() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F3
	assert_bool(InputMap.event_is_action(event, "debug_tuning", true)).is_true()


## Draft 29 (owner): F is the one interact key (vending, bit doors and
## bulkheads); the separate bulkhead action is gone.
func test_input_map_has_no_separate_bulkhead_action() -> void:
	assert_bool(InputMap.has_action("toggle_bulkhead")).is_false()


## Draft 50: the bullet hell is cut, and its controls with it.
func test_input_map_launch_actions_are_gone() -> void:
	for action: String in ["entry_spread", "entry_laser", "entry_skip"]:
		assert_bool(InputMap.has_action(action)).override_failure_message(action).is_false()
