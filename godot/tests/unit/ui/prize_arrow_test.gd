extends GdUnitTestSuite
## The three small arrows beside the status plate (Drafts 68, 102 and 105).


func _way(ahead: Vector2, walk: float = 1600.0) -> RouteGuide.Way:
	var way := RouteGuide.Way.new()
	way.ahead = ahead
	way.walk = walk
	way.is_plain = false
	return way


func _arrow() -> PodArrow:
	return auto_free(PodArrow.new())


func test_arrow_stays_in_its_place_whichever_way_it_points() -> void:
	var arrow: PodArrow = _arrow()
	arrow.line = 1
	var place: Vector2 = arrow.spot()
	for turn: int in 16:
		arrow.point(Vector2.from_angle(TAU * turn / 16.0) * 5000.0, false)
		assert_vector(arrow.spot()).is_equal(place)


func test_arrow_lines_do_not_touch() -> void:
	var above: PodArrow = _arrow()
	var below: PodArrow = _arrow()
	below.line = 1
	assert_float(below.spot().y - above.spot().y).is_greater_equal(PodArrow.ARROW.x + 4.0)


func test_arrow_small_change_of_way_does_not_turn_it() -> void:
	var arrow: PodArrow = _arrow()
	arrow.point(Vector2(2000, 0), false, _way(Vector2.RIGHT))
	arrow.point(Vector2(2000, 0), false, _way(Vector2.from_angle(PodArrow.TURN * 0.55)))
	assert_vector(arrow.ahead()).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.001)
	arrow.point(Vector2(2000, 0), false, _way(Vector2.from_angle(PodArrow.TURN * 0.9)))
	var turned := Vector2.from_angle(PodArrow.TURN)
	assert_vector(arrow.ahead()).is_equal_approx(turned, Vector2.ONE * 0.001)


func test_arrow_far_distance_goes_in_steps() -> void:
	var arrow: PodArrow = _arrow()
	arrow.point(Vector2(2000, 0), false, _way(Vector2.RIGHT, 47.0 * RoomGrid.TILE))
	assert_str(arrow.words()).is_equal("POD 45 m")
	arrow.point(Vector2(2000, 0), false, _way(Vector2.RIGHT, 13.0 * RoomGrid.TILE))
	assert_str(arrow.words()).is_equal("POD 13 m")


## Draft 102: it points the way to walk, and counts the walk.
func test_arrow_points_the_way_to_walk() -> void:
	var way := RouteGuide.Way.new()
	way.ahead = Vector2.DOWN
	way.walk = 3200.0
	way.is_plain = false
	var arrow: PodArrow = auto_free(PodArrow.new())
	arrow.point(Vector2(2000, 0), false, way)
	assert_vector(arrow.ahead()).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)
	assert_int(arrow.metres()).is_equal(100)


## On screen but the far side of a wall: it still leads.
func test_arrow_stays_for_a_thing_behind_a_wall() -> void:
	var way := RouteGuide.Way.new()
	way.ahead = Vector2.LEFT
	way.walk = 1500.0
	way.is_plain = false
	var arrow: PodArrow = auto_free(PodArrow.new())
	arrow.point(Vector2(100, 0), false, way)
	assert_bool(arrow.visible).is_true()
	way.is_plain = true
	arrow.point(Vector2(100, 0), false, way)
	assert_bool(arrow.visible).is_false()
