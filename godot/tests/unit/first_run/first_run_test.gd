extends GdUnitTestSuite
## The first run's rules (Draft 94): which lesson is next, the grey gear, the easy
## hulk, the first sale and upgrade, and Mother Umbra coming aboard.

const PART := "rust_finger"

var _catalog: ItemCatalog = GameData.catalog()
var _def: FirstRunDef = GameData.first_run()
var _always: Callable = func(_when: String) -> bool:
	return true


func after_test() -> void:
	Session.reset()


func _profile(lessons: bool = true) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	FirstRun.begin(profile, lessons)
	return profile


func _node() -> UpgradeNode:
	for tree: TreeDef in GameData.progression().trees:
		for node: UpgradeNode in tree.nodes:
			if node.id == _def.upgrade:
				return node
	return null


func test_first_run_data_names_a_real_upgrade() -> void:
	assert_object(_node()).is_not_null()


func test_next_gives_the_first_lesson_of_the_place() -> void:
	assert_str(FirstRun.next(_profile(), _def, "launch", _always).id).is_equal("wear")


func test_next_seen_lesson_never_shows_again() -> void:
	var profile: Profile = _profile()
	FirstRun.see(profile, "wear")
	assert_str(FirstRun.next(profile, _def, "launch", _always).id).is_equal("go")


func test_next_waits_for_the_lesson_before() -> void:
	assert_object(FirstRun.next(_profile(), _def, "shop", _always)).is_null()


func test_next_waits_until_it_fits() -> void:
	var never: Callable = func(_when: String) -> bool:
		return false
	assert_object(FirstRun.next(_profile(), _def, "deck", never)).is_null()


func test_next_lessons_off_gives_none() -> void:
	assert_object(FirstRun.next(_profile(false), _def, "deck", _always)).is_null()


func test_skip_ends_the_lessons_and_the_easy_hulk() -> void:
	var profile: Profile = _profile()
	FirstRun.skip(profile)
	assert_bool(FirstRun.holds_easy(profile)).is_false()
	assert_object(FirstRun.next(profile, _def, "deck", _always)).is_null()


func test_outfit_gives_the_whole_kit_once() -> void:
	var profile: Profile = _profile()
	assert_bool(FirstRun.outfit(profile, _def, _catalog)).is_true()
	assert_bool(FirstRun.outfit(profile, _def, _catalog)).is_false()
	assert_int(profile.stash.used()).is_equal(_def.kit.size())


func test_dress_puts_all_of_it_on() -> void:
	var profile: Profile = _profile()
	FirstRun.outfit(profile, _def, _catalog)
	assert_bool(FirstRun.dress(profile, _def, _catalog)).is_true()
	assert_str(profile.guns[0].item_id).is_equal(_def.kit[0])
	assert_object(profile.guns[1]).is_not_null()
	assert_int(profile.stash.used()).is_equal(0)


func test_start_again_after_a_death_wears_new_gear() -> void:
	var profile: Profile = _profile()
	profile.died = 1
	assert_bool(FirstRun.start_again(profile, _def, _catalog)).is_true()
	assert_object(profile.guns[0]).is_not_null()
	assert_str(FirstRun.next(profile, _def, "launch", _always).id).is_equal("go")


func test_start_again_after_an_extraction_gives_nothing() -> void:
	var profile: Profile = _profile()
	profile.died = 1
	profile.extracted = 1
	assert_bool(FirstRun.start_again(profile, _def, _catalog)).is_false()


func test_to_sell_leaves_what_the_upgrade_takes() -> void:
	var profile: Profile = _profile()
	for id: String in _node().parts:
		ProfileDebug.add_item(profile, id, int(_node().parts[id]), _catalog)
	assert_object(FirstRun.to_sell(profile, _node(), _catalog)).is_null()
	ProfileDebug.add_item(profile, "smg", 1, _catalog)
	assert_str(FirstRun.to_sell(profile, _node(), _catalog).item_id).is_equal("smg")


func test_to_sell_never_a_monster_part() -> void:
	var profile: Profile = _profile()
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	assert_object(FirstRun.to_sell(profile, _node(), _catalog)).is_null()


func test_make_up_makes_the_upgrade_affordable() -> void:
	var profile: Profile = _profile()
	assert_bool(FirstRun.make_up(profile, _node(), _catalog)).is_true()
	assert_int(profile.bit_pool.bits).is_equal(_node().bits)
	assert_bool(profile.stash.has_all(_node().parts)).is_true()


func test_make_up_owned_upgrade_gives_nothing() -> void:
	var profile: Profile = _profile()
	profile.unlocks[_node().id] = 1
	assert_bool(FirstRun.make_up(profile, _node(), _catalog)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(0)


func test_easy_hulk_stays_the_same_when_the_clock_moves() -> void:
	var profile: Profile = _profile()
	var seen: Array[int] = []
	for window: int in [4, 5, 90]:
		profile.offer_window = window
		var hulk: HulkDef = _offer(profile)[HulkOffer.EASY_AT]
		assert_str(hulk.difficulty.id).is_equal("easy")
		assert_str(hulk.prize + hulk.infestation).is_empty()
		seen.append(hulk.level_seed)
	assert_array(seen).is_equal([seen[0], seen[0], seen[0]])


func test_easy_hulk_is_gone_after_the_first_extraction() -> void:
	var profile: Profile = _profile()
	var before: int = _offer(profile)[HulkOffer.EASY_AT].level_seed
	profile.extracted = 1
	assert_int(_offer(profile)[HulkOffer.EASY_AT].level_seed).is_not_equal(before)


func _offer(profile: Profile) -> Array[HulkDef]:
	return HulkOffer.roll(Session.level_content(), GameData.offer(), GameData.rituals(), profile)


func test_umbra_comes_with_the_first_monster_part() -> void:
	var profile: Profile = _profile()
	assert_bool(Arrivals.settle(profile, _catalog)).is_false()
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	assert_bool(Arrivals.settle(profile, _catalog)).is_true()
	assert_bool(profile.umbra_here).is_true()
	assert_bool(Arrivals.settle(profile, _catalog)).is_false()


func test_umbra_away_has_no_paper_on_the_board() -> void:
	var profile: Profile = _profile()
	var quests: Dictionary[String, QuestDef] = Session.level_content().quests
	var news := DeckNews.new(profile, _catalog, GameData.progression(), quests)
	assert_array(news.givers()).not_contains([RitualDef.KEEPER])
	profile.umbra_here = true
	assert_array(news.givers()).contains([RitualDef.KEEPER])


func test_codec_first_run_survives_a_save() -> void:
	var profile: Profile = _profile()
	FirstRun.see(profile, "meet")
	var back: Profile = SaveCodec.new(_catalog).decode(SaveCodec.encode(profile))
	assert_array(back.lessons).is_equal(["meet"])
	assert_array([back.lessons_on, back.umbra_here]).is_equal([true, false])


func test_codec_older_save_has_no_first_run() -> void:
	var data: Dictionary = SaveCodec.encode(_profile())
	data.erase("first_run")
	data["version"] = 7
	var back: Profile = SaveCodec.new(_catalog).decode(data)
	assert_array([back.lessons_on, back.umbra_here]).is_equal([false, true])


func _lint(change: Callable) -> PackedStringArray:
	var data: Dictionary = {
		"kit": ["smg"],
		"last_of_the_first": "a",
		"lessons": [
			{
				"id": "a",
				"where": "deck",
				"when": "new",
				"who": "bob",
				"words": "Hi.",
				"at": [0, 0],
			},
		],
	}
	change.call(data)
	return FirstRunDef.cross_check(data, ["bob"], ["smg"])


func test_lint_good_lessons_are_clean() -> void:
	var none: Callable = func(_data: Dictionary) -> void:
		pass
	assert_array(Array(_lint(none))).is_empty()


func test_lint_catches_an_unknown_speaker_and_a_long_line() -> void:
	var worse: Callable = func(data: Dictionary) -> void:
		data["lessons"][0]["who"] = "nobody"
		data["lessons"][0]["words"] = "x".repeat(LessonDef.MOST_LETTERS + 1)
	assert_int(_lint(worse).size()).is_equal(2)


func test_lint_catches_a_lesson_after_one_that_is_not_there() -> void:
	var worse: Callable = func(data: Dictionary) -> void:
		data["lessons"][0]["after"] = "b"
	assert_int(_lint(worse).size()).is_equal(1)
