extends GdUnitTestSuite

const GAME_SCREEN := preload("res://scenes/main/game_screen.tscn")


func _make_screen(window_size: Vector2i) -> GameScreen:
	var host: SubViewport = auto_free(SubViewport.new())
	host.size = window_size
	add_child(host)
	var screen: GameScreen = GAME_SCREEN.instantiate()
	host.add_child(screen)
	return screen


func test_game_screen_at_1440p_scales_and_sets_shader() -> void:
	var screen: GameScreen = _make_screen(Vector2i(2560, 1440))
	var shader_scale: float = (screen.material as ShaderMaterial).get_shader_parameter("scale")
	assert_float(screen.scale.x).is_equal_approx(8.0 / 3.0, 0.0001)
	assert_float(shader_scale).is_equal_approx(8.0 / 3.0, 0.0001)


func test_game_screen_internal_viewport_is_960x540() -> void:
	var screen: GameScreen = _make_screen(Vector2i(3840, 2160))
	assert_vector(screen.get_node("GameViewport").size).is_equal(Vector2i(960, 540))


## Bug: no sound was heard in game. 2D sound players inside a SubViewport
## are silent unless that viewport has its own 2D audio listener.
func test_game_screen_viewport_listens_for_2d_audio() -> void:
	var screen: GameScreen = _make_screen(Vector2i(1920, 1080))
	var viewport: SubViewport = screen.get_node("GameViewport")
	assert_bool(viewport.audio_listener_enable_2d).is_true()


func test_game_screen_resize_refits_and_emits_fit_changed() -> void:
	var screen: GameScreen = _make_screen(Vector2i(1920, 1080))
	var host: SubViewport = screen.get_parent()
	monitor_signals(screen)
	host.size = Vector2i(3840, 2160)
	await assert_signal(screen).wait_until(500).is_emitted("fit_changed", [4.0])
	assert_float(screen.scale.x).is_equal(4.0)


func test_game_screen_show_content_replaces_previous_content() -> void:
	var screen: GameScreen = _make_screen(Vector2i(1920, 1080))
	var viewport: SubViewport = screen.get_node("GameViewport")
	screen.show_content(Node2D.new())
	screen.show_content(Node2D.new())
	await get_tree().process_frame
	assert_int(viewport.get_child_count()).is_equal(1)


func test_game_screen_staged_content_sits_under_and_is_kept_when_shown() -> void:
	var screen: GameScreen = _make_screen(Vector2i(1920, 1080))
	var viewport: SubViewport = screen.get_node("GameViewport")
	var old := Node2D.new()
	var next := Node2D.new()
	screen.show_content(old)
	screen.stage_content(next)
	assert_int(next.get_index()).is_less(old.get_index())
	screen.show_content(next)
	await get_tree().process_frame
	assert_bool(is_instance_valid(old)).is_false()
	assert_int(viewport.get_child_count()).is_equal(1)
