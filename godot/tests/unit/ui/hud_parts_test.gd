extends GdUnitTestSuite
## The raid HUD's shared shapes (Draft 91).


func test_hud_arrow_points_the_way_it_is_told() -> void:
	for turn: int in 8:
		var ahead := Vector2.from_angle(TAU * turn / 8.0)
		var shape: PackedVector2Array = HudParts.arrow_shape(Vector2.ZERO, ahead, HudParts.ARROW)
		assert_float(shape[0].dot(ahead)).is_equal_approx(HudParts.ARROW.x * 0.5, 0.01)
		for k: int in range(1, shape.size()):
			assert_float(shape[k].dot(ahead)).is_less(0.0)


func test_hud_bar_fill_stays_inside_its_well() -> void:
	var well := Rect2(1, 1, 138, 12)
	assert_float(HudParts._part(well, -1.0).size.x).is_equal(0.0)
	assert_float(HudParts._part(well, 0.5).size.x).is_equal(69.0)
	assert_float(HudParts._part(well, 2.0).size.x).is_equal(138.0)
