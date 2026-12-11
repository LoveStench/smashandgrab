extends GdUnitTestSuite
## The game flow through Main (Stage 5 step 2), on generated levels: the game
## opens at the mothership, which is the hulk picker until the mothership
## screen exists; choosing a hulk launches a raid on it (cue hulk_select); a
## death goes home to the picker, an extraction goes through the pod screen
## first; F8 switches the raid between generated and test level. Moved here
## from generated_level_test when the picker left the raid.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _main: Main


func before_test() -> void:
	_cues.clear()
	Session.reset()
	Session.offer_seed = 4242
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Session.reset()


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


## A generated raid on the chosen hulk, quiet and (optionally) unkillable.
func _raid(invulnerable: bool) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.generated = true
	level.place_sleepers = false
	level.invulnerable = invulnerable
	level.write_run_log = false
	return level


func _start(invulnerable: bool = false) -> void:
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.write_run_log = false
	_main.make_raid = _raid.bind(invulnerable)
	_runner = scene_runner(_main)
	await _ticks(2)


func test_flow_game_opens_at_the_hulk_picker() -> void:
	await _start()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_main.hulk_picker()).is_not_null()
	assert_object(_main.raid()).is_null()


func test_flow_hulk_picker_fills_the_screen() -> void:
	await _start()
	var picker: HulkPicker = _main.hulk_picker()
	await _ticks(2)
	assert_vector(picker.size).is_equal(picker.get_viewport_rect().size)


func test_flow_hulk_picker_cards_fit_at_960x540() -> void:
	await _start()
	var picker: HulkPicker = _main.hulk_picker()
	picker.size = Vector2(960, 540)
	var screen := Rect2(Vector2.ZERO, picker.size)
	for i: int in picker.hulks.size():
		assert_bool(screen.encloses(picker.card_rect(i))).is_true()


func test_flow_picking_a_hulk_launches_on_it() -> void:
	await _start()
	var offer: Array[HulkDef] = _main.hulk_picker().hulks
	await _press("pick_hulk_2")
	assert_object(Session.hulk).is_same(offer[1])
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_object(_main.raid()).is_not_null()
	assert_bool(_main.raid().driven).is_true()
	assert_object(_main.raid().level.hulk).is_same(offer[1])
	assert_array(_cues).contains([&"hulk_select"])


func test_flow_death_goes_home_to_the_picker() -> void:
	await _start()
	await _press("pick_hulk_1")
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	assert_str(_main.raid().hud().run_end_text()).contains("F  to the mothership")
	await _press("interact")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_main.hulk_picker()).is_not_null()
	assert_object(_main.pod_screen()).is_null()


func test_flow_extraction_goes_through_the_pod_screen_home() -> void:
	await _start(true)
	await _press("pick_hulk_1")
	var raid: RaidLevel = _main.raid()
	raid.raid_def.pod_seconds = 1.0
	raid.player.position = raid.layout.pods[0]
	await _ticks(70)
	await _press("interact")
	assert_object(_main.pod_screen()).is_not_null()
	_main.pod_screen().try_launch()
	await _ticks(2)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_main.hulk_picker()).is_not_null()


func test_flow_f8_switches_the_raid_to_the_test_level() -> void:
	await _start(true)
	await _press("pick_hulk_1")
	var first: RaidLevel = _main.raid()
	await _press("debug_test_level")
	assert_object(_main.raid()).is_not_same(first)
	assert_bool(_main.raid().generated).is_false()
	assert_bool(_main.raid().driven).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
