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
