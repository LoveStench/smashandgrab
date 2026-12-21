extends GdUnitTestSuite
## Which picture a bulkhead cell shows (BulkheadFrames, Draft 49): the piece
## along the door, its wall direction, and the frame from state, time since
## the change and HP.

const OPEN := Bulkheads.State.OPEN
const CLOSED := Bulkheads.State.CLOSED
const BROKEN := Bulkheads.State.BROKEN


func test_piece_single_cell_is_single() -> void:
	assert_int(BulkheadFrames.piece(0, 1)).is_equal(BulkheadFrames.SINGLE)


func test_piece_zero_count_is_single() -> void:
	assert_int(BulkheadFrames.piece(0, 0)).is_equal(BulkheadFrames.SINGLE)


func test_piece_ends_and_middle_of_a_long_door() -> void:
	assert_int(BulkheadFrames.piece(0, 4)).is_equal(BulkheadFrames.FIRST)
	assert_int(BulkheadFrames.piece(1, 4)).is_equal(BulkheadFrames.MIDDLE)
	assert_int(BulkheadFrames.piece(2, 4)).is_equal(BulkheadFrames.MIDDLE)
	assert_int(BulkheadFrames.piece(3, 4)).is_equal(BulkheadFrames.LAST)


func test_piece_two_cells_are_first_and_last() -> void:
	assert_int(BulkheadFrames.piece(0, 2)).is_equal(BulkheadFrames.FIRST)
	assert_int(BulkheadFrames.piece(1, 2)).is_equal(BulkheadFrames.LAST)


func test_piece_out_of_range_index_is_clamped_to_an_end() -> void:
	assert_int(BulkheadFrames.piece(-1, 3)).is_equal(BulkheadFrames.FIRST)
	assert_int(BulkheadFrames.piece(9, 3)).is_equal(BulkheadFrames.LAST)


func test_is_horizontal_row_of_cells_is_true() -> void:
	assert_bool(BulkheadFrames.is_horizontal([Vector2i(4, 2), Vector2i(5, 2)])).is_true()


func test_is_horizontal_column_of_cells_is_false() -> void:
	assert_bool(BulkheadFrames.is_horizontal([Vector2i(4, 2), Vector2i(4, 3)])).is_false()


func test_is_horizontal_single_cell_is_true() -> void:
	assert_bool(BulkheadFrames.is_horizontal([Vector2i(4, 2)])).is_true()


func test_sorted_orders_a_column_top_to_bottom() -> void:
	var cells: Array[Vector2i] = BulkheadFrames.sorted(
		[Vector2i(3, 9), Vector2i(3, 7), Vector2i(3, 8)]
	)
	assert_array(cells).is_equal([Vector2i(3, 7), Vector2i(3, 8), Vector2i(3, 9)])


func test_sorted_orders_a_row_left_to_right() -> void:
	var cells: Array[Vector2i] = BulkheadFrames.sorted([Vector2i(6, 1), Vector2i(5, 1)])
	assert_array(cells).is_equal([Vector2i(5, 1), Vector2i(6, 1)])


func test_frame_open_and_settled_is_open() -> void:
	assert_int(BulkheadFrames.frame(OPEN, INF, 1.0, 0.2)).is_equal(BulkheadFrames.OPEN)


func test_frame_closed_and_settled_is_shut() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, INF, 1.0, 0.2)).is_equal(BulkheadFrames.SHUT)


func test_frame_closing_starts_open_and_passes_the_between_frames() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, 0.0, 1.0, 0.3)).is_equal(BulkheadFrames.OPEN)
	assert_int(BulkheadFrames.frame(CLOSED, 0.1, 1.0, 0.3)).is_equal(1)
	assert_int(BulkheadFrames.frame(CLOSED, 0.2, 1.0, 0.3)).is_equal(2)
	assert_int(BulkheadFrames.frame(CLOSED, 0.3, 1.0, 0.3)).is_equal(BulkheadFrames.SHUT)


func test_frame_opening_runs_shut_to_open() -> void:
	assert_int(BulkheadFrames.frame(OPEN, 0.0, 1.0, 0.3)).is_equal(BulkheadFrames.SHUT)
	assert_int(BulkheadFrames.frame(OPEN, 0.1, 1.0, 0.3)).is_equal(2)
	assert_int(BulkheadFrames.frame(OPEN, 0.2, 1.0, 0.3)).is_equal(1)
	assert_int(BulkheadFrames.frame(OPEN, 0.3, 1.0, 0.3)).is_equal(BulkheadFrames.OPEN)


func test_frame_shut_at_half_hp_is_battered() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, INF, 0.5, 0.2)).is_equal(BulkheadFrames.BATTERED)


func test_frame_shut_above_half_hp_is_not_battered() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, INF, 0.51, 0.2)).is_equal(BulkheadFrames.SHUT)


func test_frame_closing_at_low_hp_animates_before_battered() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, 0.1, 0.1, 0.3)).is_equal(1)


func test_frame_broken_is_broken_at_any_time() -> void:
	assert_int(BulkheadFrames.frame(BROKEN, 0.0, 0.0, 0.2)).is_equal(BulkheadFrames.BROKEN)
	assert_int(BulkheadFrames.frame(BROKEN, INF, 1.0, 0.2)).is_equal(BulkheadFrames.BROKEN)


func test_frame_zero_or_negative_seconds_skips_the_animation() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, 0.0, 1.0, 0.0)).is_equal(BulkheadFrames.SHUT)
	assert_int(BulkheadFrames.frame(OPEN, 0.0, 1.0, -1.0)).is_equal(BulkheadFrames.OPEN)


func test_frame_negative_since_is_the_start() -> void:
	assert_int(BulkheadFrames.frame(CLOSED, -5.0, 1.0, 0.2)).is_equal(BulkheadFrames.OPEN)


func test_coords_horizontal_uses_the_top_rows() -> void:
	assert_vector(BulkheadFrames.coords(true, BulkheadFrames.LAST, 3)).is_equal(Vector2i(3, 2))


func test_coords_vertical_uses_the_bottom_rows() -> void:
	assert_vector(BulkheadFrames.coords(false, BulkheadFrames.FIRST, 5)).is_equal(Vector2i(5, 4))
