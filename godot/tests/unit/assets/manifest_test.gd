extends GdUnitTestSuite
## The manifest is the record of every asset (CLAUDE.md, Art and audio).

const MANIFEST := "res://../assets/manifest.csv"
const ASSET_ROOT := "res://assets"
const ASSET_EXTENSIONS := ["png", "wav", "ogg", "mp3", "ttf", "otf"]
const COLUMNS := [
	"id",
	"file",
	"kind",
	"source_url",
	"author",
	"licence",
	"date_added",
	"status",
	"where_used",
]
const STATUSES := ["placeholder", "free", "custom"]


func _rows() -> Array[Dictionary]:
	var file := FileAccess.open(ProjectSettings.globalize_path(MANIFEST), FileAccess.READ)
	var header: PackedStringArray = file.get_csv_line()
	assert_array(Array(header)).is_equal(COLUMNS)
	var rows: Array[Dictionary] = []
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() == 1 and line[0].is_empty():
			continue
		assert_int(line.size()).override_failure_message("bad manifest row: %s" % [line]).is_equal(
			COLUMNS.size()
		)
		if line.size() == COLUMNS.size():
			var row: Dictionary = { }
			for c: int in COLUMNS.size():
				row[COLUMNS[c]] = line[c]
			rows.append(row)
	return rows


func test_manifest_every_row_file_exists() -> void:
	for row: Dictionary in _rows():
		assert_bool(FileAccess.file_exists(row["file"])).override_failure_message(row["file"]).is_true()


func test_manifest_every_asset_file_has_a_row() -> void:
	var listed: Array = _rows().map(
		func(row: Dictionary) -> String:
			return row["file"],
	)
	for path: String in _asset_files(ASSET_ROOT):
		assert_bool(listed.has(path)) \
				.override_failure_message("no manifest row for " + path) \
				.is_true()


func test_manifest_ids_are_unique_and_statuses_valid() -> void:
	var seen: Dictionary = { }
	for row: Dictionary in _rows():
		assert_bool(seen.has(row["id"])).override_failure_message("duplicate id " + row["id"]).is_false()
		seen[row["id"]] = true
		assert_bool(STATUSES.has(row["status"])).override_failure_message(row["id"]).is_true()


func test_manifest_sprites_and_tiles_sit_on_32px_grid() -> void:
	for row: Dictionary in _rows():
		if row["kind"] in ["sprite", "tileset"]:
			var image: Image = Image.load_from_file(row["file"])
			assert_int(image.get_width() % 32).override_failure_message(row["file"]).is_equal(0)
			assert_int(image.get_height() % 32).override_failure_message(row["file"]).is_equal(0)


func _asset_files(dir: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() in ASSET_EXTENSIONS:
			found.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_asset_files(dir.path_join(sub)))
	return found
