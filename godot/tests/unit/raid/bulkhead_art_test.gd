extends GdUnitTestSuite
## The bulkhead sheet (rendered by tools/blender, Draft 81): it has the layout
## BulkheadFrames reads, and the pictures say what they mean: shut covers the
## tile, open does not.

const TILE := BulkheadFrames.TILE


func _sheet() -> Image:
	return (load(BulkheadFrames.SHEET) as Texture2D).get_image()


## Pixels brighter than floor in the tile part of a cell.
func _covered(sheet: Image, row: int, column: int) -> int:
	var at: Vector2i = Vector2i(Vector2(column, row) * BulkheadFrames.CELL)
	var count: int = 0
	for y: int in TILE:
		for x: int in TILE:
			var c: Color = sheet.get_pixelv(at + Vector2i(x, int(BulkheadFrames.ABOVE) + y))
			if c.a > 0.5 and c.v > 0.35:
				count += 1
	return count


func test_bulkhead_art_sheet_size_matches_the_layout() -> void:
	assert_vector(Vector2(_sheet().get_size())).is_equal(
		Vector2(BulkheadFrames.FRAMES, BulkheadFrames.PIECES) * BulkheadFrames.CELL
	)


func test_bulkhead_art_shut_frame_covers_more_than_open() -> void:
	var sheet: Image = _sheet()
	for row: int in BulkheadFrames.PIECES:
		assert_int(_covered(sheet, row, BulkheadFrames.SHUT)) \
				.override_failure_message("piece %d" % row) \
				.is_greater(_covered(sheet, row, BulkheadFrames.OPEN) * 2)


## What stops you fills its tile: a shut side door is no thin blade.
func test_bulkhead_art_shut_side_door_spans_most_of_its_tile() -> void:
	var sheet: Image = _sheet()
	var row: int = BulkheadFrames.VERTICAL_ROW + BulkheadFrames.MIDDLE
	assert_int(_covered(sheet, row, BulkheadFrames.SHUT)).is_greater(TILE * TILE / 2)
