extends GdUnitTestSuite
## Saves PNGs of the launch (Draft 50) to out/screenshots/: each beat of the
## ram at 1080p and 1440p (clear of the barrel, early and late flight, the overdrive
## warning, the hull rush, the frozen hit, the impact burst); and at 1080p
## the raid's insertion intro (the ship flying in, the crash, the jump out).
## Each state is set up with physics stopped, so the picture holds still.
## Needs a real renderer.

const MAIN := preload("res://scenes/main/main.tscn")
const ENTRY := preload("res://scenes/entry/entry_level.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const SIZES := { "1080p": Vector2i(1920, 1080), "1440p": Vector2i(2560, 1440) }
const TICK := 1.0 / 60.0


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()
	get_tree().paused = false


func test_entry_sequence_screenshots_saved() -> void:
	var states: Dictionary = _states()
	for state: String in states:
		for label: String in SIZES:
			var path: String = _out("entry_%s_%s.png" % [state, label])
			var at: Array = states[state]
			await _capture(SIZES[label], _entry(_at_phase.bind(at[0], at[1])), path)
			assert_bool(FileAccess.file_exists(path)).is_true()


func test_entry_raid_insertion_screenshots_saved() -> void:
	var moments: Dictionary = { "fly_in": 0.14, "crash": 0.28, "jump_out": 0.46 }
	for moment: String in moments:
		var path: String = _out("entry_raid_insertion_%s_1080p.png" % moment)
		await _capture(SIZES["1080p"], _insertion(moments[moment]), path)
		assert_bool(FileAccess.file_exists(path)).is_true()


## The raid opening on the insertion, held `seconds` in.
func _insertion(seconds: float) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.place_sleepers = false
	level.write_run_log = false
	level.insertion = true
	level.ready.connect(_hold_insertion.bind(level, seconds))
	return level


func _hold_insertion(level: RaidLevel, seconds: float) -> void:
	level.set_physics_process(false)
	while level.intro.time < seconds:
		level.intro.advance(TICK)


## State name -> [phase, seconds into it].
func _states() -> Dictionary:
	return {
		"clear": [EntrySequence.Phase.CLEAR, 0.04],
		"flight_early": [EntrySequence.Phase.FLIGHT, 0.3],
		"flight_late": [EntrySequence.Phase.FLIGHT, 0.9],
		"burners_catch": [EntrySequence.Phase.WARNING, 0.05],
		"warning": [EntrySequence.Phase.WARNING, 0.35],
		"rush_early": [EntrySequence.Phase.RUSH, 0.12],
		"rush": [EntrySequence.Phase.RUSH, 0.25],
		"impact_freeze": [EntrySequence.Phase.IMPACT, 0.03],
		"impact": [EntrySequence.Phase.IMPACT, 0.15],
	}


## Plays the sequence up to `phase` and `seconds` in, debris and all.
func _at_phase(entry: EntryLevel, phase: EntrySequence.Phase, seconds: float) -> void:
	while entry.sequence.phase != phase:
		entry.sequence.advance(entry.sequence.length(entry.sequence.phase))
		if entry.sequence.phase == EntrySequence.Phase.IMPACT:
			entry.overlay().burst()
	entry.sequence.advance(seconds)
	entry.backdrop().sync(0.0)
	entry.overlay().debris.step(maxf(seconds - entry.def.freeze_seconds, 0.0))
	entry.set_process(false)
	entry.overlay().queue_redraw()
	for layer: Node2D in [entry.hull(), entry.blur(), entry.burner()]:
		layer.call("sync", 0.0)


## An entry with its physics stopped once `prepare` has set it up.
func _entry(prepare: Callable) -> EntryLevel:
	var entry: EntryLevel = ENTRY.instantiate()
	var hulk := HulkDef.new()
	hulk.name = "Ninth Lantern"
	hulk.difficulty = DifficultyDef.of_danger(65)
	hulk.biomes = PackedStringArray(["industrial", "science", "flesh"])
	hulk.picture_roll = 0.3
	hulk.prize = "specimen_vault"
	hulk.infestation = "swarmers"
	hulk.level_seed = 11
	entry.hulk = hulk
	entry.ready.connect(
		func() -> void:
			entry.set_physics_process(false)
			prepare.call(entry),
	)
	return entry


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
	get_tree().paused = false
