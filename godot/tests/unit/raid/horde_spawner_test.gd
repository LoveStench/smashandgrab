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


func test_tick_spawns_about_rate_per_second() -> void:
	var horde := HordeSpawner.new(_def(), 1)
	var total: int = 0
	for i: int in 60:
		total += horde.tick(1.0 / 60.0)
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


func test_reset_restarts_the_ramp() -> void:
	var horde := HordeSpawner.new(_def(), 1)
	for i: int in 120:
		horde.tick(0.25)
	horde.reset()
	assert_float(horde.elapsed).is_equal(0.0)
	var total: int = 0
	for i: int in 60:
		total += horde.tick(1.0 / 60.0)
	assert_int(total).is_between(2, 3)
