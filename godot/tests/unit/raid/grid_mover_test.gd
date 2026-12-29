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


## Bug (playtest 2026-12-11, bugs/ screenshot): enemies stood on gaps. Knocks
## add up (eight shotgun pellets, half-rate ticks), and a step over a tile
## jumped past the gap's near edge into it.
func test_move_big_step_never_lands_in_a_gap() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["#########", "#..~~...#", "#..~~...#", "#########"])
	)
	for amount: float in [20.0, 40.0, 60.0, 90.0]:
		var to: Vector2 = GridMover.move(grid, Vector2(80, 48), Vector2(amount, 0), 8.0)
		assert_float(to.x).override_failure_message("step %s" % amount).is_less_equal(
			96.0 - 8.0 + 0.02
		)


func test_move_big_step_never_crosses_a_wall() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["#######", "#..#..#", "#..#..#", "#######"]))
	var to: Vector2 = GridMover.move(grid, Vector2(80, 48), Vector2(70, 0), 8.0)
	assert_float(to.x).is_less_equal(96.0 - 8.0 + 0.02)


func test_move_big_step_in_open_space_moves_fully() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["##########", "#........#", "#........#", "##########"])
	)
	var to: Vector2 = GridMover.move(grid, Vector2(48, 48), Vector2(100, 10), 8.0)
	assert_vector(to).is_equal_approx(Vector2(148, 58), Vector2(0.01, 0.01))


# Where a radius 9 player stops under a wall whose bottom is y 64.
const FLUSH := 64.0 + 9.0 + GridMover.SKIN


# A block at (2,1); open floor round it.
func _corner_grid() -> RoomGrid:
	return RoomGrid.from_rows(PackedStringArray(["......", "..#...", "......", "......"]))


func test_round_corner_small_overlap_steps_aside() -> void:
	var to: Vector2 = GridMover.round_corner(
		_corner_grid(),
		Vector2(60, FLUSH),
		Vector2(0, -2),
		9.0,
	)
	assert_vector(to).is_equal_approx(Vector2(58, FLUSH), Vector2(0.02, 0.02))


func test_round_corner_far_side_steps_the_other_way() -> void:
	var to: Vector2 = GridMover.round_corner(
		_corner_grid(),
		Vector2(100, FLUSH),
		Vector2(0, -2),
		9.0,
	)
	assert_vector(to).is_equal_approx(Vector2(102, FLUSH), Vector2(0.02, 0.02))


func test_round_corner_square_on_stays_put() -> void:
	var at := Vector2(80, FLUSH)
	assert_vector(GridMover.round_corner(_corner_grid(), at, Vector2(0, -2), 9.0)).is_equal(at)


func test_round_corner_big_overlap_stays_put() -> void:
	var at := Vector2(67, FLUSH)
	assert_vector(GridMover.round_corner(_corner_grid(), at, Vector2(0, -2), 9.0)).is_equal(at)


func test_round_corner_diagonal_or_no_push_stays_put() -> void:
	var at := Vector2(60, FLUSH)
	assert_vector(GridMover.round_corner(_corner_grid(), at, Vector2(2, -2), 9.0)).is_equal(at)
	assert_vector(GridMover.round_corner(_corner_grid(), at, Vector2.ZERO, 9.0)).is_equal(at)


func test_round_corner_never_steps_into_a_gap() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray([".....", "..#..", ".~...", "....."]))
	var at := Vector2(73.02, FLUSH)
	var to: Vector2 = GridMover.round_corner(grid, at, Vector2(0, -2), 9.0)
	assert_float(to.x).is_greater_equal(73.0)


func test_stopped_way_blocked_free_and_still() -> void:
	var at := Vector2(50, 50)
	assert_vector(GridMover.stopped_way(at, at, Vector2(3, 0))).is_equal(Vector2.RIGHT)
	assert_vector(GridMover.stopped_way(at, at + Vector2(3, 0), Vector2(3, 0))).is_equal(
		Vector2.ZERO
	)
	assert_vector(GridMover.stopped_way(at, at, Vector2.ZERO)).is_equal(Vector2.ZERO)
