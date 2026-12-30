extends GdUnitTestSuite
## The prize's arrow gives way to the life pod's (Draft 68).


func _arrow(offset: Vector2) -> PodArrow:
	var arrow: PodArrow = auto_free(PodArrow.new())
	arrow.point(offset, false)
	return arrow


func test_prize_arrow_moves_aside_when_both_point_the_same_way() -> void:
	var pod: PodArrow = _arrow(Vector2(2000, 100))
	var prize: PodArrow = _arrow(Vector2(1800, 90))
	prize.step_aside_for(pod)
	assert_float(prize.spot().distance_to(pod.spot())).is_greater_equal(PodArrow.APART - 0.5)


func test_prize_arrow_stays_put_when_they_point_apart() -> void:
	var pod: PodArrow = _arrow(Vector2(2000, 0))
	var prize: PodArrow = _arrow(Vector2(-2000, 0))
	var before: Vector2 = prize.spot()
	prize.step_aside_for(pod)
	assert_vector(prize.spot()).is_equal(before)


func test_prize_arrow_ignores_a_hidden_pod_arrow() -> void:
	var pod: PodArrow = _arrow(Vector2(100, 0))
	var prize: PodArrow = _arrow(Vector2(2000, 0))
	var before: Vector2 = prize.spot()
	prize.step_aside_for(pod)
	assert_vector(prize.spot()).is_equal(before)


func test_bounty_arrow_clears_both_others() -> void:
	var pod: PodArrow = _arrow(Vector2(2000, 100))
	var prize: PodArrow = _arrow(Vector2(1800, 90))
	prize.step_aside_for(pod)
	var bounty: PodArrow = _arrow(Vector2(1900, 95))
	bounty.step_aside_for_all([pod, prize])
	for other: PodArrow in [pod, prize]:
		assert_float(bounty.spot().distance_to(other.spot())).is_greater_equal(PodArrow.APART - 0.5)


## Draft 102: it points the way to walk, and counts the walk.
func test_arrow_points_the_way_to_walk() -> void:
	var way := RouteGuide.Way.new()
	way.ahead = Vector2.DOWN
	way.walk = 3200.0
	way.is_plain = false
	var arrow: PodArrow = auto_free(PodArrow.new())
	arrow.point(Vector2(2000, 0), false, way)
	assert_float(arrow.spot().y).is_equal_approx(PodArrow.FRAME.end.y, 0.5)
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
