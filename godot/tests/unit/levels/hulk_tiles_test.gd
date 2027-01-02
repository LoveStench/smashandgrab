extends GdUnitTestSuite
## The raid's front-facing tiles (HulkTiles, HulkTilesDef, Draft 47): which
## tile each cell shows, that variants repeat with the seed, the atlas built
## from the recoloured sheet, and the tile rules data.

const SOURCE := "res://assets/art/tiles/source/tech_lab_1.png"


func _walls(rows: Array[String]) -> Callable:
	return func(cell: Vector2i) -> bool:
		if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[0].length():
			return true
		return rows[cell.y][cell.x] == "#"


func _weights() -> PackedFloat32Array:
	return PackedFloat32Array([78, 10, 8, 4])


func test_hulk_wall_top_column_encodes_open_sides() -> void:
	assert_object(HulkTiles.wall_top(false, false, false)).is_equal(Vector2i(0, 2))
	assert_object(HulkTiles.wall_top(true, false, false)).is_equal(Vector2i(4, 2))
	assert_object(HulkTiles.wall_top(false, true, false)).is_equal(Vector2i(2, 2))
	assert_object(HulkTiles.wall_top(false, false, true)).is_equal(Vector2i(1, 2))
	assert_object(HulkTiles.wall_top(true, true, true)).is_equal(Vector2i(7, 2))


func test_hulk_wall_with_floor_below_is_a_face() -> void:
	var rows: Array[String] = ["###", "###", "..."]
	var tile: Vector2i = HulkTiles.wall_tile(Vector2i(1, 1), 7, _weights(), _walls(rows))
	assert_int(tile.y).is_equal(HulkTiles.FACE_ROW)


func test_hulk_wall_with_wall_below_is_a_top_with_trim_on_open_sides() -> void:
	var rows: Array[String] = ["...", ".##", ".##"]
	var tile: Vector2i = HulkTiles.wall_tile(Vector2i(1, 1), 7, _weights(), _walls(rows))
	assert_object(tile).is_equal(HulkTiles.wall_top(true, true, false))


func test_hulk_wall_at_level_edge_counts_outside_as_wall() -> void:
	var rows: Array[String] = ["##", "##"]
	assert_object(HulkTiles.wall_tile(Vector2i(0, 0), 1, _weights(), _walls(rows))) \
			.is_equal(HulkTiles.wall_top(false, false, false))


func test_hulk_floor_and_face_repeat_with_the_same_seed() -> void:
	for x: int in 40:
		var cell := Vector2i(x, x * 3)
		assert_object(HulkTiles.floor_tile(cell, 99, PackedFloat32Array([72, 7, 5, 12, 2, 2]))) \
				.is_equal(HulkTiles.floor_tile(cell, 99, PackedFloat32Array([72, 7, 5, 12, 2, 2])))
		assert_object(HulkTiles.face(cell, 99, _weights())).is_equal(
			HulkTiles.face(cell, 99, _weights())
		)


func test_hulk_floors_use_every_variant_over_a_room() -> void:
	var seen: Dictionary = { }
	for y: int in 16:
		for x: int in 16:
			seen[HulkTiles.floor_tile(Vector2i(x, y), 5, PackedFloat32Array([72, 7, 5, 12, 2, 2])).x] = true
	assert_int(seen.size()).is_equal(HulkTiles.FLOOR_VARIANTS)


func test_hulk_noise_is_in_range_and_changes_with_seed() -> void:
	var differs: int = 0
	for x: int in 50:
		var a: float = HulkTiles.noise(Vector2i(x, 2), 1, 0)
		assert_float(a).is_between(0.0, 0.9999999)
		if a != HulkTiles.noise(Vector2i(x, 2), 2, 0):
			differs += 1
	assert_int(differs).is_greater(45)


func test_hulk_noise_handles_negative_seed() -> void:
	assert_float(HulkTiles.noise(Vector2i(3, 4), -987654321, 2)).is_between(0.0, 0.9999999)


func test_hulk_pick_follows_weights_and_edges() -> void:
	var w := PackedFloat32Array([1, 0, 3])
	assert_int(HulkTiles.pick(w, 0.0)).is_equal(0)
	assert_int(HulkTiles.pick(w, 0.3)).is_equal(2)
	assert_int(HulkTiles.pick(w, 0.9999)).is_equal(2)


func test_hulk_pick_empty_or_zero_weights_is_first() -> void:
	assert_int(HulkTiles.pick(PackedFloat32Array(), 0.5)).is_equal(0)
	assert_int(HulkTiles.pick(PackedFloat32Array([0, 0]), 0.5)).is_equal(0)
	assert_int(HulkTiles.pick(PackedFloat32Array([-5, 2]), 0.1)).is_equal(1)


func test_hulk_atlas_is_a_32px_grid_with_the_faces_copied() -> void:
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	var atlas: Image = HulkTiles.build_atlas(src)
	assert_object(atlas.get_size()).is_equal(HulkTiles.ATLAS_SIZE * HulkTiles.TILE)
	src.convert(Image.FORMAT_RGBA8)
	var face: Image = atlas.get_region(Rect2i(0, HulkTiles.FACE_ROW * 32, 32, 32))
	assert_bool(face.get_data() == src.get_region(Rect2i(HulkTiles.SRC_FACES[0], Vector2i(32, 32))).get_data()).is_true()


func test_hulk_atlas_plate_is_mirrored() -> void:
	var atlas: Image = HulkTiles.build_atlas(
		Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	)
	for y: int in 32:
		for x: int in 16:
			assert_object(atlas.get_pixel(x, y)).is_equal(atlas.get_pixel(31 - x, y))


func test_hulk_atlas_every_tile_is_filled() -> void:
	for biome: String in ["industrial", "science", "flesh"]:
		var atlas: Image = (load(HulkTiles.atlas_path(biome)) as Texture2D).get_image()
		assert_vector(atlas.get_size()).is_equal(HulkTiles.ATLAS_SIZE * HulkTiles.TILE)
		for y: int in HulkTiles.ATLAS_SIZE.y:
			for x: int in HulkTiles.ATLAS_SIZE.x:
				if HulkTilePainter.is_tile(Vector2i(x, y)):
					assert_bool(atlas.get_region(Rect2i(x * 32, y * 32, 32, 32)).is_invisible()) \
							.override_failure_message("%s tile %s is empty"
					% [biome, Vector2i(x, y)]) \
							.is_false()


func test_hulk_tiles_def_reads_the_data() -> void:
	var def: HulkTilesDef = GameData.hulk_tiles()
	assert_int(def.floor_weights.size()).is_equal(HulkTiles.FLOOR_VARIANTS)
	assert_int(def.face_weights.size()).is_equal(HulkTiles.FACE_VARIANTS)
	assert_str(def.growth_biome).is_equal("flesh")


func test_hulk_tiles_def_lint_flags_wrong_counts_negatives_and_biome() -> void:
	var errors: String = " ".join(
		HulkTilesDef.cross_check(
			{ "floor_weights": [1, 2], "face_weights": [1, -1, 1, 1, 1, 1], "growth_biome": "moon" },
			PackedStringArray(["flesh"]),
		),
	)
	assert_str(errors).contains("floor_weights needs exactly %d" % HulkTiles.FLOOR_VARIANTS)
	assert_str(errors).contains("'-1' is not a weight")
	assert_str(errors).contains("growth_biome 'moon'")


func test_hulk_tiles_def_lint_passes_the_shipped_data() -> void:
	var data: Dictionary = GameData.read_json("res://data/hulk_tiles.json", PackedStringArray())
	assert_array(
		Array(
			HulkTilesDef.cross_check(
				data,
				PackedStringArray(["industrial", "science", "flesh", "biodome"]),
			)
		)
	).is_empty()
