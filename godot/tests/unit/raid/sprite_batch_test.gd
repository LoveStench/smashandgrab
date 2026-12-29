extends GdUnitTestSuite
## Creature atlases: looks left to right, the movement loop top to bottom.

const CREATURES: Array[String] = [
	"swarmer",
	"spitter",
	"drifter",
	"bloater",
	"lasso",
	"howler",
	"brute",
	"follower",
	"nest",
]


func test_creature_frame_reads_one_look_of_three() -> void:
	assert_int(SpriteBatch.creature_frame(_atlas(96, 128))).is_equal(32)
	assert_int(SpriteBatch.creature_rows(_atlas(96, 128))).is_equal(4)


func test_creature_rows_single_row_atlas_is_still() -> void:
	assert_int(SpriteBatch.creature_rows(_atlas(192, 64))).is_equal(1)


func test_creature_sheets_have_square_frames_and_a_loop() -> void:
	for id: String in CREATURES:
		var atlas: Texture2D = load("res://assets/art/raid/%s.png" % id)
		var frame: int = SpriteBatch.creature_frame(atlas)
		assert_int(atlas.get_width()).override_failure_message(id).is_equal(
			frame * SpriteBatch.LOOKS
		)
		assert_int(atlas.get_height() % frame).override_failure_message(id).is_equal(0)
		assert_int(SpriteBatch.creature_rows(atlas)).override_failure_message(id).is_equal(4)


func test_creature_custom_phase_stays_in_the_loop() -> void:
	for id: int in [0, 1, 7, 100000]:
		var custom: Color = SpriteBatch.creature_custom(2, id, 1.0)
		assert_float(custom.r).is_equal(2.0)
		assert_bool(custom.g >= 0.0 and custom.g < 1.0).is_true()


func test_creature_custom_neighbours_are_out_of_step() -> void:
	var a: Color = SpriteBatch.creature_custom(0, 5, 1.0)
	var b: Color = SpriteBatch.creature_custom(0, 6, 1.0)
	assert_float(absf(a.g - b.g)).is_greater(0.25)


func test_base_frame_cuts_the_middle_of_the_first_frame() -> void:
	var frame: AtlasTexture = SpriteBatch.base_frame(_atlas(192, 256), 30)
	assert_that(frame.region).is_equal(Rect2(17, 17, 30, 30))


func test_base_frame_never_leaves_the_frame() -> void:
	var frame: AtlasTexture = SpriteBatch.base_frame(_atlas(96, 128), 500)
	assert_that(frame.region).is_equal(Rect2(0, 0, 32, 32))


func _atlas(w: int, h: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(w, h, false, Image.FORMAT_RGBA8))
