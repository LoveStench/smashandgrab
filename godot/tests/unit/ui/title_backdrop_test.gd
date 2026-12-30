extends GdUnitTestSuite
## The title's altar room (Drafts 89 and 90): the ring is a hole that the hulk shows
## through, the O of the name is a hole that the rift shows through, and nothing
## behind them peeps out anywhere else.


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


func test_title_backdrop_o_is_open_in_the_middle_and_hides_the_corners_of_the_rift() -> void:
	var logo: Image = TitleBackdrop.LOGO.get_image()
	var middle := Vector2i(TitleBackdrop.O_AT - TitleBackdrop.LOGO_AT)
	assert_float(logo.get_pixelv(middle).a).is_equal(0.0)
	var half: int = int(TitleBackdrop.O_BOX * 0.5) - 1
	for corner: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		assert_float(logo.get_pixelv(middle + corner * half).a).is_equal(1.0)


func test_title_backdrop_o_region_stays_inside_one_rift_frame() -> void:
	for k: int in 12:
		var now: float = k / SpacePicture.RIFT_FPS + 0.01
		var frame := Rect2(
			Vector2(SpacePicture.rift_frame(now) * SpacePicture.RIFT_SIZE.x, 0.0),
			SpacePicture.RIFT_SIZE,
		)
		assert_bool(frame.encloses(TitleBackdrop.o_region(now))).is_true()


func test_title_backdrop_logo_stays_above_the_slots() -> void:
	var title: Control = auto_free(load("res://scenes/ui/title_screen.tscn").instantiate())
	var used: Rect2i = TitleBackdrop.LOGO.get_image().get_used_rect()
	var foot: float = TitleBackdrop.LOGO_AT.y + used.end.y
	assert_float(foot).is_less((title.get_node("Cards") as Control).offset_top)
