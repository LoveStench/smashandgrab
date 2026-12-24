extends GdUnitTestSuite
## FloorPlan: a level's floor worked out off the scene tree.

const ROWS: Array[String] = ["#####", "#.~.#", "#####"]


func _plan() -> FloorPlan:
	var grid: RoomGrid = RoomGrid.from_rows(PackedStringArray(ROWS))
	return FloorPlan.build(grid, null, GameData.hulk_tiles(), 3)


func _layer(data: PackedByteArray) -> TileMapLayer:
	var layer: TileMapLayer = auto_free(TileMapLayer.new())
	layer.tile_map_data = data
	return layer


func test_floor_plan_every_cell_is_a_tile_or_a_gap() -> void:
	var plan: FloorPlan = _plan()
	assert_int(_layer(plan.tiles).get_used_cells().size()).is_equal(14)
	assert_array(_layer(plan.gaps).get_used_cells()).contains_exactly([Vector2i(2, 1)])


func test_floor_plan_same_seed_same_floor() -> void:
	assert_array(_plan().tiles).is_equal(_plan().tiles)


func test_floor_plan_test_level_uses_the_default_biome() -> void:
	assert_str(_plan().biome_id_at(Vector2i(1, 1))).is_equal(FloorPlan.DEFAULT_BIOME)


func test_floor_plan_outside_the_level_uses_the_first_biome() -> void:
	assert_str(_plan().biome_id_at(Vector2i(-5, 90))).is_equal(FloorPlan.DEFAULT_BIOME)
