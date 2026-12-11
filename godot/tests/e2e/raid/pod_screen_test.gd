extends GdUnitTestSuite
## The pod screen flow (Stage 3b plan): extract with a haul over the limit,
## E opens the pod screen, pick and send slots to the recycler, recycle,
## launch into the session stash and bit pool. Death skips it. Clicks go to
## the grids' own input handler; keys go through input actions.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const CORRIDOR: Array[String] = [
	"#############################",
	"#.......#...................#",
	"#..P....D................O..#",
	"#.......D...................#",
	"#.......#...................#",
	"#############################",
]

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel
var _restarts: int = 0


func before_test() -> void:
	_cues.clear()
	_restarts = 0
	Session.reset()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Session.reset()


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _start(invulnerable: bool = true) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(CORRIDOR)
	_level.place_sleepers = false
	_level.invulnerable = invulnerable
	_level.write_run_log = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)
	_level.restart_requested.connect(
		func() -> void:
			_restarts += 1,
	)


## A haul of six slots: the quest item, gyro cores, an SMG and 120 scrap
## plating (three slots), plus 30 bits; the pod takes 3.
func _fill_haul() -> void:
	_level.pod_def.pod_capacity = 3
	_level.loot.haul.add_bits(30)
	_level.loot.haul.add_item("flight_recorder", 1)
	_level.loot.haul.add_item("gyro_core", 2)
	_level.loot.haul.add_item("smg", 1)
	_level.loot.haul.add_item("scrap_plating", 120)


func _extract() -> void:
	_level.raid_def.pod_seconds = 1.0
	_level.player.position = _level.layout.pods[0]
	await _ticks(70)


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


func _click(grid: PodGridView, index: int, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = grid.cell_center(index)
		event.shift_pressed = shift
		grid._gui_input(event)


func _open() -> PodScreen:
	await _start()
	_fill_haul()
	await _extract()
	await _press("interact")
	return _level.pod_screen()


func test_pod_screen_interact_after_extraction_opens_it() -> void:
	var screen: PodScreen = await _open()
	assert_object(screen).is_not_null()
	assert_str(_level.hud().run_end_text()).is_empty()
	assert_int(_restarts).is_equal(0)


func test_pod_screen_run_end_panel_points_to_the_pod() -> void:
	await _start()
	await _extract()
	assert_str(_level.hud().run_end_text()).contains("E  to the pod")


func test_pod_screen_shows_the_haul_over_the_limit() -> void:
	var screen: PodScreen = await _open()
	assert_int(screen.sort.in_place(PodSort.POD).size()).is_equal(6)
	assert_int(screen.sort.over_by()).is_equal(3)
	assert_int(screen.pod_grid().states[3]).is_equal(PodRules.SlotState.POD_FULL)


func test_pod_screen_extract_sort_recycle_launch() -> void:
	var screen: PodScreen = await _open()
	var grid: PodGridView = screen.pod_grid()
	_click(grid, 3)
	_click(grid, 4)
	(screen.get_node("PodPanel/RecycleSelected") as Button).pressed.emit()
	_click(grid, 3, true)
	assert_bool(screen.sort.can_launch()).is_true()
	await _press("pod_recycle")
	assert_bool(screen.is_confirm_open()).is_true()
	await _press("pod_launch")
	assert_int(screen.sort.bits_recycled).is_equal(2 * 120)
	await _press("pod_launch")
	assert_int(_restarts).is_equal(1)
	assert_int(Session.stash.used()).is_equal(3)
	assert_int(Session.stash.count_of("flight_recorder")).is_equal(1)
	assert_int(Session.bit_pool.bits).is_equal(30 + 240)
	assert_array(_cues).contains([&"pod_move", &"pod_recycle", &"pod_launch"])


func test_pod_screen_quest_item_refused_by_shift_click() -> void:
	var screen: PodScreen = await _open()
	_click(screen.pod_grid(), 0, true)
	assert_int(screen.sort.in_place(PodSort.RECYCLER).size()).is_equal(0)
	assert_str(screen.message_text()).contains("Quest items")
	assert_array(_cues).contains([&"kit_deny"])


func test_pod_screen_quest_item_refused_by_select_all() -> void:
	var screen: PodScreen = await _open()
	await _press("pod_select_all")
	(screen.get_node("PodPanel/RecycleSelected") as Button).pressed.emit()
	assert_array(
		screen.sort.in_place(PodSort.POD).map(
			func(s: PodSlot) -> String:
				return s.item_id,
		)
	).is_equal(["flight_recorder"])


func test_pod_screen_launch_refused_while_over_the_limit() -> void:
	var screen: PodScreen = await _open()
	await _press("pod_launch")
	assert_int(_restarts).is_equal(0)
	assert_str(screen.message_text()).contains("Remove 3 more")
	assert_array(_cues).contains([&"kit_deny"])
	assert_int(Session.stash.used()).is_equal(0)


func test_pod_screen_launch_with_recycler_full_asks_first() -> void:
	var screen: PodScreen = await _open()
	for i: int in 3:
		_click(screen.pod_grid(), 3, true)
	await _press("pod_launch")
	assert_bool(screen.is_confirm_open()).is_true()
	assert_int(_restarts).is_equal(0)
	await _press("pod_launch")
	assert_int(_restarts).is_equal(1)
	assert_int(Session.bit_pool.bits).is_equal(30 + 240)


func test_pod_screen_cancel_keeps_the_recycler() -> void:
	var screen: PodScreen = await _open()
	_click(screen.pod_grid(), 3, true)
	await _press("pod_recycle")
	await _press("ui_cancel")
	assert_bool(screen.is_confirm_open()).is_false()
	assert_int(screen.sort.in_place(PodSort.RECYCLER).size()).is_equal(1)


func test_pod_screen_drag_picks_a_group() -> void:
	var screen: PodScreen = await _open()
	var grid: PodGridView = screen.pod_grid()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = grid.cell_center(1) if pressed else grid.cell_center(3)
		grid._gui_input(event)
	assert_int(screen.sort.selected.size()).is_equal(3)


func test_pod_screen_escape_clears_the_selection() -> void:
	var screen: PodScreen = await _open()
	_click(screen.pod_grid(), 2)
	await _press("ui_cancel")
	assert_bool(screen.sort.selected.is_empty()).is_true()


func test_pod_screen_back_to_pod_brings_slots_back() -> void:
	var screen: PodScreen = await _open()
	_click(screen.pod_grid(), 3, true)
	_click(screen.recycler_grid(), 0, true)
	assert_int(screen.sort.in_place(PodSort.RECYCLER).size()).is_equal(0)


func test_pod_screen_death_skips_it() -> void:
	await _start(false)
	_fill_haul()
	_level.player.take_hit(99999.0)
	await _ticks(3)
	await _press("interact")
	assert_object(_level.pod_screen()).is_null()
	assert_int(_restarts).is_equal(1)
	assert_int(Session.stash.used()).is_equal(0)
	assert_int(Session.bit_pool.bits).is_equal(0)


func test_pod_screen_dev_key_adds_the_quest_item() -> void:
	await _start()
	await _press("debug_quest_item")
	assert_int(_level.loot.haul.items.get("flight_recorder", 0)).is_equal(1)


func test_pod_screen_dev_key_empties_the_stash() -> void:
	await _start()
	Session.stash.store([PodSlot.make(0, "smg", 1)])
	await _press("debug_empty_stash")
	assert_int(Session.stash.used()).is_equal(0)
