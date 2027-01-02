extends GdUnitTestSuite
## The vines that close every doorway once the First seed is taken (Draft 110).

const DOOR: Array[Vector2i] = [Vector2i(4, 5), Vector2i(5, 5)]
const OTHER: Array[Vector2i] = [Vector2i(10, 5)]
const CUTS := 3
const DAMAGE := 40.0

var _grid: RoomGrid
var _vines: RaidVines


func before_test() -> void:
	_grid = TestDefs.open_grid(16, 12)
	_vines = RaidVines.new(DOOR + OTHER, CUTS, DAMAGE)


func _at(cell: Vector2i) -> Vector2:
	return RoomGrid.cell_center(cell)


func test_vines_tiles_side_by_side_are_one_doorway() -> void:
	assert_int(_vines.count()).is_equal(2)


func test_vines_stop_nobody_until_they_close() -> void:
	assert_bool(_vines.has(DOOR[0])).is_false()
	assert_bool(_grid.stops_player(DOOR[0])).is_false()


func test_vines_closed_stop_you_and_not_the_swarm() -> void:
	_vines.close(_grid)
	assert_bool(_vines.has(DOOR[0])).is_true()
	assert_bool(_grid.stops_player(DOOR[0])).is_true()
	assert_bool(_grid.is_solid(DOOR[0])).is_false()


func test_vines_three_slashes_open_the_whole_doorway() -> void:
	_vines.close(_grid)
	for k: int in CUTS:
		assert_bool(_vines.has(DOOR[1])).is_true()
		_vines.slash(_at(DOOR[0] + Vector2i.DOWN), Vector2.UP, 40.0, 120.0)
	assert_bool(_vines.has(DOOR[1])).is_false()
	assert_bool(_grid.stops_player(DOOR[1])).is_false()
	assert_int(_vines.cut_at.size()).is_equal(CUTS - 1)
	assert_int(_vines.opened_at.size()).is_equal(1)


func test_vines_a_slash_counts_once_for_a_doorway() -> void:
	_vines.close(_grid)
	assert_int(_vines.slash(_at(Vector2i(4, 6)), Vector2.UP, 60.0, 180.0)).is_equal(1)
	assert_int(_vines.standing()[DOOR[0]]).is_equal(1)


func test_vines_shots_add_up_to_a_cut() -> void:
	_vines.close(_grid)
	_vines.hurt(DOOR[0], DAMAGE - 1.0)
	assert_int(_vines.cut_at.size()).is_equal(0)
	_vines.hurt(DOOR[1], 1.0)
	assert_int(_vines.cut_at.size()).is_equal(1)


func test_vines_a_blast_opens_the_doorway_it_touches_and_no_other() -> void:
	_vines.close(_grid)
	_vines.blast(_at(DOOR[0]), 30.0)
	assert_bool(_vines.has(DOOR[0])).is_false()
	assert_bool(_vines.has(OTHER[0])).is_true()


func test_vines_more_damage_on_an_open_doorway_does_nothing() -> void:
	_vines.close(_grid)
	_vines.hurt(OTHER[0], DAMAGE * CUTS)
	_vines.clear_events()
	_vines.hurt(OTHER[0], DAMAGE * CUTS)
	assert_int(_vines.opened_at.size()).is_equal(0)


func test_vines_show_more_wear_with_every_cut() -> void:
	assert_int(VinesView.row_for(0, CUTS)).is_equal(0)
	assert_int(VinesView.row_for(CUTS - 1, CUTS)).is_equal(VinesView.ROWS - 1)
