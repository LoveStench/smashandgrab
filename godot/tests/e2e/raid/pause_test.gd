extends GdUnitTestSuite
## The raid pause menu (Stage 5 step 3, Draft 30): Esc pauses (the run is
## frozen) and resumes; quitting needs a confirm and then ends the run as a
## death, cause "abandoned", with the haul lost; Esc backs out of the
## confirm; no pause once the run is over. Cues ui_select and run_lost.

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


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	get_tree().paused = false
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


func _start(kit: RunKit = null) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(CORRIDOR)
	_level.place_sleepers = false
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	_level.run_kit = kit
	_runner = scene_runner(_level)
	await _ticks(2)


func test_pause_esc_pauses_and_freezes_the_run() -> void:
	await _start()
	await _press("pause")
	assert_bool(_level.pause_menu().is_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	var oxygen: float = _level.run.oxygen.seconds_left
	await _ticks(30)
	assert_float(_level.run.oxygen.seconds_left).is_equal(oxygen)
	assert_str(_level.pause_menu().title_text()).is_equal("PAUSED")


func test_pause_esc_again_resumes() -> void:
	await _start()
	await _press("pause")
	await _press("pause")
	assert_bool(_level.pause_menu().is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	var oxygen: float = _level.run.oxygen.seconds_left
	await _ticks(30)
	assert_float(_level.run.oxygen.seconds_left).is_less(oxygen)
	assert_array(_cues).contains([&"ui_select"])


func test_pause_quit_needs_a_confirm() -> void:
	await _start()
	await _press("pause")
	await _press("ui_down")
	await _press("ui_down")
	await _press("ui_accept")
	assert_str(_level.pause_menu().title_text()).is_equal("QUIT THIS RUN?")
	assert_bool(_level.run.is_over()).is_false()


func test_pause_esc_backs_out_of_the_confirm() -> void:
	await _start()
	await _press("pause")
	_level.pause_menu().ask_quit()
	await _press("ui_cancel")
	assert_str(_level.pause_menu().title_text()).is_equal("PAUSED")
	assert_bool(_level.pause_menu().is_open()).is_true()
	assert_bool(_level.run.is_over()).is_false()


func test_pause_quit_counts_loss() -> void:
	await _start()
	_level.loot.haul.add_item("scrap_plating", 5)
	await _press("pause")
	_level.pause_menu().ask_quit()
	_level.pause_menu().quit()
	await _ticks(3)
	assert_bool(get_tree().paused).is_false()
	assert_str(_level.run.outcome).is_equal("died")
	assert_str(_level.run.cause).is_equal("abandoned")
	assert_str(_level.hud().run_end_text()).starts_with("ABANDONED")
	assert_str(_level.hud().run_end_text()).contains("LOST")
	assert_bool(_level.loot.haul.is_empty()).is_true()
	assert_array(_cues).contains([&"run_lost"])


func test_pause_confirm_names_your_gun() -> void:
	var kit := RunKit.new()
	kit.weapon_ids[0] = "rifle"
	await _start(kit)
	await _press("pause")
	_level.pause_menu().ask_quit()
	assert_str(_level.pause_menu().note_text()).contains("your RIFLE")


func test_pause_confirm_with_the_freebie_names_no_gun() -> void:
	var kit := RunKit.new()
	kit.freebie = true
	kit.weapon_ids[0] = "smg"
	await _start(kit)
	await _press("pause")
	_level.pause_menu().ask_quit()
	assert_str(_level.pause_menu().note_text()).is_equal(
		"This counts as a death. You lose everything you carry."
	)


func test_pause_not_after_the_run_ends() -> void:
	await _start()
	TestRaids.leave(_level)
	await _ticks(70)
	await _press("pause")
	assert_object(_level.pause_menu()).is_null()
	assert_bool(get_tree().paused).is_false()


func test_pause_menu_dims_the_whole_screen() -> void:
	await _start()
	await _press("pause")
	var menu: PauseMenu = _level.pause_menu()
	assert_vector(menu.size).is_equal(menu.get_viewport_rect().size)
	assert_vector((menu.get_node("Dim") as Control).size).is_equal(menu.size)


## Draft 67: what you carry is named beside the buttons.
func test_pause_menu_counts_what_you_carry() -> void:
	await _start()
	_level.loot.haul.add_item("scrap_plating", 5)
	_level.loot.haul.add_bits(1240)
	await _press("pause")
	var carry: Label = _level.pause_menu().get_node("Carry")
	assert_str(carry.text).is_equal("You carry 1,240 bits and 5 things.")
	assert_str(_level.pause_menu().notes_text()).contains(PauseNotes.NOTHING_TRACKED)


func test_pause_settings_open_over_the_menu_still_paused() -> void:
	await _start()
	await _press("pause")
	await _press("ui_down")
	await _press("ui_accept")
	assert_object(_level.pause_menu().settings()).is_not_null()
	assert_bool(get_tree().paused).is_true()
	await _press("ui_cancel")
	assert_object(_level.pause_menu().settings()).is_null()
	assert_bool(_level.pause_menu().is_open()).is_true()
	assert_bool(get_tree().paused).is_true()
