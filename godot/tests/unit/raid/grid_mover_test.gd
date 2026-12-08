extends GdUnitTestSuite

var _grid: RoomGrid


func before_test() -> void:
	# Wall column at x = 3 (pixels 96..128).
	_grid = RoomGrid.from_rows(
		PackedStringArray(["######", "#..#.#", "#..#.#", "#....#", "######"])
	)


func test_move_in_open_space_moves_fully() -> void:
	var to: Vector2 = GridMover.move(_grid, Vector2(48, 48), Vector2(5, 3), 8.0)
	assert_vector(to).is_equal_approx(Vector2(53, 51), Vector2(0.001, 0.001))


func test_move_into_wall_right_stops_at_wall_face() -> void:
	var to: Vector2 = GridMover.move(_grid, Vector2(80, 48), Vector2(20, 0), 8.0)
	assert_float(to.x).is_equal_approx(96.0 - 8.0, 0.02)


func test_move_into_wall_left_stops_at_wall_face() -> void:
	var to: Vector2 = GridMover.move(_grid, Vector2(42, 48), Vector2(-20, 0), 8.0)
	assert_float(to.x).is_equal_approx(32.0 + 8.0, 0.02)


func test_move_diagonal_into_wall_slides_along_it() -> void:
	var to: Vector2 = GridMover.move(_grid, Vector2(86, 48), Vector2(10, 10), 8.0)
	assert_float(to.x).is_less_equal(88.0)
	assert_float(to.y).is_equal_approx(58.0, 0.001)


func test_move_up_into_wall_stops_below_it() -> void:
	var to: Vector2 = GridMover.move(_grid, Vector2(48, 44), Vector2(0, -10), 8.0)
	assert_float(to.y).is_equal_approx(40.0, 0.02)


func test_move_zero_motion_stays_put() -> void:
	assert_vector(GridMover.move(_grid, Vector2(48, 48), Vector2.ZERO, 8.0)).is_equal(
		Vector2(48, 48)
	)


func test_move_through_gap_below_wall_is_allowed() -> void:
	var to: Vector2 = GridMover.move(_grid, Vector2(90, 112), Vector2(20, 0), 8.0)
	assert_float(to.x).is_equal(110.0)


func test_move_fast_path_matches_full_check_in_open_space() -> void:
	var grid: RoomGrid = TestDefs.open_grid(10, 10)
	var from := Vector2(150, 150)
	var motion := Vector2(5, -6)
	var fast: Vector2 = GridMover.move(grid, from, motion, 8.0)
	var full: Vector2 = GridMover.move(grid, from, motion, 15.9)
	assert_vector(fast).is_equal(from + motion)
	assert_vector(full).is_equal(from + motion)


func test_move_large_step_skips_fast_path_and_still_stops_at_wall() -> void:
	var grid: RoomGrid = TestDefs.open_grid(6, 6)
	var to: Vector2 = GridMover.move(grid, Vector2(80, 80), Vector2(-30, 0), 8.0)
	assert_float(to.x).is_greater_equal(32.0 + 8.0)


func test_move_walker_stops_at_gap_flyer_crosses() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["#####", "#.~.#", "#####"]))
	var start := Vector2(48, 48)
	var walker: Vector2 = GridMover.move(grid, start, Vector2(20, 0), 8.0, true)
	var flyer: Vector2 = GridMover.move(grid, start, Vector2(20, 0), 8.0, false)
	assert_float(walker.x).is_less_equal(64.0 - 8.0)
	assert_float(flyer.x).is_equal_approx(68.0, 0.001)
