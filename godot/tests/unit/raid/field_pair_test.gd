extends GdUnitTestSuite

var _pair: FieldPair


func before_test() -> void:
	_pair = FieldPair.new(TestDefs.open_grid(30, 20), Vector2i(20, 20))
	_pair.build_now(Vector2i(5, 5))


func test_update_same_cell_rebuilds_nothing() -> void:
	_pair.update(Vector2i(5, 5))
	assert_bool(_pair.rebuilt_ground or _pair.rebuilt_air).is_false()


func test_update_new_cell_rebuilds_ground_then_air_next_tick() -> void:
	_pair.update(Vector2i(6, 5))
	assert_bool(_pair.rebuilt_ground).is_true()
	assert_bool(_pair.rebuilt_air).is_false()
	_pair.update(Vector2i(6, 5))
	assert_bool(_pair.rebuilt_ground).is_false()
	assert_bool(_pair.rebuilt_air).is_true()
	assert_object(_pair.air.target_cell).is_equal(Vector2i(6, 5))


func test_update_never_rebuilds_both_in_one_tick() -> void:
	for x: int in range(2, 20):
		_pair.update(Vector2i(x, 5))
		assert_bool(_pair.rebuilt_ground and _pair.rebuilt_air).is_false()


func test_invalidate_rebuilds_ground_on_next_update() -> void:
	_pair.invalidate()
	_pair.update(Vector2i(5, 5))
	assert_bool(_pair.rebuilt_ground).is_true()
