extends GdUnitTestSuite
## Saves PNGs of Stage 4 to out/screenshots/ for a human check (the hulk
## cards moved to the mothership screenshots): a generated level's dock in its biome tint,
## a bit door with its price and F prompt, and vent grates. Needs a real
## renderer: run without --headless.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const SIZES := { "1080p": Vector2i(1920, 1080), "1440p": Vector2i(2560, 1440) }


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()
	Session.reset()


## A three-biome hulk whose level has a vault and vents.
func _hulk() -> HulkDef:
	var content: LevelContent = Session.level_content()
	for s: int in range(200, 400):
		var hulk := HulkDef.make(
			"Pale Harrow",
			PackedStringArray(["industrial", "science", "flesh"]),
			Vector2i(7, 5),
			DifficultyDef.of_danger(35),
			s,
		)
		var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
		if level.vault.x >= 0 and level.vent_cells.size() >= 4:
			return hulk
	return null


func _level(prepare: Callable) -> RaidLevel:
	Session.reset()
	Session.offer_seed = 4242
	Session.hulk = _hulk()
	var level: RaidLevel = LEVEL.instantiate()
	level.generated = true
	level.invulnerable = true
	level.write_run_log = false
	level.ready.connect(
		func() -> void:
			prepare.call(level),
	)
	return level


func test_generated_level_dock_screenshot_saved() -> void:
	var path: String = _out("generated_level_dock_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				_play_ahead(level, 30),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


func test_generated_level_bit_door_screenshot_saved() -> void:
	var path: String = _out("generated_level_bit_door_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				level.loot.haul.add_bits(80)
				_stand_beside(level, level.bit_doors.cells(0))
				_play_ahead(level, 10),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


func test_generated_level_vents_screenshot_saved() -> void:
	var path: String = _out("generated_level_vents_1080p.png")
	await _capture(
		SIZES["1080p"],
		_level(
			func(level: RaidLevel) -> void:
				var cells: Array = []
				cells.assign(level.layout.vent_cells)
				_stand_beside(level, cells)
				_play_ahead(level, 10),
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


## Draft 102: the minimap in the corner and over a fight, half the hulk seen.
func test_generated_level_minimap_screenshots_saved() -> void:
	for view: String in ["CORNER", "OVER"]:
		var path: String = _out("minimap_%s_1080p.png" % view.to_lower())
		await _capture(SIZES["1080p"], _level(_explore.bind(Minimap.View[view])), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


func _explore(level: RaidLevel, view: Minimap.View) -> void:
	var slots: Array[Vector2i] = level.level.graph.slots
	for k: int in slots.size() / 2:
		level.map.enter(GeneratedLevel.tile_of(slots[k], Vector2i(8, 8)))
	level.player.position = RoomGrid.cell_center(GeneratedLevel.tile_of(slots[3], Vector2i(8, 8)))
	for k: int in 30:
		level.spawn_enemy(level.player.position + Vector2(90 + (k % 6) * 26, -60 + k * 5))
	level.hud().minimap().show_view(view)
	_play_ahead(level, 20)


## Puts the player on open floor next to one of `cells`.
func _stand_beside(level: RaidLevel, cells: Array) -> void:
	for cell: Vector2i in cells:
		for step: Vector2i in FlowField.ORTHOGONALS:
			var next: Vector2i = cell + step
			if not level.grid.blocks(next, true) and not level.grid.is_vent(next):
				level.player.position = RoomGrid.cell_center(next)
				return


func _play_ahead(level: RaidLevel, ticks: int) -> void:
	level.set_physics_process(false)
	for i: int in ticks:
		level._physics_process(1.0 / 60.0)
		level._process(1.0 / 60.0)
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
	game.raid_scene = null
	host.add_child(game)
	game.get_node("GameScreen").show_content(content)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	host.get_texture().get_image().save_png(path)
	host.queue_free()
