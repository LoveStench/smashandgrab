extends GdUnitTestSuite
## Where blood may land (GoreStainView.mask_of).

const STAINS := preload("res://scripts/raid/gore_stain_view.gd")
const ROWS: Array[String] = ["#######", "#.....#", "#..~..#", "#.....#", "#######"]


## Draft 104: it is filled in a few rows a frame while the launch plays.
func test_gore_mask_a_few_rows_at_a_time_is_the_same() -> void:
	var grid: RoomGrid = RoomGrid.from_rows(PackedStringArray(ROWS))
	var stands := func(_cell: Vector2i) -> bool:
		return false
	var whole: Image = STAINS.blank_mask(grid)
	STAINS.mask_rows(whole, grid, stands, 0, grid.height)
	var parts: Image = STAINS.blank_mask(grid)
	for from: int in range(0, grid.height, 2):
		STAINS.mask_rows(parts, grid, stands, from, from + 2)
	assert_array(parts.get_data()).is_equal(whole.get_data())
	assert_float(whole.get_pixel(1, 1).r).is_equal(1.0)
	assert_float(whole.get_pixel(3, 2).r).is_equal(0.0)
