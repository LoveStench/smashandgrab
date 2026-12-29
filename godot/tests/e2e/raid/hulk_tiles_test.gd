extends GdUnitTestSuite
## The raid in its real tiles (Draft 47): every cell but gaps is painted
## with the front-facing tiles, and a biome prop breaks into loot with its
## cues but stays standing (solid, drawn broken).

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
# A cabinet prop at (6,2), a gap at (12,3).
const ROOM: Array[String] = [
	"################",
	"################",
	"#..P..Y........#",
	"#...........~..#",
	"#.............O#",
	"################",
]
const PROP := Vector2i(6, 2)

var _cues: Array[StringName] = []
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _start() -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(ROOM)
	_level.place_sleepers = false
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	scene_runner(_level)
	await _ticks(2)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func test_hulk_tiles_paint_every_cell_but_gaps() -> void:
	await _start()
	var painted: int = _level.hulk_tiles.get_used_cells().size()
	assert_int(painted).is_equal(ROOM.size() * ROOM[0].length() - 1)
	assert_int(_level.hulk_tiles.get_cell_source_id(Vector2i(12, 3))).is_equal(-1)
	assert_int(_level.hulk_tiles.get_cell_atlas_coords(Vector2i(5, 1)).y).is_equal(
		HulkTiles.FACE_ROW
	)


func test_hulk_tiles_test_level_is_industrial_without_growth() -> void:
	await _start()
	assert_int(_level.hulk_tiles.get_cell_source_id(Vector2i(2, 2))).is_equal(0)
	assert_int(_level.hulk_growth.get_used_cells().size()).is_equal(0)


func test_hulk_tiles_prop_breaks_into_loot_and_stays_standing() -> void:
	await _start()
	var i: int = _level.containers.index_at(PROP)
	assert_str(_level.containers.def_of(i).id).is_equal("cabinet")
	_level.projectiles.fire(
		Vector2(100, 80),
		Vector2.RIGHT,
		TestDefs.weapon({ "damage": 200.0 }),
		0,
	)
	await _ticks(20)
	assert_bool(_level.containers.is_broken(i)).is_true()
	assert_bool(_level.grid.is_solid(PROP)).is_true()
	assert_array(_cues).contains([&"container_break", &"loot_burst"])
	assert_int(_level.container_view().drawn_count()).is_equal(1)


func test_hulk_tiles_prop_tops_draw_over_the_creatures_and_player() -> void:
	await _start()
	var tops: Node = _level.get_node("PropTops")
	assert_int(tops.get_index()).is_greater(_level.player.get_index())
	assert_int(tops.get_index()).is_greater(_level.swarm_view().get_index())
	assert_int((tops as PropTops).count()).is_equal(1)


func test_hulk_tiles_pushing_a_prop_lights_its_side() -> void:
	await _start()
	_level.player.position = RoomGrid.cell_center(PROP + Vector2i.DOWN)
	Input.action_press("move_up")
	await _ticks(30)
	var lit: bool = (_level.get_node("BlockHint") as BlockHint).is_lit()
	Input.action_release("move_up")
	assert_bool(lit).is_true()
