extends GdUnitTestSuite
## BitGrainView: one quad per bit pixel, 2x2 nuggets for folded pixels,
## pixel-snapped, and resting pixels are not rewritten.

const SPOT := Vector2(320.6, 192.3)

var _rules: LootRulesDef
var _grains: BitGrains
var _view: BitGrainView


func before_test() -> void:
	_rules = LootRulesDef.new()
	_rules.grain_cap = 16
	_grains = BitGrains.new(_rules, 1)
	_view = auto_free(BitGrainView.new())
	_view.setup(_grains.capacity, _rules)


## Where pixel i is drawn (the headless renderer keeps no instance data to
## read back, so this asks the view's own placement rule).
func _transform(i: int) -> Transform2D:
	return BitGrainView.pixel_transform(_grains.positions[i], _grains.values[i])


func test_bit_grain_view_draws_one_quad_per_pixel() -> void:
	_grains.add(SPOT, 5)
	_view.sync(_grains)
	assert_int(_view.pixels_drawn()).is_equal(5)
	assert_int(BitGrainView.nuggets_drawn(_grains)).is_equal(0)


func test_bit_grain_view_empty_draws_nothing() -> void:
	_view.sync(_grains)
	assert_int(_view.pixels_drawn()).is_equal(0)


func test_bit_grain_view_snaps_pixels_to_whole_game_pixels() -> void:
	_grains.add(SPOT, 1)
	_view.sync(_grains)
	assert_vector(_transform(0).origin).is_equal(Vector2(320.5, 192.5))
	assert_float(_transform(0).x.x).is_equal(1.0)


func test_bit_grain_view_folded_pixel_is_a_nugget() -> void:
	_rules.grain_cap = 1
	_grains = BitGrains.new(_rules, 1)
	_grains.add(SPOT, 3)
	_view.sync(_grains)
	assert_int(BitGrainView.nuggets_drawn(_grains)).is_equal(1)
	assert_vector(_transform(0).origin).is_equal(Vector2(320, 192))
	assert_float(_transform(0).x.x).is_equal(2.0)


func test_bit_grain_view_clears_dirty_after_drawing() -> void:
	_grains.add(SPOT, 4)
	_view.sync(_grains)
	for i: int in _grains.count:
		assert_int(_grains.dirty[i]).is_equal(0)
