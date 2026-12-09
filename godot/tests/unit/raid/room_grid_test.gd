extends GdUnitTestSuite


func test_from_rows_hash_is_solid_and_dot_is_floor() -> void:
	var grid: RoomGrid = RoomGrid.from_rows(PackedStringArray(["#.", ".S"]))
	assert_bool(grid.is_solid(Vector2i(0, 0))).is_true()
	assert_bool(grid.is_solid(Vector2i(1, 0))).is_false()
	assert_bool(grid.is_solid(Vector2i(1, 1))).is_false()


func test_from_rows_short_row_is_padded_with_wall() -> void:
	var grid: RoomGrid = RoomGrid.from_rows(PackedStringArray(["...", "."]))
	assert_int(grid.width).is_equal(3)
	assert_bool(grid.is_solid(Vector2i(2, 1))).is_true()


func test_is_solid_outside_grid_is_true() -> void:
	var grid: RoomGrid = RoomGrid.from_rows(PackedStringArray(["..", ".."]))
	assert_bool(grid.is_solid(Vector2i(-1, 0))).is_true()
	assert_bool(grid.is_solid(Vector2i(0, 2))).is_true()


func test_world_to_cell_negative_world_rounds_down() -> void:
	assert_vector(RoomGrid.world_to_cell(Vector2(-1, 31.9))).is_equal(Vector2i(-1, 0))


func test_cell_center_is_middle_of_tile() -> void:
	assert_vector(RoomGrid.cell_center(Vector2i(1, 2))).is_equal(Vector2(48, 80))


func test_new_grid_zero_size_has_no_cells() -> void:
	var grid := RoomGrid.new(0, 0)
	assert_bool(grid.is_solid(Vector2i.ZERO)).is_true()


func test_new_grid_negative_size_is_clamped_to_zero() -> void:
	var grid := RoomGrid.new(-3, -3)
	assert_int(grid.width).is_equal(0)


func test_is_clear_open_block_is_true() -> void:
	var grid: RoomGrid = TestDefs.open_grid(6, 6)
	assert_bool(grid.is_clear(Vector2i(2, 2))).is_true()


func test_is_clear_next_to_wall_is_false() -> void:
	var grid: RoomGrid = TestDefs.open_grid(6, 6)
	assert_bool(grid.is_clear(Vector2i(1, 2))).is_false()


func test_is_clear_updates_after_set_solid() -> void:
	var grid: RoomGrid = TestDefs.open_grid(8, 8)
	assert_bool(grid.is_clear(Vector2i(3, 3))).is_true()
	grid.set_solid(Vector2i(4, 4), true)
	assert_bool(grid.is_clear(Vector2i(3, 3))).is_false()


func test_is_clear_outside_grid_is_false() -> void:
	assert_bool(TestDefs.open_grid(6, 6).is_clear(Vector2i(-1, 2))).is_false()


func test_walkable_mask_updates_after_set_solid() -> void:
	var grid: RoomGrid = TestDefs.open_grid(4, 4)
	assert_int(grid.walkable_mask()[1 * 4 + 1]).is_equal(1)
	grid.set_solid(Vector2i(1, 1), true)
	assert_int(grid.walkable_mask()[1 * 4 + 1]).is_equal(0)


func test_from_rows_tilde_is_gap_not_solid() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["#~#"]))
	assert_bool(grid.is_gap(Vector2i(1, 0))).is_true()
	assert_bool(grid.is_solid(Vector2i(1, 0))).is_false()


func test_blocks_gap_blocks_walker_not_flyer() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray([".~."]))
	assert_bool(grid.blocks(Vector2i(1, 0), true)).is_true()
	assert_bool(grid.blocks(Vector2i(1, 0), false)).is_false()


func test_set_door_closed_is_solid_with_cost() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["..."]))
	grid.set_door(Vector2i(1, 0), true, 9)
	assert_bool(grid.is_solid(Vector2i(1, 0))).is_true()
	assert_int(grid.field_costs(true)[1]).is_equal(9)


func test_set_door_open_clears_solid_and_cost() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["..."]))
	grid.set_door(Vector2i(1, 0), true, 9)
	grid.set_door(Vector2i(1, 0), false, 9)
	assert_bool(grid.is_solid(Vector2i(1, 0))).is_false()
	assert_int(grid.field_costs(true)[1]).is_equal(1)


func test_field_costs_gap_blocks_ground_but_not_air() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["#~."]))
	assert_array(Array(grid.field_costs(true))).is_equal([0, 0, 1])
	assert_array(Array(grid.field_costs(false))).is_equal([0, 1, 1])


func test_is_clear_gap_next_door_is_not_clear_for_walker_but_clear_for_flyer() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray([".....", ".....", "..~..", ".....", "....."]))
	assert_bool(grid.is_clear(Vector2i(2, 1), true)).is_false()
	assert_bool(grid.is_clear(Vector2i(2, 1), false)).is_true()


func test_line_clear_blocked_by_wall_not_by_gap() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["#######", "#..~..#", "#..#..#", "#######"]))
	assert_bool(
		grid.line_clear(RoomGrid.cell_center(Vector2i(1, 1)), RoomGrid.cell_center(Vector2i(5, 1)))
	).is_true()
	assert_bool(
		grid.line_clear(RoomGrid.cell_center(Vector2i(1, 2)), RoomGrid.cell_center(Vector2i(5, 2)))
	).is_false()
