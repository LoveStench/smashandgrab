extends GdUnitTestSuite
## Where biome props may stand (PropPlacer, Draft 47): never close enough to
## anything solid to pinch a passage, except backed against a straight wall.


func _level(rows: Array[String]) -> GeneratedLevel:
	return GeneratedLevel.from_rows(PackedStringArray(rows))


func _open() -> Array[String]:
	return [
		"##########",
		"#........#",
		"#........#",
		"#........#",
		"#........#",
		"#........#",
		"#........#",
		"##########",
	]


func test_prop_fits_in_the_middle_of_a_room() -> void:
	assert_bool(PropPlacer.fits(_level(_open()), Vector2i(4, 3), Vector2i(2, 2))).is_true()


func test_prop_one_tile_from_a_side_wall_does_not_fit() -> void:
	assert_bool(PropPlacer.fits(_level(_open()), Vector2i(2, 3), Vector2i(1, 1))).is_false()


func test_prop_backed_against_a_straight_wall_fits() -> void:
	assert_bool(PropPlacer.fits(_level(_open()), Vector2i(4, 1), Vector2i(1, 2))).is_true()


func test_prop_against_a_short_wall_stub_does_not_fit() -> void:
	var rows: Array[String] = _open()
	rows[0] = "#...#....#"
	assert_bool(PropPlacer.fits(_level(rows), Vector2i(4, 1), Vector2i(1, 1))).is_false()


func test_prop_on_a_wall_or_outside_does_not_fit() -> void:
	assert_bool(PropPlacer.fits(_level(_open()), Vector2i(0, 3), Vector2i(1, 1))).is_false()
	assert_bool(PropPlacer.fits(_level(_open()), Vector2i(9, 7), Vector2i(2, 2))).is_false()


func test_prop_near_another_container_does_not_fit() -> void:
	var rows: Array[String] = _open()
	rows[3] = "#.....C..#"
	assert_bool(PropPlacer.fits(_level(rows), Vector2i(4, 3), Vector2i(1, 1))).is_false()


func test_prop_may_cover_container_spots() -> void:
	var rows: Array[String] = _open()
	rows[3] = "#...cc...#"
	assert_bool(PropPlacer.fits(_level(rows), Vector2i(4, 3), Vector2i(2, 1))).is_true()


func test_prop_place_writes_its_char_on_the_footprint() -> void:
	var level: GeneratedLevel = _level(_open())
	PropPlacer.place(level, Vector2i(4, 3), Vector2i(2, 2), "M")
	for cell: Vector2i in [Vector2i(4, 3), Vector2i(5, 3), Vector2i(4, 4), Vector2i(5, 4)]:
		assert_str(level.char_at(cell)).is_equal("M")
	assert_str(level.char_at(Vector2i(6, 3))).is_equal(".")


func test_spot_near_a_step_out_from_the_wall_goes_back_against_it() -> void:
	var at: Vector2i = PropPlacer.spot_near(_level(_open()), Vector2i(4, 2), Vector2i(1, 1))
	assert_vector(at).is_equal(Vector2i(4, 1))


func test_spot_near_in_the_open_stays_on_the_spot() -> void:
	var at: Vector2i = PropPlacer.spot_near(_level(_open()), Vector2i(4, 4), Vector2i(2, 1))
	assert_vector(at).is_equal(Vector2i(4, 4))


func test_spot_near_in_a_corner_is_nowhere() -> void:
	var at: Vector2i = PropPlacer.spot_near(_level(_open()), Vector2i(1, 2), Vector2i(1, 1))
	assert_vector(at).is_equal(PropPlacer.NOWHERE)
