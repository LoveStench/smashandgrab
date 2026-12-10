extends GdUnitTestSuite
## Vents (open to the swarm, blocking the player) and bit doors (shut until
## paid for) in the grid, the mover, the layout and the BitDoors rules
## (Stage 4 plan D7, D8).

const ROOM: Array[String] = ["#########", "#...v...#", "#...B...#", "#########"]


func _grid() -> RoomGrid:
	return RoomGrid.from_rows(PackedStringArray(ROOM))


func test_grid_vent_is_a_vent_and_not_solid() -> void:
	var grid: RoomGrid = _grid()
	assert_bool(grid.is_vent(Vector2i(4, 1))).is_true()
	assert_bool(grid.is_solid(Vector2i(4, 1))).is_false()


func test_grid_vent_open_to_walkers_and_flyers() -> void:
	var grid: RoomGrid = _grid()
	assert_bool(grid.blocks(Vector2i(4, 1), true)).is_false()
	assert_bool(grid.blocks(Vector2i(4, 1), false)).is_false()
	assert_int(grid.field_costs(true)[1 * grid.width + 4]).is_equal(1)


func test_grid_vent_blocks_the_player_mask() -> void:
	var grid: RoomGrid = _grid()
	assert_int(grid.player_mask()[1 * grid.width + 4]).is_equal(1)
	assert_int(grid.player_mask()[1 * grid.width + 2]).is_equal(0)


func test_grid_vent_near_marks_its_neighbourhood() -> void:
	var grid: RoomGrid = _grid()
	assert_bool(grid.vent_near(Vector2i(3, 2))).is_true()
	assert_bool(grid.vent_near(Vector2i(1, 1))).is_false()


func test_grid_without_vents_reports_none() -> void:
	assert_bool(RoomGrid.from_rows(PackedStringArray(["...", "..."])).has_vents()).is_false()
	assert_bool(_grid().has_vents()).is_true()


func test_grid_bit_door_cell_is_solid() -> void:
	assert_bool(_grid().is_solid(Vector2i(4, 2))).is_true()


func test_mover_player_stops_at_a_vent() -> void:
	var grid: RoomGrid = _grid()
	var to: Vector2 = GridMover.move_player(grid, Vector2(100, 48), Vector2(20, 0), 8.0)
	assert_float(to.x).is_less(4 * 32 - 8.0)


func test_mover_walker_passes_a_vent() -> void:
	var grid: RoomGrid = _grid()
	var to: Vector2 = GridMover.move(grid, Vector2(120, 48), Vector2(20, 0), 8.0)
	assert_float(to.x).is_equal(140.0)


func test_mover_player_away_from_vents_moves_freely() -> void:
	var rows := PackedStringArray(
		["###########", "#.........#", "#.........#", "#.........#", "#........v#", "###########"]
	)
	var grid := RoomGrid.from_rows(rows)
	var to: Vector2 = GridMover.move_player(grid, Vector2(80, 80), Vector2(5, 3), 8.0)
	assert_vector(to).is_equal(Vector2(85, 83))


func test_layout_reads_vents_and_groups_bit_doors() -> void:
	var rows := PackedStringArray(["#######", "#P.v..#", "#.BB..#", "#######"])
	var layout: LevelLayout = LevelLayout.parse(rows)
	assert_array(layout.vent_cells).contains_exactly([Vector2i(3, 1)])
	assert_int(layout.bit_doors.size()).is_equal(1)
	assert_int(layout.bit_doors[0].size()).is_equal(2)


func test_bit_doors_start_shut() -> void:
	var grid: RoomGrid = _grid()
	var doors := BitDoors.new(grid, [[Vector2i(4, 2)]], 60)
	assert_bool(doors.is_open(0)).is_false()
	assert_bool(grid.is_solid(Vector2i(4, 2))).is_true()


func test_bit_doors_short_of_bits_stays_shut_and_denies() -> void:
	var doors := BitDoors.new(_grid(), [[Vector2i(4, 2)]], 60)
	var haul := RaidHaul.new()
	haul.add_bits(59)
	assert_bool(doors.try_open(0, haul)).is_false()
	assert_bool(doors.is_open(0)).is_false()
	assert_int(haul.bits).is_equal(59)
	assert_array(doors.event_ids).contains_exactly([BitDoors.DENY_CUE])


func test_bit_doors_paid_opens_and_clears_the_cells() -> void:
	var grid: RoomGrid = _grid()
	var doors := BitDoors.new(grid, [[Vector2i(4, 2)]], 60)
	var haul := RaidHaul.new()
	haul.add_bits(75)
	assert_bool(doors.try_open(0, haul)).is_true()
	assert_bool(grid.is_solid(Vector2i(4, 2))).is_false()
	assert_int(haul.bits).is_equal(15)
	assert_bool(doors.changed).is_true()
	assert_array(doors.event_ids).contains_exactly([BitDoors.OPEN_CUE])


func test_bit_doors_open_door_cannot_be_paid_again() -> void:
	var doors := BitDoors.new(_grid(), [[Vector2i(4, 2)]], 0)
	var haul := RaidHaul.new()
	doors.try_open(0, haul)
	assert_bool(doors.try_open(0, haul)).is_false()


func test_bit_doors_free_door_opens_with_no_bits() -> void:
	var doors := BitDoors.new(_grid(), [[Vector2i(4, 2)]], 0)
	assert_bool(doors.try_open(0, RaidHaul.new())).is_true()


func test_bit_doors_bad_index_does_nothing() -> void:
	var doors := BitDoors.new(_grid(), [[Vector2i(4, 2)]], 60)
	assert_bool(doors.try_open(5, RaidHaul.new())).is_false()
	assert_bool(doors.try_open(-1, RaidHaul.new())).is_false()


func test_bit_doors_nearest_shut_within_reach() -> void:
	var doors := BitDoors.new(_grid(), [[Vector2i(4, 2)]], 60)
	assert_int(doors.nearest_shut(Vector2(144, 112), 40.0)).is_equal(0)
	assert_int(doors.nearest_shut(Vector2(16, 16), 40.0)).is_equal(-1)


func test_bit_doors_nearest_shut_ignores_open_doors() -> void:
	var doors := BitDoors.new(_grid(), [[Vector2i(4, 2)]], 0)
	doors.try_open(0, RaidHaul.new())
	assert_int(doors.nearest_shut(Vector2(144, 112), 40.0)).is_equal(-1)
