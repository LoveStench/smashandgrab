extends GdUnitTestSuite
## Saves PNGs of the entry (Stage 6) to out/screenshots/: each step of the
## launch-to-raid sequence at 1080p and 1440p (flash, flight, the shmup mid
## fight with buffs held, a defence pulse, the insertion warning, the hull
## rush, the impact), the entry's pause menu, and the raid's insertion intro
## (the wreck and the fade). Each state is set up with the entry's physics
## stopped, so the picture holds still. Needs a real renderer.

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
			await _capture(SIZES[label], _entry(states[state]), path)
			assert_bool(FileAccess.file_exists(path)).is_true()


func test_entry_raid_insertion_screenshot_saved() -> void:
	var level: RaidLevel = LEVEL.instantiate()
	level.place_sleepers = false
	level.write_run_log = false
	level.insertion = true
	level.ready.connect(
		func() -> void:
			level.set_physics_process(false)
			level.intro.advance(0.45),
	)
	var path: String = _out("entry_raid_insertion_1080p.png")
	await _capture(SIZES["1080p"], level, path)
	assert_bool(FileAccess.file_exists(path)).is_true()


## State name -> a prepare callable taking the EntryLevel.
func _states() -> Dictionary:
	return {
		"flash": _at_phase.bind(EntrySequence.Phase.FLASH, 0.12),
		"flight": _at_phase.bind(EntrySequence.Phase.FLIGHT, 1.2),
		"shmup": _mid_fight,
		"pulse": _pulse,
		"warning": _at_phase.bind(EntrySequence.Phase.WARNING, 0.6),
		"rush": _at_phase.bind(EntrySequence.Phase.RUSH, 0.8),
		"impact": _at_phase.bind(EntrySequence.Phase.IMPACT, 0.1),
		"pause": _paused,
	}


func _at_phase(entry: EntryLevel, phase: EntrySequence.Phase, seconds: float) -> void:
	entry.sequence.phase = phase
	entry.sequence.time_in = seconds
	if phase >= EntrySequence.Phase.WARNING:
		entry.run.stop()


## Nineteen seconds of fighting (the brood-mother arriving), the spread
## held, two buffs and one pulse spent.
func _mid_fight(entry: EntryLevel) -> void:
	entry.sequence.phase = EntrySequence.Phase.SHMUP
	entry.run.ship.pulses = 99
	for k: int in 19 * 60:
		var weave := Vector2(sin(k * 0.03), 0.0)
		entry.run.step(TICK, weave, true, false)
	entry.run.ship.pulses = 2
	entry.run.ship.guard = 0.0
	entry.run.buffs.clear()
	entry.run.buffs.add("damage_up")
	entry.run.buffs.add("magnet_up")
	entry.run.buffs.add("damage_up")


func _pulse(entry: EntryLevel) -> void:
	_mid_fight(entry)
	entry.view().rings.append(Vector3(entry.run.ship.position.x, entry.run.ship.position.y, 0.12))
	entry.run.ship.pulses = 1


func _paused(entry: EntryLevel) -> void:
	_mid_fight(entry)
	# The pause stops the entry's own sync, so draw the fight once first.
	entry.view().sync(0.0)
	entry.hud().sync(0.0)
	entry.open_pause_menu()


## An entry with its physics stopped once `prepare` has set it up.
func _entry(prepare: Callable) -> EntryLevel:
	var entry: EntryLevel = ENTRY.instantiate()
	var hulk := HulkDef.new()
	hulk.name = "Ninth Lantern"
	hulk.base_threat = 65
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
