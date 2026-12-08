extends GdUnitTestSuite
## Saves PNGs of the Stage 2a test level to out/screenshots/ for a human
## check of the raid HUD (threat thermometer, oxygen, pod timer, horde
## banner and vignette, run end panel), bulkheads, pods, mixed creatures and
## enemy fire. Needs a real renderer: run without --headless. Gameplay is
## advanced by stepping the level directly, then a few frames are drawn.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const SIZES := { "1080p": Vector2i(1920, 1080), "1440p": Vector2i(2560, 1440) }


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()


## Near B1 with it closed (F prompt), in the hall's sleepers, threat past the warning line.
func test_raid_level_hall_screenshots_saved() -> void:
	for label: String in SIZES:
		var path: String = _out("raid_level_hall_%s.png" % label)
		await _capture(SIZES[label], _level(func(level: RaidLevel) -> void:
			level.player.position = RoomGrid.cell_center(Vector2i(19, 28))
			level.bulkheads.toggle_nearest(level.player.position, level.swarm, Vector2(-999, -999), 1.0)
			level.run.threat.value = 80.0
			level.raid_def.agro_radius = 300.0
			_play_ahead(level, 30)), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func test_raid_level_angered_screenshot_saved() -> void:
	var path: String = _out("raid_level_angered_1080p.png")
	await _capture(SIZES["1080p"], _level(func(level: RaidLevel) -> void:
		level.player.position = RoomGrid.cell_center(Vector2i(28, 26))
		level.run.threat.add(70.0)
		_play_ahead(level, 240)), path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func test_raid_level_pod_screenshot_saved() -> void:
	var path: String = _out("raid_level_pod_1080p.png")
	await _capture(SIZES["1080p"], _level(func(level: RaidLevel) -> void:
		level.player.position = level.layout.pods[0]
		level.run.oxygen.seconds_left = 45.0
		_play_ahead(level, 240)), path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func test_raid_level_run_end_screenshot_saved() -> void:
	var path: String = _out("raid_level_run_end_1080p.png")
	await _capture(SIZES["1080p"], _level(func(level: RaidLevel) -> void:
		level.player.position = level.layout.pods[1]
		_play_ahead(level, 660)), path)
	assert_bool(FileAccess.file_exists(path)).is_true()


func _level(prepare: Callable) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.invulnerable = true
	level.write_run_log = false
	level.ready.connect(func() -> void: prepare.call(level))
	return level


## Runs the level for `ticks` ticks immediately, firing to the right; the
## per-frame step runs too so effects fade and gore lands as in play.
func _play_ahead(level: RaidLevel, ticks: int) -> void:
	level.set_physics_process(false)
	level.player._mouse_screen = Vector2(700, 270)
	Input.action_press("fire")
	for i: int in ticks:
		level._physics_process(1.0 / 60.0)
		level._process(1.0 / 60.0)
		level.effects()._process(1.0 / 60.0)
	Input.action_release("fire")
	level.set_physics_process(true)


func _out(file: String) -> String:
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../out/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join(file)


func _capture(window_size: Vector2i, content: Node, path: String) -> void:
	var host: SubViewport = auto_free(SubViewport.new())
	host.size = window_size
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(host)
	var game: Node = MAIN.instantiate()
	game.start_scene = null
	host.add_child(game)
	game.get_node("GameScreen").show_content(content)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png(path)
	host.queue_free()
