extends GdUnitTestSuite
## Biome colour fades (BiomeBlend, Draft 47): half way at a border, none past
## the radius, cells outside the rooms take the nearest biome.


## A width x 1 strip: biome 0 on the left `split` cells, 1 on the rest.
func _strip(width: int, split: int, unknown_from: int = -1) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for x: int in width:
		ids.append(-1 if unknown_from >= 0 and x >= unknown_from else (0 if x < split else 1))
	return ids


func test_blend_one_biome_has_no_fade() -> void:
	var blend: BiomeBlend = BiomeBlend.build(
		Vector2i(6, 1),
		PackedInt32Array([0, 0, 0, 0, 0, 0]),
		4,
		0.0,
		1,
	)
	for x: int in 6:
		assert_int(blend.step_at(Vector2i(x, 0))).is_equal(0)
		assert_int(blend.other_at(Vector2i(x, 0))).is_equal(-1)


func test_blend_border_cells_are_half_way_both_sides() -> void:
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(20, 1), _strip(20, 10), 8, 0.0, 1)
	assert_int(blend.step_at(Vector2i(9, 0))).is_equal(BiomeBlend.MAX_STEP)
	assert_int(blend.other_at(Vector2i(9, 0))).is_equal(1)
	assert_int(blend.step_at(Vector2i(10, 0))).is_equal(BiomeBlend.MAX_STEP)
	assert_int(blend.other_at(Vector2i(10, 0))).is_equal(0)


func test_blend_fades_out_towards_the_radius() -> void:
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(40, 1), _strip(40, 20), 8, 0.0, 1)
	var last: int = BiomeBlend.MAX_STEP
	for x: int in range(19, 10, -1):
		var step: int = blend.step_at(Vector2i(x, 0))
		assert_int(step).is_less_equal(last)
		last = step
	assert_int(blend.step_at(Vector2i(2, 0))).is_equal(0)
	assert_int(blend.other_at(Vector2i(2, 0))).is_equal(-1)


func test_blend_shares_add_up_to_one() -> void:
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(20, 1), _strip(20, 10), 8, 0.1, 3)
	for x: int in 20:
		var cell := Vector2i(x, 0)
		assert_float(blend.share_of(cell, 0) + blend.share_of(cell, 1)).is_equal_approx(1.0, 0.0001)


func test_blend_unknown_cells_take_the_nearest_biome() -> void:
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(10, 1), _strip(10, 3, 6), 0, 0.0, 1)
	assert_int(blend.biome_at(Vector2i(9, 0))).is_equal(1)
	assert_int(blend.biome_at(Vector2i(0, 0))).is_equal(0)


func test_blend_all_unknown_is_the_first_biome() -> void:
	var blend: BiomeBlend = BiomeBlend.build(
		Vector2i(3, 1),
		PackedInt32Array([-1, -1, -1]),
		4,
		0.0,
		1,
	)
	assert_int(blend.biome_at(Vector2i(1, 0))).is_equal(0)


func test_blend_zero_radius_has_no_fade() -> void:
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(20, 1), _strip(20, 10), 0, 0.0, 1)
	assert_int(blend.step_at(Vector2i(9, 0))).is_equal(0)


func test_blend_jitter_stays_in_range_and_repeats_with_the_seed() -> void:
	var a: BiomeBlend = BiomeBlend.build(Vector2i(30, 1), _strip(30, 15), 10, 0.5, 42)
	var b: BiomeBlend = BiomeBlend.build(Vector2i(30, 1), _strip(30, 15), 10, 0.5, 42)
	for x: int in 30:
		assert_int(a.step_at(Vector2i(x, 0))).is_between(0, BiomeBlend.MAX_STEP)
	assert_array(Array(a.step)).is_equal(Array(b.step))


func test_blend_outside_the_grid_is_neutral() -> void:
	var blend: BiomeBlend = BiomeBlend.build(Vector2i(4, 1), _strip(4, 2), 4, 0.0, 1)
	assert_int(blend.biome_at(Vector2i(-1, 0))).is_equal(-1)
	assert_float(blend.share_of(Vector2i(9, 9), 0)).is_equal(0.0)
