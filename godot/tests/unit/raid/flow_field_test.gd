extends GdUnitTestSuite

const WALLED := ["#########", "#...#...#", "#...#...#", "#...#...#", "#.......#", "#########"]


func _field(rows: Array, target: Vector2i) -> FlowField:
	var field := FlowField.new(RoomGrid.from_rows(PackedStringArray(rows)))
	field.build(target)
	return field


func test_build_target_cell_has_zero_distance_and_no_direction() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	assert_int(field.distance(Vector2i(1, 1))).is_equal(0)
	assert_vector(field.direction_at(RoomGrid.cell_center(Vector2i(1, 1)))).is_equal(Vector2.ZERO)


func test_build_open_space_points_towards_target() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	var dir: Vector2 = field.direction_at(RoomGrid.cell_center(Vector2i(3, 1)))
	assert_vector(dir).is_equal_approx(Vector2.LEFT, Vector2(0.001, 0.001))


func test_build_routes_around_wall_not_into_it() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	var dir: Vector2 = field.direction_at(RoomGrid.cell_center(Vector2i(5, 1)))
	assert_float(dir.y).is_greater(0.5)
	assert_int(field.distance(Vector2i(5, 1))).is_equal(10)


func test_build_never_cuts_a_wall_corner() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	# From (5,3) the diagonal to (4,4) is shorter but clips the wall at (4,3).
	var dir: Vector2 = field.direction_at(RoomGrid.cell_center(Vector2i(5, 3)))
	assert_vector(dir).is_equal_approx(Vector2.DOWN, Vector2(0.001, 0.001))


func test_build_unreachable_cell_has_no_direction() -> void:
	var field: FlowField = _field(["#####", "#.#.#", "#####"], Vector2i(1, 1))
	assert_int(field.distance(Vector2i(3, 1))).is_equal(FlowField.UNREACHABLE)
	assert_vector(field.direction_at(RoomGrid.cell_center(Vector2i(3, 1)))).is_equal(Vector2.ZERO)


func test_build_solid_target_is_ignored() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	field.build(Vector2i(4, 1))
	assert_vector(field.target_cell).is_equal(Vector2i(1, 1))


func test_direction_at_outside_grid_is_zero() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	assert_vector(field.direction_at(Vector2(-50, -50))).is_equal(Vector2.ZERO)


func test_build_rebuild_moves_target() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	field.build(Vector2i(7, 1))
	assert_int(field.distance(Vector2i(7, 1))).is_equal(0)
	# 3 down, 6 left under the wall, 3 up.
	assert_int(field.distance(Vector2i(1, 1))).is_equal(12)


func test_direction_at_off_centre_steers_into_line_with_next_cell() -> void:
	# Just above the gap row, a left step must also pull down, or the body
	# catches on the wall corner above the gap.
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	var dir: Vector2 = field.direction_at(RoomGrid.cell_center(Vector2i(5, 4)) + Vector2(0, -12))
	assert_float(dir.x).is_less(0.0)
	assert_float(dir.y).is_greater(0.0)


func test_heading_near_target_chases_point_directly() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	var from: Vector2 = RoomGrid.cell_center(Vector2i(2, 1))
	var chase: Vector2 = RoomGrid.cell_center(Vector2i(1, 1)) + Vector2(0, 10)
	assert_vector(field.heading(from, chase, 1)).is_equal_approx(
		from.direction_to(chase),
		Vector2(0.001, 0.001),
	)


func test_heading_far_from_target_follows_field() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	var from: Vector2 = RoomGrid.cell_center(Vector2i(5, 1))
	assert_vector(field.heading(from, Vector2(48, 48), 1)).is_equal(field.direction_at(from))


func test_heading_outside_grid_is_zero() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	assert_vector(field.heading(Vector2(-99, -99), Vector2(48, 48), 1)).is_equal(Vector2.ZERO)


const GAP_ROOM := ["#######", "#.....#", "#.~~~.#", "#.~~~.#", "#.....#", "#######"]


func test_ground_field_routes_round_a_gap() -> void:
	var field: FlowField = _field(GAP_ROOM, Vector2i(3, 4))
	assert_int(field.distance(Vector2i(3, 1))).is_equal(7)


func test_air_field_crosses_a_gap() -> void:
	var field := FlowField.new(RoomGrid.from_rows(PackedStringArray(GAP_ROOM)), true)
	field.build(Vector2i(3, 4))
	assert_int(field.distance(Vector2i(3, 1))).is_equal(3)


func test_closed_bulkhead_costs_its_price_in_the_field() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["#####", "#...#", "#####"]))
	grid.set_door(Vector2i(2, 1), true, 10)
	var field := FlowField.new(grid)
	field.build(Vector2i(1, 1))
	assert_int(field.distance(Vector2i(2, 1))).is_equal(10)
	assert_int(field.distance(Vector2i(3, 1))).is_equal(11)


func test_field_prefers_open_detour_over_costly_bulkhead() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["#######", "#.....#", "#.###.#", "#.....#", "#######"])
	)
	grid.set_door(Vector2i(3, 3), true, 50)
	var field := FlowField.new(grid)
	field.build(Vector2i(1, 3))
	assert_int(field.distance(Vector2i(5, 3))).is_equal(8)


func test_bounded_field_leaves_cells_outside_box_unreachable() -> void:
	var grid: RoomGrid = TestDefs.open_grid(40, 10)
	var field := FlowField.new(grid, false, Vector2i(10, 10))
	field.build(Vector2i(5, 5))
	assert_int(field.distance(Vector2i(8, 5))).is_equal(3)
	assert_int(field.distance(Vector2i(30, 5))).is_equal(FlowField.UNREACHABLE)


func test_bounded_field_matches_full_field_inside_box() -> void:
	var rows := PackedStringArray()
	for y: int in 20:
		rows.append("#" + ("..#." if y % 4 == 1 else "....").repeat(9) + "#")
	var grid := RoomGrid.from_rows(rows)
	var full := FlowField.new(grid)
	var bounded := FlowField.new(grid, false, Vector2i(30, 20))
	full.build(Vector2i(18, 10))
	bounded.build(Vector2i(18, 10))
	for y: int in range(4, 16):
		for x: int in range(10, 26):
			var d: int = full.distance(Vector2i(x, y))
			if d <= 4:
				assert_int(bounded.distance(Vector2i(x, y))).is_equal(d)


func test_heading_outside_box_falls_back_to_straight_at_target() -> void:
	var grid: RoomGrid = TestDefs.open_grid(40, 10)
	var field := FlowField.new(grid, false, Vector2i(10, 10))
	field.build(Vector2i(5, 5))
	var from: Vector2 = RoomGrid.cell_center(Vector2i(30, 5))
	var target: Vector2 = RoomGrid.cell_center(Vector2i(5, 5))
	assert_vector(field.heading(from, target, 1)).is_equal_approx(
		from.direction_to(target),
		Vector2(0.001, 0.001),
	)


func test_field_box_is_clamped_inside_grid_near_edge() -> void:
	var field := FlowField.new(TestDefs.open_grid(40, 30), false, Vector2i(10, 10))
	field.build(Vector2i(1, 1))
	assert_bool(field.box == Rect2i(0, 0, 10, 10)).is_true()


## Stage 4 playtest bug: walled-off enemies pushed straight at the player
## and stuck on the wall. Inside the box with no route they now wait.
func test_heading_walled_off_inside_box_waits() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["##########", "#...#....#", "#...#....#", "##########"])
	)
	var field := FlowField.new(grid)
	field.build(Vector2i(1, 1))
	var from: Vector2 = RoomGrid.cell_center(Vector2i(7, 1))
	assert_vector(field.heading(from, RoomGrid.cell_center(Vector2i(1, 1)), 1)).is_equal(
		Vector2.ZERO
	)


func test_heading_outside_box_still_closes_in() -> void:
	var grid: RoomGrid = TestDefs.open_grid(40, 6)
	var field := FlowField.new(grid, false, Vector2i(10, 6))
	field.build(Vector2i(2, 2))
	var from: Vector2 = RoomGrid.cell_center(Vector2i(35, 2))
	var heading: Vector2 = field.heading(from, RoomGrid.cell_center(Vector2i(2, 2)), 1)
	assert_float(heading.x).is_less(-0.9)


func test_path_pixels_is_walking_distance() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["#######", "#.....#", "#.###.#", "#.....#", "#######"])
	)
	var field := FlowField.new(grid)
	field.build(Vector2i(1, 1))
	assert_float(field.path_pixels(RoomGrid.cell_center(Vector2i(1, 3)))).is_equal(
		2.0 * RoomGrid.TILE
	)
	assert_float(field.path_pixels(RoomGrid.cell_center(Vector2i(5, 3)))).is_equal(
		6.0 * RoomGrid.TILE
	)


func test_path_pixels_walled_off_is_inf() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(["##########", "#...#....#", "#...#....#", "##########"])
	)
	var field := FlowField.new(grid)
	field.build(Vector2i(1, 1))
	assert_float(field.path_pixels(RoomGrid.cell_center(Vector2i(7, 1)))).is_equal(INF)


func test_heading_far_from_target_matches_direction_at_in_every_cell() -> void:
	var field: FlowField = _field(WALLED, Vector2i(1, 1))
	var chase := Vector2(48, 48)
	for y: int in WALLED.size():
		for x: int in WALLED[0].length():
			var cell := Vector2i(x, y)
			if field.distance(cell) == FlowField.UNREACHABLE or field.distance(cell) <= 1:
				continue
			var at: Vector2 = RoomGrid.cell_center(cell) + Vector2(5, -3)
			assert_vector(field.heading(at, chase, 1)).is_equal(field.direction_at(at))
