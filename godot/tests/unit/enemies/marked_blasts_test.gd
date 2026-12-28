extends GdUnitTestSuite


func test_marked_blasts_hurt_only_when_the_fuse_ends() -> void:
	var marks := MarkedBlasts.new()
	marks.mark(Vector2(100, 100), 40.0, 12.0, 1.0)
	assert_float(marks.step(0.9, Vector2(100, 100))).is_equal(0.0)
	assert_float(marks.step(0.2, Vector2(100, 100))).is_equal(12.0)
	assert_int(marks.count()).is_equal(0)
	assert_int(marks.landed.size()).is_equal(1)


func test_marked_blasts_miss_who_left_the_circle() -> void:
	var marks := MarkedBlasts.new()
	marks.mark(Vector2(100, 100), 40.0, 12.0, 0.5)
	assert_float(marks.step(0.6, Vector2(141, 100))).is_equal(0.0)
