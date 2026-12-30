extends GdUnitTestSuite
## The settings file and its levels (Draft 67).

var _root: String
var _path: String


func before_test() -> void:
	_root = SaveScratch.make()
	_path = _root.path_join("settings.cfg")


func after_test() -> void:
	SaveScratch.remove(_root)


func test_settings_level_steps_by_ten_and_stays_in_range() -> void:
	var values := GameSettings.new()
	values.set_level("music", 44)
	assert_int(values.levels["music"]).is_equal(40)
	values.set_level("music", -20)
	assert_int(values.levels["music"]).is_equal(0)
	values.set_level("music", 500)
	assert_int(values.levels["music"]).is_equal(100)


func test_settings_survive_the_file() -> void:
	var values := GameSettings.new()
	values.set_level("shake", 30)
	values.full_screen = true
	values.full_flashes = false
	values.binds.bind("stim", "K%d" % KEY_H)
	assert_int(values.save_to(_path)).is_equal(OK)
	var back := GameSettings.new()
	back.load_from(_path)
	assert_int(back.levels["shake"]).is_equal(30)
	assert_array([back.full_screen, back.full_flashes]).is_equal([true, false])
	assert_dict(back.binds.codes).is_equal(values.binds.codes)


func test_settings_missing_file_is_how_the_game_ships() -> void:
	var values := GameSettings.new()
	values.set_level("music", 10)
	values.load_from(_root.path_join("none.cfg"))
	assert_int(values.levels["music"]).is_equal(100)
	assert_float(values.flash()).is_equal(1.0)


func test_settings_damaged_values_fall_back() -> void:
	var file := ConfigFile.new()
	file.set_value("levels", "music", "loud")
	file.set_value("keys", "stim", 7)
	file.save(_path)
	var values := GameSettings.new()
	values.load_from(_path)
	assert_int(values.levels["music"]).is_equal(100)
	assert_str(values.binds.codes["stim"]).is_equal(KeyBinds.new().codes["stim"])


func test_settings_reduced_flashes_are_dimmer_but_there() -> void:
	var values := GameSettings.new()
	values.full_flashes = false
	assert_float(values.flash()).is_between(0.01, 0.99)


func test_settings_map_view_is_remembered() -> void:
	var values := GameSettings.new()
	assert_int(values.map_view).is_equal(Minimap.View.CORNER)
	values.map_view = Minimap.View.OVER
	values.save_to(_path)
	var back := GameSettings.new()
	back.load_from(_path)
	assert_int(back.map_view).is_equal(Minimap.View.OVER)


func test_settings_bad_map_view_falls_back() -> void:
	var file := ConfigFile.new()
	file.set_value("picture", "map_view", "big")
	file.save(_path)
	var values := GameSettings.new()
	values.load_from(_path)
	assert_int(values.map_view).is_equal(0)
