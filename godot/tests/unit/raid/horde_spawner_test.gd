extends GdUnitTestSuite


func _def() -> RaidDef:
	var def := RaidDef.new()
	def.horde_spawn_rate = 2.0
	def.horde_ramp_seconds = 15.0
	def.horde_max_rate = 10.0
	return def


func test_rate_starts_at_base() -> void:
	assert_float(HordeSpawner.new(_def(), 1).rate_at(0.0)).is_equal(2.0)


func test_rate_doubles_every_ramp_period() -> void:
	assert_float(HordeSpawner.new(_def(), 1).rate_at(15.0)).is_equal_approx(4.0, 0.0001)


func test_rate_is_capped() -> void:
	assert_float(HordeSpawner.new(_def(), 1).rate_at(600.0)).is_equal(10.0)


func test_horde_spawns_about_rate_per_second() -> void:
	var horde := HordeSpawner.new(_def(), 1)
	var total: int = 0
	for i: int in 60:
		total += horde.horde(1.0 / 60.0, 1.0)
	assert_int(total).is_between(2, 3)


func test_pick_cell_is_off_screen_in_box_and_reachable() -> void:
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	var field := FlowField.new(grid, false, Vector2i(40, 30))
	field.build(Vector2i(30, 20))
	var screen := Rect2i(20, 15, 20, 10)
	var horde := HordeSpawner.new(_def(), 3)
	for k: int in 30:
		var at: Vector2 = horde.pick_cell(grid, field, screen)
		assert_bool(at == Vector2.INF).is_false()
		var cell: Vector2i = RoomGrid.world_to_cell(at)
		assert_bool(screen.grow(HordeSpawner.SCREEN_MARGIN).has_point(cell)).is_false()
		assert_bool(field.box.has_point(cell)).is_true()
		assert_int(field.distance(cell)).is_not_equal(FlowField.UNREACHABLE)


func test_pick_cell_with_no_room_off_screen_returns_inf() -> void:
	var grid: RoomGrid = TestDefs.open_grid(10, 10)
	var field := FlowField.new(grid)
	field.build(Vector2i(5, 5))
	var at: Vector2 = HordeSpawner.new(_def(), 1).pick_cell(grid, field, Rect2i(0, 0, 10, 10))
	assert_bool(at == Vector2.INF).is_true()


func test_horde_rate_scale_multiplies_the_spawns() -> void:
	var horde := HordeSpawner.new(_def(), 1)
	assert_int(horde.horde(15.0, 2.0)).is_equal(120)


func test_stream_rate_and_cap_follow_threat() -> void:
	var stream := HordeSpawner.new(RaidDef.new(), 1)
	assert_float(stream.stream_rate(0.0)).is_equal_approx(0.6, 0.001)
	assert_float(stream.stream_rate(50.0)).is_equal_approx(2.8, 0.001)
	assert_float(stream.stream_rate(100.0)).is_equal_approx(5.0, 0.001)
	assert_array([stream.stream_cap(0.0), stream.stream_cap(100.0)]).is_equal([40, 180])


func test_stream_does_not_advance_the_horde_ramp() -> void:
	var spawner := HordeSpawner.new(_def(), 1)
	spawner.stream(30.0, 50.0, 1.0)
	assert_float(spawner.elapsed).is_equal(0.0)


func test_pick_cell_near_a_pod_is_never_chosen() -> void:
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	var field := FlowField.new(grid, false, Vector2i(40, 30))
	field.build(Vector2i(30, 20))
	var pod := Vector2(5 * 32.0, 5 * 32.0)
	var def: RaidDef = _def()
	def.pod_no_spawn_radius = 320.0
	var horde := HordeSpawner.new(def, 3)
	var pods: Array[Vector2] = [pod]
	for k: int in 60:
		var at: Vector2 = horde.pick_cell(grid, field, Rect2i(20, 15, 20, 10), pods)
		if at != Vector2.INF:
			assert_float(at.distance_to(pod)).is_greater_equal(320.0)


func test_pick_cell_with_zero_pod_radius_ignores_pods() -> void:
	var grid: RoomGrid = TestDefs.open_grid(10, 10)
	var field := FlowField.new(grid)
	field.build(Vector2i(5, 5))
	var def: RaidDef = _def()
	def.pod_no_spawn_radius = 0.0
	var pods: Array[Vector2] = [Vector2(48, 48)]
	var at: Vector2 = HordeSpawner.new(def, 1).pick_cell(grid, field, Rect2i(5, 5, 1, 1), pods)
	assert_bool(at == Vector2.INF).is_false()


func test_pick_cell_with_every_cell_near_a_pod_returns_inf() -> void:
	var grid: RoomGrid = TestDefs.open_grid(10, 10)
	var field := FlowField.new(grid)
	field.build(Vector2i(5, 5))
	var def: RaidDef = _def()
	def.pod_no_spawn_radius = 2048.0
	var pods: Array[Vector2] = [Vector2(160, 160)]
	var at: Vector2 = HordeSpawner.new(def, 1).pick_cell(grid, field, Rect2i(5, 5, 1, 1), pods)
	assert_bool(at == Vector2.INF).is_true()
