extends GdUnitTestSuite
## The arrows at the screen's edge (Drafts 68, 102, 105 and 106).


func _way(ahead: Vector2, walk: float = 1600.0) -> RouteGuide.Way:
	var way := RouteGuide.Way.new()
	way.ahead = ahead
	way.walk = walk
	way.is_plain = false
	return way


func _arrow() -> PodArrow:
	return auto_free(PodArrow.new())


func _exit_way(side: Vector2i, along: float = 0.0) -> RouteGuide.Way:
	var way: RouteGuide.Way = _way(Vector2(side).rotated(0.6))
	way.exit = RouteGuide.Exit.new()
	way.exit.side = side
	way.exit.along = along
	return way


## Draft 106: the same exit is the same place, wherever in the room you stand.
func test_arrow_same_exit_stays_in_its_place() -> void:
	var arrow: PodArrow = _arrow()
	arrow.point(Vector2(2000, 0), false, _exit_way(Vector2i.UP))
	var place: Vector2 = arrow.spot()
	var way: RouteGuide.Way = _exit_way(Vector2i.UP)
	way.ahead = Vector2.LEFT
	arrow.point(Vector2(-900, 1400), false, way)
	assert_vector(arrow.spot()).is_equal(place)
	assert_vector(arrow.ahead()).is_equal(Vector2.UP)


func test_arrow_stands_on_the_side_of_the_exit() -> void:
	var arrow: PodArrow = _arrow()
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		arrow.point(Vector2(2000, 0), false, _exit_way(side))
		var out: Vector2 = arrow.spot() - PodArrow.CENTRE
		assert_float(out.normalized().dot(Vector2(side))).is_greater(0.95)


func test_arrow_two_exits_on_one_side_have_two_places() -> void:
	var arrow: PodArrow = _arrow()
	arrow.point(Vector2(2000, 0), false, _exit_way(Vector2i.UP, -0.5))
	var first: Vector2 = arrow.spot()
	arrow.point(Vector2(2000, 0), false, _exit_way(Vector2i.UP, 0.5))
	assert_float(arrow.spot().x).is_greater(first.x + 100.0)
	assert_float(arrow.spot().y).is_equal(first.y)


func test_arrows_by_one_exit_do_not_touch() -> void:
	var arrows: Array[PodArrow] = [_arrow(), _arrow(), _arrow()]
	arrows[0].point(Vector2(2000, 0), false, _exit_way(Vector2i.DOWN))
	arrows[1].point(Vector2(2000, 0), false, _exit_way(Vector2i.LEFT))
	arrows[2].point(Vector2(2000, 0), false, _exit_way(Vector2i.DOWN))
	PodArrow.stack(arrows)
	assert_array([arrows[0].line, arrows[1].line, arrows[2].line]).is_equal([0, 0, 1])
	var apart: float = absf(arrows[0].spot().y - arrows[2].spot().y)
	assert_float(apart).is_greater_equal(PodArrow.ARROW.y + 2.0)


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
