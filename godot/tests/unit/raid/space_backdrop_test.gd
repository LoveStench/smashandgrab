extends GdUnitTestSuite
## Draft 55: past the edge of the map the raid shows open space.

const HULL := Rect2(0, 0, 1000, 800)


func _area(parts: Array[Rect2]) -> float:
	var total: float = 0.0
	for part: Rect2 in parts:
		total += part.get_area()
	return total


func test_outside_view_inside_the_hull_is_empty() -> void:
	assert_array(SpaceBackdrop.outside(Rect2(100, 100, 200, 100), HULL)).is_empty()


func test_outside_view_past_a_corner_covers_only_the_outside() -> void:
	var parts: Array[Rect2] = SpaceBackdrop.outside(Rect2(-100, -50, 200, 100), HULL)
	assert_float(_area(parts)).is_equal(200.0 * 100.0 - 100.0 * 50.0)
	for part: Rect2 in parts:
		assert_bool(part.intersects(HULL)).is_false()


func test_outside_view_larger_than_the_hull_has_four_sides() -> void:
	assert_int(SpaceBackdrop.outside(HULL.grow(10), HULL).size()).is_equal(4)


func test_outside_view_clear_of_the_hull_is_the_whole_view() -> void:
	var view := Rect2(2000, 0, 100, 100)
	assert_array(SpaceBackdrop.outside(view, HULL)).is_equal([view])
