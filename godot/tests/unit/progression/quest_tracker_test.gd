extends GdUnitTestSuite

var _catalog: ItemCatalog = GameData.catalog()
var _run: RunFacts


func before_test() -> void:
	_run = RunFacts.new()
	_run.biomes = PackedStringArray(["flesh"])
	_run.difficulties = PackedStringArray(["easy", "medium", "hard"])
	_run.gun_tier = Rarity.EPIC
	_run.pod_slots = 16


func _tracker(profile: Profile, quest: SideQuestDef) -> QuestTracker:
	profile.quests[quest.id] = QuestRules.ACTIVE
	return QuestTracker.new(profile, [quest], _run)


func _kills(tracker: QuestTracker, count: int) -> void:
	for k: int in count:
		tracker.on_kill("brute", 50.0, "shotgun", false)


func test_tracker_kill_counts_only_when_every_condition_holds() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{
			"kind": "kill",
			"count": 9,
			"enemy": "brute",
			"weapon": "shotgun",
			"biome": "flesh",
			"min_difficulty": "hard",
			"min_threat": 40,
			"horde": true,
		}
	)
	var tracker: QuestTracker = _tracker(TestProgress.profile(), quest)
	tracker.on_kill("brute", 40.0, "shotgun", true)
	tracker.on_kill("swarmer", 40.0, "shotgun", true)
	tracker.on_kill("brute", 39.0, "shotgun", true)
	tracker.on_kill("brute", 40.0, "", true)
	tracker.on_kill("brute", 40.0, "shotgun", false)
	assert_int(tracker.progress_of(quest)).is_equal(1)


func test_tracker_wrong_biome_or_difficulty_never_counts() -> void:
	for rules: Dictionary in [{ "biome": "science" }, { "min_difficulty": "extreme" }]:
		rules.merge({ "kind": "kill", "count": 9 })
		var quest: SideQuestDef = TestProgress.quest(rules)
		var tracker: QuestTracker = _tracker(TestProgress.profile(), quest)
		_kills(tracker, 3)
		assert_int(tracker.progress_of(quest)).is_equal(0)


func test_tracker_kills_survive_a_death() -> void:
	var quest: SideQuestDef = TestProgress.quest({ "kind": "kill", "count": 9 })
	var profile: Profile = TestProgress.profile()
	var tracker: QuestTracker = _tracker(profile, quest)
	_kills(tracker, 4)
	tracker.finish(profile, false)
	assert_int(SideQuestRules.progress(profile, quest)).is_equal(4)


func test_tracker_without_dying_is_lost_from_the_launch_write_on() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{ "kind": "kill", "count": 9, "without_dying": true }
	)
	var profile: Profile = TestProgress.profile()
	profile.quest_progress[quest.id] = 5
	var tracker: QuestTracker = _tracker(profile, quest)
	assert_int(SideQuestRules.progress(profile, quest)).is_equal(0)
	_kills(tracker, 2)
	assert_array(Array(tracker.summary(false))).is_empty()
	tracker.finish(profile, true)
	assert_int(SideQuestRules.progress(profile, quest)).is_equal(7)
	tracker.finish(profile, false)
	assert_int(SideQuestRules.progress(profile, quest)).is_equal(0)


func test_tracker_one_run_does_not_carry_over() -> void:
	var quest: SideQuestDef = TestProgress.quest({ "kind": "kill", "count": 9, "one_run": true })
	var profile: Profile = TestProgress.profile()
	var tracker: QuestTracker = _tracker(profile, quest)
	_kills(tracker, 8)
	tracker.finish(profile, true)
	assert_int(SideQuestRules.progress(profile, quest)).is_equal(0)


func test_tracker_met_objective_is_kept_and_reported_once() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{ "kind": "kill", "count": 3, "one_run": true, "without_dying": true }
	)
	var profile: Profile = TestProgress.profile()
	var tracker: QuestTracker = _tracker(profile, quest)
	_kills(tracker, 5)
	assert_int(tracker.reached.size()).is_equal(1)
	tracker.finish(profile, false)
	assert_bool(SideQuestRules.is_ready(profile, quest)).is_true()
	# A later run leaves it alone.
	QuestTracker.new(profile, [quest], _run).finish(profile, false)
	assert_bool(SideQuestRules.is_ready(profile, quest)).is_true()


func test_tracker_extract_checks_air_loot_threat_pod_and_gun() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{
			"kind": "extract",
			"count": 9,
			"min_oxygen": 60,
			"min_loot": 1500,
			"min_threat": 60,
			"min_pod_slots": 16,
			"min_gun_rarity": "epic",
		}
	)
	var tracker: QuestTracker = _tracker(TestProgress.profile(), quest)
	tracker.on_extract(60.0, 60.0, 1500)
	tracker.on_extract(59.0, 60.0, 1500)
	tracker.on_extract(60.0, 59.0, 1500)
	tracker.on_extract(60.0, 60.0, 1499)
	assert_int(tracker.progress_of(quest)).is_equal(1)
	_run.gun_tier = Rarity.RARE
	tracker.on_extract(60.0, 60.0, 1500)
	assert_int(tracker.progress_of(quest)).is_equal(1)


func test_tracker_brings_count_whole_stacks_of_the_right_item() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{ "kind": "bring", "count": 10, "item": "tissue_sample" }
	)
	var tracker: QuestTracker = _tracker(TestProgress.profile(), quest)
	var kept: Array[PodSlot] = [
		PodSlot.make(1, "tissue_sample", 6),
		PodSlot.make(2, "scrap_plating", 6),
	]
	tracker.on_brought_home(kept, _catalog)
	assert_int(tracker.progress_of(quest)).is_equal(6)


func test_tracker_blueprint_quest_brings_learned_blueprints_back() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{ "kind": "bring", "count": 1, "item_kind": "blueprint" }
	)
	var tracker: QuestTracker = _tracker(TestProgress.profile(), quest)
	var loot := RaidLoot.new(_catalog, GameData.loot_rules(), 1)
	loot.exclude_learned(PackedStringArray(["rpg_blueprint"]))
	assert_bool(loot.roller.excluded.has("rpg_blueprint")).is_true()
	loot.allow_wanted(tracker)
	assert_bool(loot.roller.excluded.has("rpg_blueprint")).is_false()


func test_run_facts_of_kit_and_hulk() -> void:
	var content: LevelContent = GameData.level_content()
	var hard: DifficultyDef = content.difficulties.filter(
		func(def: DifficultyDef) -> bool:
			return def.id == "hard",
	)[0]
	var hulk: HulkDef = HulkDef.make("H", PackedStringArray(["flesh"]), Vector2i(4, 4), hard, 1)
	var kit := RunKit.new()
	kit.weapon_ids[0] = "smg"
	var facts: RunFacts = RunFacts.of(hulk, content.difficulties, kit, _catalog, 12)
	assert_bool(facts.difficulties.has("easy") and facts.difficulties.has("hard")).is_true()
	assert_bool(facts.difficulties.has("extreme")).is_false()
	assert_int(facts.gun_tier).is_equal(_catalog.item("smg").tier)


## Draft 67: the receipt's lines.
func test_tracker_moved_names_only_what_this_run_moved() -> void:
	var quest: SideQuestDef = TestProgress.quest({ "kind": "kill", "count": 9 })
	var profile: Profile = TestProgress.profile()
	profile.quest_progress[quest.id] = 3
	var tracker: QuestTracker = _tracker(profile, quest)
	assert_array(tracker.moved(true)).is_empty()
	_kills(tracker, 4)
	assert_array(tracker.moved(true)).is_equal([PackedStringArray([quest.name, "+4"])])


func test_tracker_moved_leaves_out_what_a_death_undoes() -> void:
	var quest: SideQuestDef = TestProgress.quest(
		{ "kind": "kill", "count": 9, "without_dying": true }
	)
	var tracker: QuestTracker = _tracker(TestProgress.profile(), quest)
	_kills(tracker, 4)
	assert_array(tracker.moved(false)).is_empty()
	assert_int(tracker.moved(true).size()).is_equal(1)
