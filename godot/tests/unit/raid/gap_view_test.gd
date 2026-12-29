extends GdUnitTestSuite
## Which sides of a gap tile get a lip (GapView, Draft 81).


func test_open_sides_lone_gap_has_all_four() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["...", ".~.", "..."]))
	assert_array(Array(GapView.open_sides(grid, Vector2i(1, 1)))).is_equal([1, 1, 1, 1])


func test_open_sides_inside_a_tear_has_none() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["~~~", "~~~", "~~~"]))
	assert_array(Array(GapView.open_sides(grid, Vector2i(1, 1)))).is_equal([0, 0, 0, 0])


func test_open_sides_left_end_is_open_above_left_and_below() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["...", ".~~", "..."]))
	assert_array(Array(GapView.open_sides(grid, Vector2i(1, 1)))).is_equal([1, 1, 0, 1])
