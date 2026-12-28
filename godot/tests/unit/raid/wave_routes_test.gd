extends GdUnitTestSuite


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _find(grid: RoomGrid, at: Vector2i, pods: Array[Vector2] = []) -> Array[WaveWay]:
	var field := FlowField.new(grid, false, Vector2i(60, 40))
	field.build(at)
	var view := Rect2i(at - Vector2i(8, 5), Vector2i(17, 11))
	return WaveRoutes.find(grid, field, view, pods, 300.0, 4, 3000.0)


## A three-wide corridor from x = 0 to the grid's right edge, shut on the left.
func _dead_end() -> RoomGrid:
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	for y: int in 40:
		for x: int in 60:
			if absi(y - 20) > 1 or x < 20:
				grid.set_solid(Vector2i(x, y), true)
	return grid


func _shape(uses: String, needs: int) -> WaveShape:
	return WaveShape.from_dict("test", { "uses": uses, "needs_ways": needs })


func test_wave_routes_open_hall_has_many_ways() -> void:
	assert_int(_find(TestDefs.open_grid(60, 40), Vector2i(30, 20)).size()).is_greater_equal(4)


func test_wave_routes_dead_end_has_one_way() -> void:
	assert_int(_find(_dead_end(), Vector2i(23, 20)).size()).is_equal(1)


func test_wave_routes_spots_are_off_screen_and_reachable() -> void:
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	for way: WaveWay in _find(grid, Vector2i(30, 20)):
		for at: Vector2 in way.spots:
			var cell: Vector2i = RoomGrid.world_to_cell(at)
			assert_bool(Rect2i(22, 15, 17, 11).has_point(cell)).is_false()
			assert_bool(grid.blocks(cell, true)).is_false()


func test_wave_routes_keep_clear_of_pods() -> void:
	var pod := Vector2(1500, 656)
	for way: WaveWay in _find(TestDefs.open_grid(60, 40), Vector2i(30, 20), [pod]):
		for at: Vector2 in way.spots:
			assert_float(at.distance_to(pod)).is_greater_equal(300.0)


func test_wave_routes_pick_always_leaves_a_way_open() -> void:
	var ways: Array[WaveWay] = _find(TestDefs.open_grid(60, 40), Vector2i(30, 20))
	var rng: RandomNumberGenerator = _rng()
	for k: int in 20:
		for shape: WaveShape in [_shape("opposite", 3), _shape("all_but_one", 3)]:
			var used: Array[WaveWay] = WaveRoutes.pick(shape, ways, rng)
			assert_int(used.size()).is_between(2, ways.size() - 1)


func test_wave_routes_pick_opposite_is_two_different_sides() -> void:
	var ways: Array[WaveWay] = _find(TestDefs.open_grid(60, 40), Vector2i(30, 20))
	var used: Array[WaveWay] = WaveRoutes.pick(_shape("opposite", 3), ways, _rng())
	assert_float(absf(angle_difference(used[0].angle, used[1].angle))).is_greater(PI * 0.5)


func test_wave_routes_pick_too_few_ways_is_empty() -> void:
	var ways: Array[WaveWay] = _find(_dead_end(), Vector2i(23, 20))
	assert_array(WaveRoutes.pick(_shape("opposite", 3), ways, _rng())).is_empty()
	assert_array(WaveRoutes.pick(_shape("one", 1), [], _rng())).is_empty()
