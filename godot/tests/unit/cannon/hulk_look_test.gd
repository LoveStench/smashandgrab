extends GdUnitTestSuite
## HulkLook and HulkPicture (DESIGN §2, Draft 83): which picture a hulk gets,
## where the ship hits it, what it shows of its inside, and the data's lint.

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()


func _hulk(biomes: Array, event: bool = false, roll: float = 0.0) -> HulkDef:
	var hulk := HulkDef.new()
	hulk.biomes = PackedStringArray(biomes)
	hulk.is_event = event
	hulk.picture_roll = roll
	return hulk


func _look(biomes: Array, event: bool = false, roll: float = 0.0) -> HulkLook:
	return HulkLook.of(_hulk(biomes, event, roll), _content.looks)


func test_look_every_biome_mix_has_pictures_of_exactly_it() -> void:
	var mixes: Array[Array] = [
		["flesh", "industrial"],
		["flesh", "science"],
		["industrial", "science"],
		["flesh", "industrial", "science"],
	]
	for mix: Array in mixes:
		for roll: float in [0.0, 0.5, 1.0]:
			var have: Array = _look(mix, false, roll).biomes.duplicate()
			have.sort()
			assert_array(have).is_equal(mix)


func test_look_the_big_hulk_has_its_own() -> void:
	assert_bool(_look(["flesh", "industrial", "science"], true).event).is_true()
	assert_bool(_look(["flesh", "industrial", "science"]).event).is_false()


func test_look_the_roll_picks_between_them() -> void:
	var first: HulkLook = _look(["flesh", "industrial"], false, 0.0)
	assert_str(_look(["flesh", "industrial"], false, 0.99).id).is_not_equal(first.id)


func test_look_hulks_on_offer_together_all_look_different() -> void:
	for seed_value: int in 40:
		var hulks: Array[HulkDef] = HulkSet.offer(_content, seed_value + 1)
		HulkLook.spread(hulks, _content.looks)
		var seen: Array[String] = []
		for hulk: HulkDef in hulks:
			var id: String = HulkLook.of(hulk, _content.looks).id
			assert_array(seen).not_contains([id])
			seen.append(id)


func test_look_of_a_later_launch_is_the_same() -> void:
	var hulk: HulkDef = _hulk(["flesh", "science"], false, 0.7)
	hulk.seen_at = Vector2(700, -90)
	hulk.seen_zoom = 1.12
	hulk.seen_time = 4.5
	var launched: HulkDef = hulk.for_launch(4)
	assert_str(HulkLook.of(launched, _content.looks).id).is_equal(
		HulkLook.of(hulk, _content.looks).id
	)
	assert_vector(launched.seen_at).is_equal(hulk.seen_at)
	assert_float(launched.seen_zoom).is_equal(hulk.seen_zoom)
	assert_float(launched.seen_time).is_equal(hulk.seen_time)


func test_look_a_hulk_with_an_unknown_biome_still_gets_one() -> void:
	assert_object(_look(["mycelium"])).is_not_null()
	assert_object(_look([])).is_not_null()


func test_look_with_no_pictures_is_null() -> void:
	var none: Array[HulkLook] = []
	assert_object(HulkLook.of(_hulk(["flesh"]), none)).is_null()


func test_look_spots_are_on_the_picture() -> void:
	for look: HulkLook in _content.looks:
		var on := Rect2(-look.size * 0.5, look.size)
		for biome: String in look.biomes:
			assert_bool(on.has_point(look.hit(biome))).override_failure_message(look.id).is_true()
			assert_bool(on.has_point(look.light(biome))).override_failure_message(look.id).is_true()


func test_look_sheet_holds_every_size() -> void:
	for look: HulkLook in _content.looks:
		var sheet: Texture2D = load(HulkPicture.SHEETS % look.id)
		var all := Rect2(Vector2.ZERO, sheet.get_size())
		for size_scale: float in [1.0, 2.0, 8.0]:
			var part: Rect2 = HulkPicture.region(look.size, size_scale)
			assert_bool(all.encloses(part)).override_failure_message(look.id).is_true()


func test_look_lint_reports_a_section_with_no_spot() -> void:
	var problems: PackedStringArray = HulkLook.cross_check(
		{ "biomes": ["flesh", "mush"], "hits": { "flesh": [1, 2] }, "lights": { "flesh": [1] } },
		["flesh"],
	)
	var all: String = "\n".join(problems)
	assert_str(all).contains("biome 'mush' has no biome file")
	assert_str(all).contains("lights needs [x, y] for biome 'flesh'")
	assert_str(all).not_contains("hits needs [x, y] for biome 'flesh'")


func test_picture_shows_the_prize_and_the_infestation_it_has() -> void:
	var hulk: HulkDef = _hulk(["flesh", "science"])
	var plain := HulkPicture.new(hulk, _content)
	assert_bool(plain.shows_prize() or plain.shows_swarm()).is_false()
	hulk.prize = "the_heart"
	hulk.infestation = "swarmers"
	var full := HulkPicture.new(hulk, _content)
	assert_bool(full.shows_prize() and full.shows_swarm()).is_true()


func test_picture_close_by_uses_the_bigger_drawing() -> void:
	var size := Vector2(256, 160)
	assert_vector(HulkPicture.region(size, 1.0).size).is_equal(size)
	assert_vector(HulkPicture.region(size, 2.0).size).is_equal(size * 2.0)
	assert_vector(HulkPicture.region(size, 5.0).size).is_equal(size * 4.0)


func test_barrel_wedge_half_charged_is_the_bottom_half() -> void:
	var points: PackedVector2Array = CannonBarrel.wedge(0.5)
	for point: Vector2 in points:
		assert_float(point.y).is_greater_equal(-0.1)
	assert_bool(_near(points, Vector2(480, 270))).is_true()
	assert_bool(_near(points, Vector2(-480, 270))).is_true()


func test_barrel_wedge_lights_both_sides_alike() -> void:
	var points: PackedVector2Array = CannonBarrel.wedge(0.3)
	for point: Vector2 in points:
		assert_bool(_near(points, Vector2(-point.x, point.y))).is_true()


func test_barrel_wedge_uncharged_has_no_area() -> void:
	for point: Vector2 in CannonBarrel.wedge(0.0):
		assert_float(absf(point.x)).is_less(0.1)


func _near(points: PackedVector2Array, wanted: Vector2) -> bool:
	for point: Vector2 in points:
		if point.distance_to(wanted) < 0.5:
			return true
	return false


func test_rift_loops_through_its_frames() -> void:
	assert_int(SpacePicture.rift_frame(0.0)).is_equal(0)
	assert_int(SpacePicture.rift_frame(6.0 / SpacePicture.RIFT_FPS + 0.01)).is_equal(0)


func test_rift_stays_in_the_cannons_view_from_the_furthest_hulk() -> void:
	var def: CannonDef = GameData.cannon()
	var aim: Vector2 = Vector2.LEFT * def.field_radius * def.small_orbit_max
	var from: Vector2 = SpacePicture.rift_from(aim)
	assert_float(from.x - SpacePicture.RIFT_SIZE.x * 0.5).is_less(def.keyhole_radius)


func test_overlay_ship_cell_banks_and_burns() -> void:
	assert_vector(EntryOverlay.ship_cell(0.0, 0.0, 0.0).position).is_equal(Vector2(256, 0))
	assert_vector(EntryOverlay.ship_cell(1.0, 0.0, 0.0).position).is_equal(Vector2.ZERO)
	assert_vector(EntryOverlay.ship_cell(-1.0, 1.0, 0.0).position).is_equal(Vector2(512, 128))


func test_overlay_hull_of_a_biome_without_one_is_industrial() -> void:
	assert_str(EntryHull.biome_of("flesh")).is_equal("flesh")
	assert_str(EntryHull.biome_of("church")).is_equal("industrial")
