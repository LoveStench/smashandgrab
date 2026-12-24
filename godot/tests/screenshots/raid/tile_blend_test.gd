extends GdUnitTestSuite
## The biome fade's colours (tile_blend.gdshader), read back from real pixels.
## Bug 2026-12-24: the tile's colour was multiplied in twice, so a fading
## tile came out darker than either biome and the border was a hard edge.
## Needs a real renderer: run without --headless.

const SHADER := preload("res://resources/shaders/tile_blend.gdshader")
const SIZE := Vector2i(32, 32)


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()


func _flat(colour: Color) -> ImageTexture:
	var image := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(colour)
	return ImageTexture.create_from_image(image)


## The middle pixel of a `base` tile faded towards `other`.
func _drawn(base: Color, other: Color, amount: float, tint := Color.WHITE) -> Color:
	var view: SubViewport = auto_free(SubViewport.new())
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.texture = _flat(base)
	sprite.self_modulate = tint
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("other_atlas", _flat(other))
	material.set_shader_parameter("amount", amount)
	sprite.material = material
	view.add_child(sprite)
	for k: int in 2:
		await RenderingServer.frame_post_draw
	return view.get_texture().get_image().get_pixel(16, 16)


func _assert_grey(got: Color, value: float) -> void:
	assert_float(got.r).is_equal_approx(value, 0.02)
	assert_float(got.g).is_equal_approx(value, 0.02)
	assert_float(got.b).is_equal_approx(value, 0.02)


func test_tile_blend_no_fade_keeps_the_tile_colour() -> void:
	_assert_grey(await _drawn(Color(0.4, 0.4, 0.4), Color.WHITE, 0.0), 0.4)


func test_tile_blend_half_way_is_between_the_two_biomes() -> void:
	_assert_grey(await _drawn(Color(0.2, 0.2, 0.2), Color(0.6, 0.6, 0.6), 0.5), 0.4)


func test_tile_blend_keeps_the_layer_tint() -> void:
	var half := Color(0.5, 0.5, 0.5)
	_assert_grey(await _drawn(Color(0.8, 0.8, 0.8), Color(0.8, 0.8, 0.8), 0.5, half), 0.4)
