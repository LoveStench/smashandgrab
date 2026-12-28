extends GdUnitTestSuite

const VIEW := Rect2i(20, 10, 20, 20)

var _grid: RoomGrid


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)


func _pour() -> WavePour:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	return WavePour.new(rng, 2.5)


func _way(cell: Vector2i, walk: float) -> WaveWay:
	var way := WaveWay.new()
	way.add(RoomGrid.cell_center(cell), walk)
	return way


func _shape() -> WaveShape:
	return WaveShape.from_dict("test", { "spread": 40.0, "trail_seconds": 1.0 })


func test_wave_pour_every_body_comes_once() -> void:
	var pour: WavePour = _pour()
	pour.lay(
		_shape(),
		23,
		[_way(Vector2i(10, 20), 700.0), _way(Vector2i(50, 20), 700.0)],
		125.0,
		0.0,
	)
	var came: int = 0
	for k: int in 60:
		came += pour.tick(0.1, _grid, VIEW).size()
	assert_int(came).is_equal(23)
	assert_int(pour.size()).is_equal(0)


func test_wave_pour_split_adds_up() -> void:
	var total: int = 0
	for share: int in _pour().split(37, 5):
		assert_int(share).is_greater_equal(0)
		total += share
	assert_int(total).is_equal(37)


func test_wave_pour_nearer_side_waits_for_the_other() -> void:
	var pour: WavePour = _pour()
	pour.lay(
		_shape(),
		20,
		[_way(Vector2i(10, 20), 900.0), _way(Vector2i(50, 20), 700.0)],
		200.0,
		0.0,
	)
	for at: Vector2 in pour.tick(0.5, _grid, VIEW):
		assert_float(at.x).is_less(960.0)


func test_wave_pour_never_places_a_body_on_screen() -> void:
	var pour: WavePour = _pour()
	var way: WaveWay = _way(Vector2i(25, 20), 300.0)
	way.add(RoomGrid.cell_center(Vector2i(10, 20)), 700.0)
	pour.lay(_shape(), 10, [way], 125.0, 0.0)
	for at: Vector2 in pour.tick(20.0, _grid, VIEW):
		assert_bool(VIEW.has_point(RoomGrid.world_to_cell(at))).is_false()


func test_wave_pour_way_all_in_sight_asks_for_another_place() -> void:
	var pour: WavePour = _pour()
	pour.lay(_shape(), 1, [_way(Vector2i(25, 20), 300.0)], 125.0, 0.0)
	assert_bool(pour.tick(20.0, _grid, VIEW)[0] == Vector2.INF).is_true()


func test_wave_pour_nothing_to_lay_is_harmless() -> void:
	var pour: WavePour = _pour()
	pour.lay(_shape(), 0, [_way(Vector2i(10, 20), 700.0)], 125.0, 0.0)
	pour.lay(_shape(), 5, [], 125.0, 0.0)
	assert_int(pour.size()).is_equal(0)
