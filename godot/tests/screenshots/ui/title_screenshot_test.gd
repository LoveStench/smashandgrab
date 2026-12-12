extends GdUnitTestSuite
## Saves PNGs of the title screen (Stage 5 step 4) to out/screenshots/: three
## slot states (saved with a lost run, empty, damaged), a newer-build slot,
## the delete and new-game confirms, and the "Last run lost" notice, at
## 1080p and 1440p. Needs a real renderer.

const MAIN := preload("res://scenes/main/main.tscn")
const TITLE := preload("res://scenes/ui/title_screen.tscn")
const SIZES := { "1080p": Vector2i(1920, 1080), "1440p": Vector2i(2560, 1440) }

var _root: String
var _store: SaveStore


func before() -> void:
	ScreenshotWindow.raise()


func after() -> void:
	ScreenshotWindow.release()
	Session.reset()


func before_test() -> void:
	_root = SaveScratch.make()
	_store = SaveStore.new(_root, GameData.catalog())


func after_test() -> void:
	SaveScratch.remove(_root)


## Slot 1 saved (a rifle, a full-ish stash, its last run lost), slot 2
## empty, slot 3 damaged or (`newer`) from a newer build.
func _fill(newer: bool) -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	profile.bit_pool.bits = 1240
	var kept: Array[PodSlot] = []
	for k: int in 34:
		kept.append(PodSlot.make(profile.take_uid(), "scrap_plating", 5))
	profile.stash.store(kept)
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.runs = 12
	profile.extracted = 9
	profile.run_in_progress = true
	profile.run_guns = PackedStringArray(["smg"])
	_store.write(profile)
	var data: Dictionary = SaveCodec.encode(profile)
	data["saved_at"] = "2026-12-11T20:14:00"
	_write_raw(1, JSON.stringify(data))
	if newer:
		data["version"] = SaveCodec.VERSION + 1
		_write_raw(3, JSON.stringify(data))
	else:
		_write_raw(3, "not a save")


func _write_raw(slot: int, text: String) -> void:
	var handle: FileAccess = FileAccess.open(_store.path(slot), FileAccess.WRITE)
	handle.store_string(text)
	handle.close()


## The title over its own audio pool; `prepare` runs once it is ready.
func _title(prepare: Callable) -> Node:
	var title: TitleScreen = TITLE.instantiate()
	title.store = _store
	title.catalog = GameData.catalog()
	title.now = "2026-12-11T21:00:00"
	title.ready.connect(
		func() -> void:
			prepare.call(title),
	)
	return title


func test_title_screenshots_saved() -> void:
	var states: Dictionary = {
		"slots": func(_t: TitleScreen) -> void:
			pass,
		"delete": func(t: TitleScreen) -> void:
			t.press(0, 1),
		"new_here": func(t: TitleScreen) -> void:
			t.press(2, 0),
		"lost": func(t: TitleScreen) -> void:
			t.press(0, 0),
	}
	for label: String in SIZES:
		for state: String in states:
			_fill(false)
			var path: String = _out("title_%s_%s.png" % [state, label])
			await _capture(SIZES[label], _title(states[state]), path)
			assert_bool(FileAccess.file_exists(path)).is_true()


func test_title_newer_build_screenshot_saved() -> void:
	_fill(true)
	var path: String = _out("title_newer_1080p.png")
	await _capture(
		SIZES["1080p"],
		_title(
			func(_t: TitleScreen) -> void:
				pass,
		),
		path,
	)
	assert_bool(FileAccess.file_exists(path)).is_true()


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


func test_licences_screenshots_saved() -> void:
	for label: String in SIZES:
		var path: String = _out("licences_%s.png" % label)
		var screen: LicencesScreen = load("res://scenes/ui/licences_screen.tscn").instantiate()
		screen.ready.connect(
			func() -> void:
				screen.open(GameData.licences()),
		)
		await _capture(SIZES[label], screen, path)
		assert_bool(FileAccess.file_exists(path)).is_true()
