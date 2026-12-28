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


func _open(w: int, h: int) -> RoomGrid:
	return TestDefs.open_grid(w, h)


func test_is_clear_updates_locally_after_set_gap() -> void:
	var grid: RoomGrid = _open(10, 10)
	assert_bool(grid.is_clear(Vector2i(4, 4))).is_true()
	grid.set_gap(Vector2i(5, 5), true)
	assert_bool(grid.is_clear(Vector2i(4, 4), true)).is_false()
	assert_bool(grid.is_clear(Vector2i(4, 4), false)).is_true()


func test_is_clear_updates_locally_after_door_opens() -> void:
	var grid: RoomGrid = _open(10, 10)
	grid.set_door(Vector2i(5, 5), true, 10)
	assert_bool(grid.is_clear(Vector2i(4, 4))).is_false()
	grid.set_door(Vector2i(5, 5), false, 0)
	assert_bool(grid.is_clear(Vector2i(4, 4))).is_true()


func test_set_door_cost_change_updates_field_costs() -> void:
	var grid: RoomGrid = _open(10, 10)
	grid.set_door(Vector2i(5, 5), true, 10)
	assert_int(grid.field_costs(true)[5 * 10 + 5]).is_equal(10)
	grid.set_door(Vector2i(5, 5), true, 4)
	assert_int(grid.field_costs(true)[5 * 10 + 5]).is_equal(4)
	assert_bool(grid.is_clear(Vector2i(4, 4))).is_false()


func test_block_mask_matches_blocks() -> void:
	var grid: RoomGrid = _open(6, 6)
	grid.set_gap(Vector2i(2, 2), true)
	grid.set_door(Vector2i(3, 3), true, 5)
	for y: int in 6:
		for x: int in 6:
			var i: int = y * 6 + x
			assert_bool(grid.block_mask(true)[i] != 0).is_equal(grid.blocks(Vector2i(x, y), true))
			assert_bool(grid.block_mask(false)[i] != 0).is_equal(grid.blocks(Vector2i(x, y), false))


## Local updates must agree with a full rebuild after any sequence of edits.
func test_local_cache_updates_match_a_fresh_grid() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var grid: RoomGrid = _open(12, 9)
	grid.is_clear(Vector2i(1, 1))
	grid.field_costs(true)
	for k: int in 60:
		var cell := Vector2i(rng.randi_range(1, 10), rng.randi_range(1, 7))
		match rng.randi_range(0, 2):
			0:
				grid.set_solid(cell, rng.randf() < 0.5)
			1:
				grid.set_gap(cell, rng.randf() < 0.5)
			2:
				grid.set_door(cell, rng.randf() < 0.5, rng.randi_range(1, 20))
	var fresh := RoomGrid.new(12, 9)
	for y: int in 9:
		for x: int in 12:
			var c := Vector2i(x, y)
			fresh.set_door(c, grid.door_cost(c) > 0, grid.door_cost(c))
			fresh.set_solid(c, grid.is_solid(c))
			fresh.set_gap(c, grid.is_gap(c))
	for y: int in 9:
		for x: int in 12:
			var c := Vector2i(x, y)
			assert_bool(grid.is_clear(c, true)).is_equal(fresh.is_clear(c, true))
			assert_bool(grid.is_clear(c, false)).is_equal(fresh.is_clear(c, false))
	assert_array(Array(grid.field_costs(true))).is_equal(Array(fresh.field_costs(true)))
	assert_array(Array(grid.field_costs(false))).is_equal(Array(fresh.field_costs(false)))


func test_clear_mask_matches_is_clear_for_every_cell() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["#######", "#.....#", "#..~..#", "#.#...#", "#.....#", "#######"])
	)
	for ground: bool in [true, false]:
		var mask: PackedByteArray = grid.clear_mask(ground)
		for y: int in grid.height:
			for x: int in grid.width:
				var expected: bool = grid.is_clear(Vector2i(x, y), ground)
				assert_bool(mask[y * grid.width + x] == 1).is_equal(expected)


func test_clear_mask_follows_a_door_closing() -> void:
	var grid: RoomGrid = _open(10, 10)
	grid.set_door(Vector2i(5, 5), true, 10)
	assert_int(grid.clear_mask(true)[4 * 10 + 4]).is_equal(0)
	assert_int(grid.clear_mask(true)[2 * 10 + 2]).is_equal(1)


func test_door_costs_match_door_cost_for_every_cell() -> void:
	var grid: RoomGrid = _open(6, 6)
	grid.set_door(Vector2i(2, 3), true, 7)
	var costs: PackedByteArray = grid.door_costs()
	for y: int in grid.height:
		for x: int in grid.width:
			assert_int(costs[y * grid.width + x]).is_equal(grid.door_cost(Vector2i(x, y)))
	assert_int(costs[3 * 6 + 2]).is_equal(7)


## The Heart's gates (Draft 68): shut for the player, then open again.
func test_vent_taken_away_lets_the_player_through_again() -> void:
	var grid: RoomGrid = _open(8, 8)
	var cell := Vector2i(4, 4)
	grid.set_vent(cell)
	assert_int(grid.player_mask()[4 * 8 + 4]).is_equal(1)
	assert_bool(grid.vent_near(Vector2i(5, 5))).is_true()
	grid.set_vent(cell, false)
	assert_int(grid.player_mask()[4 * 8 + 4]).is_equal(0)
	assert_bool(grid.vent_near(Vector2i(5, 5))).is_false()
	assert_bool(grid.has_vents()).is_false()


func test_vent_taken_away_leaves_its_neighbour_near_the_other() -> void:
	var grid: RoomGrid = _open(8, 8)
	grid.set_vent(Vector2i(3, 4))
	grid.set_vent(Vector2i(5, 4))
	grid.set_vent(Vector2i(3, 4), false)
	assert_bool(grid.vent_near(Vector2i(4, 4))).is_true()
	assert_bool(grid.vent_near(Vector2i(2, 4))).is_false()
