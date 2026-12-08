extends GdUnitTestSuite
## Saves PNGs to out/screenshots/ for a human check: the scale test pattern at
## 1080p, 1440p, 4K and ultrawide (pixel crispness), and the raid sandbox in
## play at 1080p and 1440p (swarm and HUD readability).
## Needs a real renderer and a visible window: run without --headless.
## Rendered frames are slow in the test runner, so gameplay is advanced by
## stepping the sandbox simulation directly, then a few frames are drawn.

const MAIN := preload("res://scenes/main/main.tscn")
const PATTERN := preload("res://scenes/dev/scale_test_pattern.tscn")
const SANDBOX := preload("res://scenes/raid/raid_sandbox.tscn")
const SIZES := {
	"1080p": Vector2i(1920, 1080),
	"1440p": Vector2i(2560, 1440),
	"4k": Vector2i(3840, 2160),
	"ultrawide_1440": Vector2i(3440, 1440),
}


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()


func test_game_screen_screenshots_saved_for_each_resolution() -> void:
	for label: String in SIZES:
		var path: String = _out("game_screen_%s.png" % label)
		await _capture(SIZES[label], PATTERN.instantiate(), path, 3)
		assert_bool(FileAccess.file_exists(path)).is_true()


func test_raid_sandbox_screenshots_saved_in_play() -> void:
	for label: String in ["1080p", "1440p"]:
		var sandbox: RaidSandbox = SANDBOX.instantiate()
		sandbox.invulnerable = true
		sandbox.ready.connect(
			func() -> void:
				_play_ahead(sandbox, 600),
		)
		var path: String = _out("raid_sandbox_%s.png" % label)
		await _capture(SIZES[label], sandbox, path, 3)
		assert_bool(FileAccess.file_exists(path)).is_true()


## Runs the sandbox for `ticks` physics ticks immediately, firing to the right.
func _play_ahead(sandbox: RaidSandbox, ticks: int) -> void:
	sandbox.set_physics_process(false)
	sandbox.player._mouse_screen = Vector2(700, 270)
	Input.action_press("fire")
	for i: int in ticks:
		sandbox._physics_process(1.0 / 60.0)
	Input.action_release("fire")


func _out(file: String) -> String:
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../out/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join(file)


func _capture(window_size: Vector2i, content: Node, path: String, frames: int) -> void:
	var host: SubViewport = auto_free(SubViewport.new())
	host.size = window_size
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(host)
	var game: Node = MAIN.instantiate()
	game.start_scene = null
	host.add_child(game)
	game.get_node("GameScreen").show_content(content)
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png(path)
	host.queue_free()


func test_raid_sandbox_tuning_panel_screenshots_saved() -> void:
	for label: String in ["1080p", "1440p"]:
		var sandbox: RaidSandbox = SANDBOX.instantiate()
		sandbox.invulnerable = true
		sandbox.ready.connect(
			func() -> void:
				_play_ahead(sandbox, 300)
				sandbox.tuning.toggle(),
		)
		var path: String = _out("raid_sandbox_tuning_%s.png" % label)
		await _capture(SIZES[label], sandbox, path, 3)
		assert_bool(FileAccess.file_exists(path)).is_true()
