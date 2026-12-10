extends GdUnitTestSuite
## PodGridView's cell maths (the drawing itself is checked in screenshots).


func _grid(total: int = 30) -> PodGridView:
	var grid: PodGridView = auto_free(PodGridView.new())
	grid.columns = 11
	grid.rows = 6
	grid.cells = total
	return grid


func test_pod_grid_cell_center_round_trips_through_cell_at() -> void:
	var grid: PodGridView = _grid()
	for index: int in [0, 10, 11, 29]:
		assert_int(grid.cell_at(grid.cell_center(index))).is_equal(index)


func test_pod_grid_gap_between_cells_is_no_cell() -> void:
	var grid: PodGridView = _grid()
	assert_int(grid.cell_at(Vector2(PodGridView.CELL + 2, 5))).is_equal(-1)


func test_pod_grid_outside_is_no_cell() -> void:
	var grid: PodGridView = _grid()
	assert_int(grid.cell_at(Vector2(-3, 5))).is_equal(-1)
	assert_int(grid.cell_at(Vector2(5, 9999))).is_equal(-1)


func test_pod_grid_cell_past_the_total_is_no_cell() -> void:
	var grid: PodGridView = _grid(3)
	assert_int(grid.cell_at(grid.cell_center(4))).is_equal(-1)


func test_pod_grid_scrolled_rows_shift_the_index() -> void:
	var grid: PodGridView = _grid(100)
	grid.first_row = 2
	assert_int(grid.cell_at(grid.cell_center(22))).is_equal(22)
	assert_int(grid.cell_at(Vector2(5, 5))).is_equal(22)


func test_pod_grid_uid_at_empty_cell_is_minus_one() -> void:
	var grid: PodGridView = _grid()
	grid.slots = [PodSlot.make(7, "smg", 1)]
	assert_int(grid.uid_at(0)).is_equal(7)
	assert_int(grid.uid_at(1)).is_equal(-1)
	assert_int(grid.uid_at(-1)).is_equal(-1)
