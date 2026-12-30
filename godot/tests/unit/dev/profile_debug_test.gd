extends GdUnitTestSuite
## Debug profile controls (F9): presets, quest steps, items and snapshots.

const QUEST_ID := "recover_flight_recorder"

var _catalog: ItemCatalog
var _root: String


func before_test() -> void:
	_catalog = GameData.catalog()
	_root = SaveScratch.make()


func after_test() -> void:
	SaveScratch.remove(_root)


func _profile() -> Profile:
	return Profile.new_game(2, PackedStringArray([QUEST_ID]), 1)


func test_debug_every_preset_names_real_items_guns_and_quest_states() -> void:
	var quests: Array = GameData.level_content().quests.keys()
	for quest: SideQuestDef in GameData.progression().side_quests:
		quests.append(quest.id)
	assert_int(GameData.dev_profiles().size()).is_greater(0)
	for preset: DevProfileDef in GameData.dev_profiles():
		for item_id: String in preset.items:
			assert_object(_catalog.item(item_id)).override_failure_message(item_id).is_not_null()
		if not preset.gun.is_empty():
			assert_bool(Armory.is_gun(preset.gun, _catalog)).is_true()
		for quest_id: String in preset.quests:
			assert_bool(quests.has(quest_id)).override_failure_message(quest_id).is_true()
			assert_array(ProfileDebug.QUEST_ORDER).contains([preset.quests[quest_id]])


## BENCH START: the fabricator has just opened, and its rack is still empty.
func test_debug_bench_start_can_use_the_bench_at_once() -> void:
	var progression: ProgressionContent = GameData.progression()
	var nodes := PackedStringArray()
	for tree: TreeDef in progression.trees:
		for node: UpgradeNode in tree.nodes:
			nodes.append(node.id)
	for preset: DevProfileDef in GameData.dev_profiles():
		for id: String in preset.upgrades:
			assert_bool(nodes.has(id)).override_failure_message(id).is_true()
		if preset.id != "bench_start":
			continue
		var profile: Profile = _profile()
		ProfileDebug.apply_preset(profile, preset, _catalog, progression)
		assert_bool(BenchRules.is_open(profile, progression)).is_true()
		assert_int(profile.ritual_level).is_equal(_catalog.gear.fabricator_from_level)
		assert_int(Wardrobe.worn_count(profile.rack)).is_equal(0)
		assert_bool(GearTune.can_reroll(profile, profile.gear[0], 1, _catalog)).is_true()


func test_debug_preset_replaces_the_profile_and_keeps_the_slot() -> void:
	var profile: Profile = _profile()
	ProfileDebug.add_item(profile, "smg", 1, _catalog)
	var preset := DevProfileDef.new()
	preset.bits = 700
	preset.gun = "rifle"
	preset.items = { "gyro_core": 2 }
	preset.quests = { QUEST_ID: "done" }
	ProfileDebug.apply_preset(profile, preset, _catalog)
	assert_int(profile.slot).is_equal(2)
	assert_int(profile.bit_pool.bits).is_equal(700)
	assert_str(profile.guns[0].item_id).is_equal("rifle")
	assert_int(profile.stash.count_of("smg")).is_equal(0)
	assert_int(profile.stash.count_of("gyro_core")).is_equal(2)
	assert_str(profile.quests[QUEST_ID]).is_equal("done")


func test_debug_added_items_each_get_their_own_uid() -> void:
	var profile: Profile = _profile()
	ProfileDebug.add_kind(profile, "weapon", 2, _catalog)
	var seen: Dictionary[int, bool] = { }
	for slot: PodSlot in profile.stash.slots:
		seen[slot.uid] = true
	assert_int(seen.size()).is_equal(profile.stash.used())


func test_debug_quest_steps_through_every_state_and_round() -> void:
	var profile: Profile = _profile()
	var quest: QuestDef = GameData.level_content().quests[QUEST_ID]
	assert_str(ProfileDebug.step_quest(profile, quest)).is_equal("active")
	assert_str(ProfileDebug.step_quest(profile, quest)).is_equal("done")
	assert_str(ProfileDebug.step_quest(profile, quest)).is_equal("available")


func test_debug_snapshot_round_trips_into_the_current_slot() -> void:
	var profile: Profile = _profile()
	profile.bit_pool.bits = 321
	var path: String = _root.path_join("state.json")
	assert_bool(ProfileDebug.save_state(profile, path)).is_true()
	var back: Profile = ProfileDebug.load_state(path, 3, _catalog)
	assert_int(back.bit_pool.bits).is_equal(321)
	assert_int(back.slot).is_equal(3)


func test_debug_snapshot_missing_loads_nothing() -> void:
	assert_object(ProfileDebug.load_state(_root.path_join("none.json"), 1, _catalog)).is_null()


## Draft 88: BENCH has every bay filled, and you wear a copy of each.
func test_debug_rack_preset_fills_every_bay() -> void:
	var profile := Profile.new()
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.id == "bench":
			ProfileDebug.apply_preset(profile, preset, _catalog)
	assert_int(Wardrobe.worn_count(profile.rack)).is_equal(GearRules.WORN_SLOTS)
	assert_int(Fabricator.missing(profile).size()).is_equal(0)
	profile.gear = Profile.bare()
	assert_int(Fabricator.missing(profile).size()).is_equal(GearRules.WORN_SLOTS)


func test_debug_build_presets_wear_real_lines_at_the_top_grade() -> void:
	var builds: int = 0
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.gear_lines.is_empty():
			continue
		builds += 1 if preset.id.begins_with("build_") else 0
		var profile := Profile.new()
		ProfileDebug.apply_preset(profile, preset, _catalog)
		for piece: PodSlot in profile.gear:
			assert_int(piece.buffs.size()).is_equal(3)
			for line: int in 3:
				assert_bool(_catalog.gear.buffs.has(piece.buffs[line])).is_true()
				assert_int(piece.grade_of(line)).is_equal(GearRules.GRADES - 1)
	assert_int(builds).is_equal(GearRules.BUILDS.size())
