extends GdUnitTestSuite
## Renders the scale test pattern at 1080p, 1440p, 4K and ultrawide and saves
## PNGs to out/screenshots/ for a human check of pixel crispness.
## Needs a real renderer: run without --headless.

const MAIN := preload("res://scenes/main/main.tscn")
const SIZES := {
	"1080p": Vector2i(1920, 1080),
	"1440p": Vector2i(2560, 1440),
	"4k": Vector2i(3840, 2160),
	"ultrawide_1440": Vector2i(3440, 1440),
}


func test_game_screen_screenshots_saved_for_each_resolution() -> void:
	var out_dir: String = ProjectSettings.globalize_path("res://").path_join("../out/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	for label: String in SIZES:
		var path: String = out_dir.path_join("game_screen_%s.png" % label)
		await _capture(SIZES[label], path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func _capture(window_size: Vector2i, path: String) -> void:
	var host: SubViewport = auto_free(SubViewport.new())
	host.size = window_size
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(host)
	host.add_child(MAIN.instantiate())
	for i: int in 3:
		await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png(path)
	host.queue_free()
