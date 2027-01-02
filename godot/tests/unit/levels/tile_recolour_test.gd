extends GdUnitTestSuite
## Tile and prop recolours (TileRecolour, data/tile_recolour.json, Draft 47):
## ramps, roles and regions, the recolour itself, the lint, and that the
## shipped sheets are what the data makes.

const DATA := "res://data/tile_recolour.json"


func _sheet() -> Dictionary:
	return {
		"source": "res://assets/art/tiles/source/tech_lab_1.png",
		"roles": {
			"floor": ["111111", "333333"],
			"wall": ["111111", "555555", "777777"],
			"void": ["000000"],
		},
		"regions": { "floor": [0, 0, 2, 1] },
	}


func _palette() -> Dictionary:
	return {
		"floor": ["ff0000", "00ff00"],
		"wall": ["000000", "445566", "ffffff"],
		"void": ["0000ff"],
	}


func _image(colours: Array) -> Image:
	var image := Image.create(colours.size(), 1, false, Image.FORMAT_RGBA8)
	for x: int in colours.size():
		image.set_pixel(x, 0, colours[x])
	return image


func _shipped() -> Dictionary:
	return GameData.read_json(DATA, PackedStringArray())


func test_tile_ramp_one_stop_is_flat() -> void:
	assert_str(TileRecolour.ramp(["123456"], 0.7).to_html(false)).is_equal("123456")


func test_tile_ramp_ends_are_the_first_and_last_stops() -> void:
	assert_str(TileRecolour.ramp(["000000", "808080", "ffffff"], 0.0).to_html(false)).is_equal(
		"000000"
	)
	assert_str(TileRecolour.ramp(["000000", "808080", "ffffff"], 1.0).to_html(false)).is_equal(
		"ffffff"
	)


func test_tile_ramp_between_stops_blends() -> void:
	assert_str(TileRecolour.ramp(["000000", "ffffff"], 0.5).to_html(false)).is_equal("808080")


func test_tile_ramp_out_of_range_t_is_clamped() -> void:
	assert_str(TileRecolour.ramp(["000000", "ffffff"], -2.0).to_html(false)).is_equal("000000")
	assert_str(TileRecolour.ramp(["000000", "ffffff"], 3.0).to_html(false)).is_equal("ffffff")


func test_tile_ramp_empty_is_magenta() -> void:
	assert_object(TileRecolour.ramp([], 0.5)).is_equal(Color.MAGENTA)


func test_tile_role_region_wins_inside_it() -> void:
	assert_str(TileRecolour.role_of(_sheet(), "111111", 1, 0)).is_equal("floor")


func test_tile_role_region_role_skipped_outside_it() -> void:
	assert_str(TileRecolour.role_of(_sheet(), "111111", 2, 0)).is_equal("wall")
	assert_str(TileRecolour.role_of(_sheet(), "333333", 2, 0)).is_equal("")


func test_tile_role_unknown_colour_is_empty() -> void:
	assert_str(TileRecolour.role_of(_sheet(), "abcdef", 0, 0)).is_equal("")


func test_tile_rank_runs_dark_to_light() -> void:
	assert_float(TileRecolour.rank(_sheet(), "wall", "111111")).is_equal(0.0)
	assert_float(TileRecolour.rank(_sheet(), "wall", "555555")).is_equal(0.5)
	assert_float(TileRecolour.rank(_sheet(), "wall", "777777")).is_equal(1.0)


func test_tile_rank_single_colour_role_is_zero() -> void:
	assert_float(TileRecolour.rank(_sheet(), "void", "000000")).is_equal(0.0)


func test_tile_recolour_maps_each_colour_by_role_and_rank() -> void:
	var src: Image = _image([Color("111111"), Color("333333"), Color("555555"), Color("000000")])
	var out: Image = TileRecolour.recolour(src, _sheet(), _palette())
	assert_str(out.get_pixel(0, 0).to_html(false)).is_equal("ff0000")
	assert_str(out.get_pixel(1, 0).to_html(false)).is_equal("00ff00")
	assert_str(out.get_pixel(2, 0).to_html(false)).is_equal("445566")
	assert_str(out.get_pixel(3, 0).to_html(false)).is_equal("0000ff")


func test_tile_recolour_keeps_alpha_and_skips_transparent() -> void:
	var half := Color("555555")
	half.a8 = 128
	var src: Image = _image([half, Color(0.2, 0.4, 0.6, 0.0)])
	var out: Image = TileRecolour.recolour(src, _sheet(), _palette())
	assert_int(out.get_pixel(0, 0).a8).is_equal(src.get_pixel(0, 0).a8)
	assert_str(out.get_pixel(0, 0).to_html(false)).is_equal("445566")
	assert_object(out.get_pixel(1, 0)).is_equal(src.get_pixel(1, 0))


func test_tile_recolour_leaves_unknown_colours_and_source_alone() -> void:
	var src: Image = _image([Color("abcdef"), Color("555555")])
	var out: Image = TileRecolour.recolour(src, _sheet(), _palette())
	assert_str(out.get_pixel(0, 0).to_html(false)).is_equal("abcdef")
	assert_str(src.get_pixel(1, 0).to_html(false)).is_equal("555555")


func test_tile_recolour_role_without_ramp_is_left_alone() -> void:
	var src: Image = _image([Color("555555")])
	var out: Image = TileRecolour.recolour(src, _sheet(), { "floor": ["ff0000"] })
	assert_str(out.get_pixel(0, 0).to_html(false)).is_equal("555555")


func test_tile_unmapped_colours_lists_each_once() -> void:
	var src: Image = _image([Color("abcdef"), Color("abcdef"), Color("555555"), Color("333333")])
	assert_array(Array(TileRecolour.unmapped_colours(src, _sheet()))).contains_exactly(
		["abcdef", "333333"]
	)


func test_tile_cross_check_clean_data_has_no_errors() -> void:
	var data: Dictionary = { "sheets": { "a": _sheet() }, "biomes": { "industrial": _palette() } }
	assert_array(Array(TileRecolour.cross_check(data, PackedStringArray(["industrial"])))).is_empty()


func test_tile_cross_check_flags_a_missing_ramp() -> void:
	var palette: Dictionary = _palette()
	palette.erase("wall")
	var data: Dictionary = { "sheets": { "a": _sheet() }, "biomes": { "industrial": palette } }
	var errors: PackedStringArray = TileRecolour.cross_check(
		data,
		PackedStringArray(["industrial"]),
	)
	assert_str(" ".join(errors)).contains("no ramp for role 'wall'")


func test_tile_cross_check_flags_an_unknown_biome() -> void:
	var data: Dictionary = { "sheets": { "a": _sheet() }, "biomes": { "moon": _palette() } }
	assert_str(" ".join(TileRecolour.cross_check(data, PackedStringArray(["industrial"])))).contains(
		"'moon'"
	)


func test_tile_cross_check_flags_a_bad_colour() -> void:
	var palette: Dictionary = _palette()
	palette["void"] = ["12345g"]
	var data: Dictionary = { "sheets": { "a": _sheet() }, "biomes": { "industrial": palette } }
	assert_str(" ".join(TileRecolour.cross_check(data, PackedStringArray(["industrial"])))).contains(
		"12345g"
	)


func test_tile_cross_check_flags_a_bad_region_and_missing_source() -> void:
	var sheet: Dictionary = _sheet()
	sheet["source"] = "res://nowhere.png"
	sheet["regions"] = { "floor": [0, 0], "glass": [0, 0, 1, 1] }
	var errors: String = " ".join(
		TileRecolour.cross_check({ "sheets": { "a": sheet }, "biomes": { } }, PackedStringArray())
	)
	assert_str(errors).contains("must be [x, y, w, h]")
	assert_str(errors).contains("'glass' is not a role")
	assert_str(errors).contains("does not exist")


func test_tile_shipped_data_passes_the_lint() -> void:
	var errors: PackedStringArray = TileRecolour.cross_check(
		_shipped(),
		PackedStringArray(["industrial", "science", "flesh", "biodome"]),
	)
	assert_array(Array(errors)).is_empty()


func test_tile_shipped_sheets_have_no_unmapped_colours() -> void:
	var sheets: Dictionary = _shipped()["sheets"]
	for sheet_id: String in sheets:
		var src: Image = Image.load_from_file(
			ProjectSettings.globalize_path(sheets[sheet_id]["source"])
		)
		assert_array(Array(TileRecolour.unmapped_colours(src, sheets[sheet_id]))) \
				.override_failure_message("%s has colours with no role" % sheet_id) \
				.is_empty()


## The committed sheets are what the data makes now (run
## tools/gen_tile_recolours.gd after changing data/tile_recolour.json).
func test_tile_written_sheets_are_up_to_date() -> void:
	var data: Dictionary = _shipped()
	for sheet_id: String in data["sheets"]:
		var sheet: Dictionary = data["sheets"][sheet_id]
		var src: Image = Image.load_from_file(ProjectSettings.globalize_path(sheet["source"]))
		for biome: String in data["biomes"]:
			var path: String = TileRecolour.output_path(biome, sheet_id)
			var written: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
			written.convert(Image.FORMAT_RGBA8)
			var made: Image = TileRecolour.make_sheet(src, sheet, data["biomes"][biome])
			assert_bool(written.get_data() == made.get_data()) \
					.override_failure_message("%s is out of date: run tools/gen_tile_recolours.gd"
			% path) \
					.is_true()


func test_tile_recolour_never_keeps_the_packs_blue_or_olive() -> void:
	var data: Dictionary = _shipped()
	var sheet: Dictionary = data["sheets"]["tech_lab_1"]
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(sheet["source"]))
	var out: Image = TileRecolour.recolour(src, sheet, data["biomes"]["industrial"])
	var originals: Dictionary = { }
	for y: int in src.get_height():
		for x: int in src.get_width():
			if src.get_pixel(x, y).a8 > 0:
				originals[src.get_pixel(x, y).to_html(false)] = true
	for y: int in out.get_height():
		for x: int in out.get_width():
			var hex: String = out.get_pixel(x, y).to_html(false)
			if out.get_pixel(x, y).a8 > 0 and originals.has(hex):
				fail("pack colour %s survived at %d,%d" % [hex, x, y])
				return
