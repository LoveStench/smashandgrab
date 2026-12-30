extends GdUnitTestSuite
## Developer keys and panels are not in a release build.


func after_test() -> void:
	DevTools.on = OS.is_debug_build()


func test_dev_tools_follow_the_build() -> void:
	assert_bool(DevTools.on).is_equal(OS.is_debug_build())


func test_tuning_panel_key_only_works_with_dev_tools() -> void:
	var panel: TuningPanel = auto_free(preload("res://scenes/ui/tuning_panel.tscn").instantiate())
	add_child(panel)
	var before: bool = panel.visible
	DevTools.on = false
	panel._input(_key("debug_tuning"))
	assert_bool(panel.visible).is_equal(before)
	DevTools.on = true
	panel._input(_key("debug_tuning"))
	assert_bool(panel.visible).is_equal(not before)
	panel.toggle()


func test_profile_panel_fits_the_screen() -> void:
	var panel: ProfileDebugPanel = auto_free(ProfileDebugPanel.new())
	panel.setup(Session.profile, GameData.catalog(), Session.level_content().quests)
	add_child(panel)
	panel.open("")
	for frame: int in 3:
		await get_tree().process_frame
	var box: PanelContainer = panel.find_children("*", "PanelContainer", true, false)[0]
	assert_float(box.get_rect().end.y).is_less_equal(float(GameScreen.SOURCE_SIZE.y))


func test_profile_panel_key_only_works_with_dev_tools() -> void:
	var panel: ProfileDebugPanel = auto_free(ProfileDebugPanel.new())
	panel.setup(Session.profile, GameData.catalog(), Session.level_content().quests)
	add_child(panel)
	var before: bool = panel.visible
	DevTools.on = false
	panel._input(_key("debug_profile"))
	assert_bool(panel.visible).is_equal(before)
	DevTools.on = true
	panel._input(_key("debug_profile"))
	assert_bool(panel.visible).is_equal(not before)


func _key(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
