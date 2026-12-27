extends GdUnitTestSuite
## The in-house bulkhead sheet (BulkheadArt, Draft 49): its size, that it is
## the same every time and matches the file on disk, and that it only uses
## its palette so a bulkhead reads the same in every biome.


func _palette() -> Array[Color]:
	return [
		BulkheadArt.FRAME,
		BulkheadArt.STEEL,
		BulkheadArt.STEEL_LIGHT,
		BulkheadArt.SHADOW,
		BulkheadArt.DEEP,
		BulkheadArt.TORN,
		BulkheadArt.MARK,
		BulkheadArt.MARK_DARK,
	]


func test_bulkhead_art_sheet_size_matches_the_layout() -> void:
	var sheet: Image = BulkheadArt.build_sheet()
	assert_int(sheet.get_width()).is_equal(BulkheadFrames.FRAMES * BulkheadFrames.TILE)
	assert_int(sheet.get_height()).is_equal(BulkheadFrames.PIECES * BulkheadFrames.TILE)


func test_bulkhead_art_build_is_deterministic() -> void:
	var a: PackedByteArray = BulkheadArt.build_sheet().get_data()
	assert_bool(a == BulkheadArt.build_sheet().get_data()).is_true()


func test_bulkhead_art_file_on_disk_is_up_to_date() -> void:
	var path: String = ProjectSettings.globalize_path(BulkheadArt.PATH)
	var on_disk: Image = Image.load_from_file(path)
	assert_object(on_disk) \
			.override_failure_message("missing %s: run tools/gen_bulkhead_art.gd" % BulkheadArt.PATH) \
			.is_not_null()
	on_disk.convert(Image.FORMAT_RGBA8)
	assert_bool(on_disk.get_data() == BulkheadArt.build_sheet().get_data()) \
			.override_failure_message("%s is stale: run tools/gen_bulkhead_art.gd"
	% BulkheadArt.PATH) \
			.is_true()


func test_bulkhead_art_uses_only_its_palette() -> void:
	var sheet: Image = BulkheadArt.build_sheet()
	var allowed: Array[Color] = _palette()
	for y: int in sheet.get_height():
		for x: int in sheet.get_width():
			var c: Color = sheet.get_pixel(x, y)
			if c.a8 == 0:
				continue
			assert_bool(allowed.has(c)) \
					.override_failure_message("stray colour %s at %d,%d" % [c.to_html(), x, y]) \
					.is_true()


func test_bulkhead_art_cream_marker_in_every_unbroken_frame() -> void:
	var sheet: Image = BulkheadArt.build_sheet()
	for row: int in BulkheadFrames.PIECES:
		for column: int in BulkheadFrames.BROKEN:
			assert_bool(_has_mark(sheet, Vector2i(column, row))) \
					.override_failure_message("no marker in frame %d of piece %d" % [column, row]) \
					.is_true()


func test_bulkhead_art_shut_frame_covers_more_than_open() -> void:
	var sheet: Image = BulkheadArt.build_sheet()
	for row: int in BulkheadFrames.PIECES:
		var open: int = _opaque(sheet, Vector2i(BulkheadFrames.OPEN, row))
		var shut: int = _opaque(sheet, Vector2i(BulkheadFrames.SHUT, row))
		assert_int(shut).is_greater(open)


func test_bulkhead_art_jag_stays_in_its_spread() -> void:
	for n: int in range(-50, 50):
		assert_int(BulkheadArt.jag(n, 7)).is_between(0, 6)


func _has_mark(sheet: Image, cell: Vector2i) -> bool:
	var at: Vector2i = cell * BulkheadFrames.TILE
	for y: int in BulkheadFrames.TILE:
		for x: int in BulkheadFrames.TILE:
			var c: Color = sheet.get_pixel(at.x + x, at.y + y)
			if c == BulkheadArt.MARK or c == BulkheadArt.MARK_DARK:
				return true
	return false


## Pixels that are neither transparent nor the dark of an open slot.
func _opaque(sheet: Image, cell: Vector2i) -> int:
	var at: Vector2i = cell * BulkheadFrames.TILE
	var count: int = 0
	for y: int in BulkheadFrames.TILE:
		for x: int in BulkheadFrames.TILE:
			var c: Color = sheet.get_pixel(at.x + x, at.y + y)
			if c.a8 != 0 and c != BulkheadArt.DEEP:
				count += 1
	return count
