extends GdUnitTestSuite
## The title's altar room (Draft 89): the ring is a hole that the rift and the hulk
## show through, and nothing behind it peeps out anywhere else.


func test_title_backdrop_room_is_open_only_inside_the_ring() -> void:
	var room: Image = TitleBackdrop.ROOM.get_image()
	var ring := Vector2i(TitleBackdrop.RING)
	assert_float(room.get_pixelv(ring).a).is_equal(0.0)
	for at: Vector2i in [Vector2i(2, 2), Vector2i(957, 2), Vector2i(2, 537), Vector2i(700, 300)]:
		assert_float(room.get_pixelv(at).a).is_equal(1.0)
	assert_float(room.get_pixelv(ring + Vector2i(186, 0)).a).is_equal(1.0)


func test_title_backdrop_hulk_covers_the_middle_of_the_ring_wherever_it_drifts() -> void:
	for k: int in 40:
		var at: Vector2 = TitleBackdrop.hulk_at(k * 3.7)
		assert_bool(Rect2(at, TitleBackdrop.HULK.get_size()).has_point(TitleBackdrop.RING)).is_true()
		assert_vector(at).is_equal(at.round())


func test_title_backdrop_view_starts_still_and_ends_at_the_ring() -> void:
	assert_bool(TitleBackdrop.view_at(0.0).is_equal_approx(Transform2D.IDENTITY)).is_true()
	var middle: Vector2 = TitleBackdrop.view_at(1.0) * TitleBackdrop.RING
	assert_vector(middle).is_equal_approx(SpacePicture.SCREEN * 0.5, Vector2.ONE)
