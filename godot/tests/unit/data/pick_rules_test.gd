extends GdUnitTestSuite


func _data() -> Dictionary:
	return GameData.load_checked("picks.json", PickRules.SCHEMA).duplicate(true)


func _problems(data: Dictionary) -> String:
	return "\n".join(PickRules.cross_check(data))


func test_pick_rules_shipped_file_is_clean() -> void:
	assert_str(_problems(_data())).is_empty()


func test_pick_rules_every_known_pick_is_there_with_its_own_icon() -> void:
	var icons: Array[int] = []
	for id: String in PickDef.KNOWN:
		var pick: PickDef = GameData.picks().pick(id)
		assert_object(pick).is_not_null()
		assert_bool(icons.has(pick.icon)).is_false()
		icons.append(pick.icon)
	var strip: Texture2D = PickView.TEXTURE
	assert_int(strip.get_width()).is_equal(PickView.FRAME * icons.size())


func test_pick_rules_unknown_pick_is_reported() -> void:
	var data: Dictionary = _data()
	data["picks"]["ghost"] = data["picks"]["hot_heels"]
	assert_str(_problems(data)).contains("nothing that makes it work")


func test_pick_rules_long_text_is_reported() -> void:
	var data: Dictionary = _data()
	data["picks"]["hot_heels"]["text"] = "THIS IS FAR TOO LONG TO READ IN A FIGHT"
	assert_str(_problems(data)).contains("text is longer")
