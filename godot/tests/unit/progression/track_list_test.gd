extends GdUnitTestSuite
## Tracking as many things as you like (Draft 70).

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func _knowing(items: Dictionary = { }) -> Profile:
	var profile: Profile = TestProgress.profile(0, items)
	profile.unlocks["learned:shotgun_blueprint"] = 1
	return profile


func _list(profile: Profile) -> TrackList:
	return TrackList.of(profile, _catalog, _content)


func _thing(title: String, parts: Dictionary) -> Tracking:
	var made := Tracking.new()
	made.title = title
	made.parts = parts
	return made


func _pair() -> TrackList:
	var list := TrackList.new()
	list.add(_thing("One", { "scrap_plating": 4 }))
	list.add(_thing("Two", { "scrap_plating": 5, "servo_motor": 1 }))
	return list


func test_track_list_adds_the_parts_up() -> void:
	assert_int(_pair().parts["scrap_plating"]).is_equal(9)
	assert_int(_pair().parts["servo_motor"]).is_equal(1)


func test_track_list_nothing_tracked_is_empty() -> void:
	assert_bool(_list(TestProgress.profile()).is_empty()).is_true()


func test_track_list_leaves_out_what_is_not_to_be_had() -> void:
	var profile: Profile = _knowing()
	profile.tracked = ["shotgun", "no_such_thing", _content.trees[0].nodes[0].id]
	profile.unlocks[_content.trees[0].nodes[0].id] = 1
	assert_int(_list(profile).things.size()).is_equal(1)


func test_track_list_short_counts_home_and_you() -> void:
	var stash: Stash = TestProgress.profile(0, { "scrap_plating": 3 }).stash
	assert_dict(_pair().short_of(stash, { "servo_motor": 1 })).is_equal({ "scrap_plating": 6 })


func test_track_list_pickup_names_the_one_thing_or_just_tracked() -> void:
	assert_str(_pair().pickup_words("servo_motor", 1)).is_equal("1 of 1 for Two")
	assert_str(_pair().pickup_words("scrap_plating", 2)).is_equal("2 of 9 tracked")
	assert_str(_pair().pickup_words("scrap_plating", 99)).is_equal("9 of 9 tracked")
	assert_str(_pair().pickup_words("smg", 1)).is_empty()


func test_track_list_closest_puts_the_nearest_done_first() -> void:
	var node: UpgradeNode = _content.trees[0].nodes[0]
	var profile: Profile = _knowing(_catalog.item("shotgun").recipe)
	profile.tracked = [node.id, "shotgun"]
	assert_str(_list(profile).closest(profile)[0].id).is_equal("shotgun")


## Owner, 2026-12-28: quests are followed by themselves and are not picked.
func test_track_list_followed_adds_every_quest_taken() -> void:
	var profile: Profile = _knowing()
	profile.tracked = ["shotgun"]
	var side: SideQuestDef = SideQuestRules.current(profile, _content, _content.trees[0].npc)
	SideQuestRules.accept(profile, side)
	var none: Dictionary[String, QuestDef] = { }
	assert_int(_list(profile).things.size()).is_equal(1)
	assert_int(TrackList.followed(profile, _catalog, _content, none).things.size()).is_equal(2)


func test_track_list_leaves_out_a_quest_tracked_in_an_old_save() -> void:
	var profile: Profile = _knowing()
	var side: SideQuestDef = SideQuestRules.current(profile, _content, _content.trees[0].npc)
	SideQuestRules.accept(profile, side)
	profile.tracked = [side.id]
	assert_bool(_list(profile).is_empty()).is_true()
