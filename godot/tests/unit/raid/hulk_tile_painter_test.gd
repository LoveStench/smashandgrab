extends GdUnitTestSuite
## Painting the raid's tiles (HulkTilePainter, Draft 47): one atlas source
## per biome with a fade alternative per neighbour and step, faces above
## floor, gaps left alone, and Flesh growth only where Flesh shows.

# Industrial on the left half, Flesh on the right; a gap at (2,3).
const ROWS: Array[String] = ["##########", "##########", "#........#", "#.~......#", "##########"]

var _layers: Array[TileMapLayer] = []


func after_test() -> void:
	for layer: TileMapLayer in _layers:
		layer.free()
	_layers.clear()


func _painter(radius: int = 0, growth_floor: float = 1.0) -> HulkTilePainter:
	var ids := PackedInt32Array()
	for y: int in ROWS.size():
		for x: int in ROWS[0].length():
			ids.append(0 if x < 5 else 1)
	var def := HulkTilesDef.new()
	def.growth_floor = growth_floor
	def.growth_face = growth_floor
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(10, 5), ids, radius, 0.0, 3)
	return HulkTilePainter.new(def, PackedStringArray(["industrial", "flesh"]), blend, 3)


func _paint(painter: HulkTilePainter) -> Array[TileMapLayer]:
	var tile_set: TileSet = painter.tile_set()
	var layer := TileMapLayer.new()
	var growth := TileMapLayer.new()
	layer.tile_set = tile_set
	growth.tile_set = tile_set
	_layers.append_array([layer, growth])
	painter.paint(layer, growth, RoomGrid.from_rows(PackedStringArray(ROWS)))
	return [layer, growth]


func test_painter_alternative_ids_per_neighbour_and_step() -> void:
	assert_int(HulkTilePainter.alternative(-1, 3)).is_equal(0)
	assert_int(HulkTilePainter.alternative(1, 0)).is_equal(0)
	assert_int(HulkTilePainter.alternative(0, 1)).is_equal(1)
	assert_int(HulkTilePainter.alternative(1, 2)).is_equal(BiomeBlend.MAX_STEP + 2)


func test_painter_is_tile_matches_the_atlas_layout() -> void:
	assert_bool(HulkTilePainter.is_tile(Vector2i(2, 0))).is_true()
	assert_bool(HulkTilePainter.is_tile(Vector2i(5, 0))).is_true()
	assert_bool(HulkTilePainter.is_tile(Vector2i(6, 0))).is_false()
	assert_bool(HulkTilePainter.is_tile(Vector2i(3, 1))).is_true()
	assert_bool(HulkTilePainter.is_tile(Vector2i(7, 2))).is_true()
	assert_bool(HulkTilePainter.is_tile(Vector2i(0, 3))).is_false()


func test_painter_tile_set_has_a_source_per_biome_and_growth() -> void:
	var tile_set: TileSet = _painter().tile_set()
	assert_bool(tile_set.has_source(0)).is_true()
	assert_bool(tile_set.has_source(1)).is_true()
	assert_bool(tile_set.has_source(HulkTilePainter.GROWTH_SOURCE)).is_true()
	var source: TileSetAtlasSource = tile_set.get_source(0)
	assert_int(source.get_tiles_count()).is_equal(
		HulkTiles.FLOOR_VARIANTS + HulkTiles.FACE_VARIANTS + 8
	)
	assert_int(source.get_alternative_tiles_count(Vector2i(0, 0))).is_equal(1 + BiomeBlend.MAX_STEP)
	var data: TileData = source.get_tile_data(Vector2i(0, 0), HulkTilePainter.alternative(1, 2))
	assert_object(data.material).is_not_null()


func test_painter_faces_above_floor_and_tops_elsewhere() -> void:
	var layer: TileMapLayer = _paint(_painter())[0]
	assert_int(layer.get_cell_atlas_coords(Vector2i(3, 1)).y).is_equal(HulkTiles.FACE_ROW)
	assert_int(layer.get_cell_atlas_coords(Vector2i(3, 0)).y).is_equal(HulkTiles.TOP_ROW)
	assert_int(layer.get_cell_atlas_coords(Vector2i(3, 4)).y).is_equal(HulkTiles.TOP_ROW)
	assert_int(layer.get_cell_atlas_coords(Vector2i(3, 2)).y).is_equal(HulkTiles.FLOOR_ROW)


func test_painter_uses_each_cells_biome_source() -> void:
	var layer: TileMapLayer = _paint(_painter())[0]
	assert_int(layer.get_cell_source_id(Vector2i(1, 2))).is_equal(0)
	assert_int(layer.get_cell_source_id(Vector2i(8, 2))).is_equal(1)


func test_painter_leaves_gaps_unpainted() -> void:
	var painted: Array[TileMapLayer] = _paint(_painter())
	assert_int(painted[0].get_cell_source_id(Vector2i(2, 3))).is_equal(-1)
	assert_int(painted[1].get_cell_source_id(Vector2i(2, 3))).is_equal(-1)


func test_painter_border_cells_fade_with_an_alternative() -> void:
	var layer: TileMapLayer = _paint(_painter(4))[0]
	assert_int(layer.get_cell_alternative_tile(Vector2i(4, 2))).is_greater(0)
	assert_int(layer.get_cell_alternative_tile(Vector2i(5, 2))).is_greater(0)


func test_painter_growth_only_where_flesh_shows() -> void:
	var growth: TileMapLayer = _paint(_painter(0, 1.0))[1]
	assert_int(growth.get_cell_source_id(Vector2i(2, 2))).is_equal(-1)
	assert_int(growth.get_cell_source_id(Vector2i(7, 2))).is_equal(HulkTilePainter.GROWTH_SOURCE)
	assert_int(growth.get_cell_atlas_coords(Vector2i(7, 1)).y).is_equal(
		HulkTilePainter.GROWTH_FACE_ROW
	)


func test_painter_no_growth_when_the_amount_is_zero() -> void:
	var growth: TileMapLayer = _paint(_painter(0, 0.0))[1]
	assert_int(growth.get_used_cells().size()).is_equal(0)


func test_painter_growth_cells_show_their_own_part_of_one_patch() -> void:
	var painter: HulkTilePainter = _painter(0, 1.0)
	var growth: TileMapLayer = _paint(painter)[1]
	var patch: int = painter.growth_patch(Vector2i(6, 2), 1.0)
	for x: int in [6, 7, 8]:
		assert_vector(growth.get_cell_atlas_coords(Vector2i(x, 2))).is_equal(
			Vector2i(patch * HulkTilePainter.GROWTH_PATCH + x % 3, 2)
		)


func test_painter_growth_patch_none_at_zero_chance() -> void:
	assert_int(_painter().growth_patch(Vector2i(6, 2), 0.0)).is_equal(-1)


func test_painter_tile_set_made_a_biome_at_a_time_is_the_same() -> void:
	var whole: TileSet = _painter().tile_set()
	var painter: HulkTilePainter = _painter()
	for i: int in painter.biomes.size() + 1:
		painter.add_biome(i)
		painter.add_biome(i)
	var parts: TileSet = painter.tile_set()
	assert_int(parts.get_source_count()).is_equal(whole.get_source_count())
	for i: int in painter.biomes.size():
		var tiles: TileSetSource = parts.get_source(i)
		assert_int(tiles.get_tiles_count()).is_equal(whole.get_source(i).get_tiles_count())
