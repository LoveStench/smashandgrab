extends GdUnitTestSuite
## The minimap and the arrows that lead you (Draft 102), in a small level.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
## The pod is the far side of a wall, with the way round at the bottom. D is a bulkhead.
const ROWS: Array[String] = [
	"################################",
	"#.....#........................#",
	"#..P..#..O.....................#",
	"#.....#........................#",
	"#.....#........................#",
	"#.....#........................#",
	"#.....#........................#",
	"#.....#........................#",
	"#.....D........................#",
	"#.....D........................#",
	"################################",
]

var _cues: Array[StringName] = []
var _root: String
var _was: String
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	_root = SaveScratch.make()
	_was = Settings.path
	Settings.path = _root.path_join("settings.cfg")
	Settings.values.reset()
	CueBus.cue.connect(_record_cue)
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(ROWS)
	_level.place_sleepers = false
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_runner = scene_runner(_level)
	await _frames(3)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Settings.path = _was
	Settings.values.load_from(_was)
	Settings.apply()
	SaveScratch.remove(_root)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _runner.await_input_processed()
	await _frames(2)


func test_minimap_starts_in_the_corner_with_this_room() -> void:
	var minimap: Minimap = _level.hud().minimap()
	assert_bool(minimap.visible).is_true()
	assert_int(minimap.view).is_equal(Minimap.View.CORNER)
	assert_bool(_level.map.is_seen(Vector2i(3, 2))).is_true()
	assert_bool(_level.map.is_seen(Vector2i(25, 2))).is_false()


func test_minimap_key_goes_round_the_views_and_is_remembered() -> void:
	var minimap: Minimap = _level.hud().minimap()
	await _press("map")
	assert_int(minimap.view).is_equal(Minimap.View.OVER)
	assert_array(_cues).contains([&"ui_select"])
	var kept := GameSettings.new()
	kept.load_from(Settings.path)
	assert_int(kept.map_view).is_equal(Minimap.View.OVER)
	await _press("map")
	assert_bool(minimap.visible).is_false()
	await _press("map")
	assert_bool(minimap.visible).is_true()


func test_minimap_room_appears_when_you_walk_in() -> void:
	_level.player.position = RoomGrid.cell_center(Vector2i(20, 5))
	await _frames(2)
	assert_bool(_level.map.is_seen(Vector2i(25, 2))).is_true()


func test_minimap_shut_bulkhead_gets_a_bar() -> void:
	assert_int(_level.hud().minimap().shut.size()).is_equal(0)
	_level.player.position = RoomGrid.cell_center(Vector2i(5, 8))
	await _frames(1)
	await _press("interact")
	assert_int(_level.hud().minimap().shut.size()).is_equal(1)


func test_minimap_goes_when_the_run_ends() -> void:
	_level.run.died("swarm")
	await _frames(3)
	assert_bool(_level.hud().minimap().visible).is_false()


## The pod is on screen, six tiles away, and a wall stands between: the arrow leads
## down to the bulkhead.
func test_arrow_leads_round_the_wall() -> void:
	_level.pointers.look()
	var arrow: PodArrow = _level.hud().pod_arrow()
	assert_bool(arrow.visible).is_true()
	assert_float(arrow.spot().y).is_greater(PodArrow.CENTRE.y)
	assert_int(arrow.metres()).is_greater(8)
