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
	assert_str(FirstRun.next(profile, _def, "launch", _always).id).is_equal("best")
	FirstRun.see(profile, "best")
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


func test_umbra_away_has_no_paper_on_the_board() -> void:
	var profile: Profile = _profile(false)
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


func _recorder(state: String) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray(["recover_flight_recorder"]), 7)
	FirstRun.begin(profile, true)
	profile.extracted = 1
	profile.quests["recover_flight_recorder"] = state
	return profile


func test_recorder_bounty_waits_on_an_easy_hulk() -> void:
	var hulk: HulkDef = _offer(_recorder(QuestRules.ACTIVE))[HulkOffer.EASY_AT]
	assert_str(hulk.difficulty.id).is_equal("easy")
	assert_bool(hulk.has_biome(HulkOffer.EASY_BIOME)).is_true()
	assert_str(hulk.prize + hulk.infestation).is_empty()


func test_recorder_handed_in_ends_the_easy_hulk() -> void:
	var content: LevelContent = Session.level_content()
	assert_bool(HulkOffer.has_easy(content, _recorder(QuestRules.ACTIVE))).is_true()
	assert_bool(HulkOffer.has_easy(content, _recorder(QuestRules.DONE))).is_false()


func test_recorder_hulk_never_replaces_one_a_ritual_called() -> void:
	var profile: Profile = _recorder(QuestRules.ACTIVE)
	profile.summons[HulkOffer.EASY_AT - 1] = HulkSummon.make(
		5,
		"hard",
		PackedStringArray(["flesh"]),
		"",
	)
	assert_str(_offer(profile)[HulkOffer.EASY_AT].difficulty.id).is_equal("hard")


func test_recorder_hulk_without_the_lessons_is_not_easy() -> void:
	var profile: Profile = _recorder(QuestRules.ACTIVE)
	FirstRun.skip(profile)
	assert_bool(HulkOffer.has_easy(Session.level_content(), profile)).is_false()


func test_mask_keeps_its_line_on_the_screen() -> void:
	var screen := Vector2(GameScreen.SOURCE_SIZE)
	var hole: Rect2 = LessonMask.hole_for(Rect2(846, 0, 200, 600), screen)
	var line: Rect2 = hole.grow(LessonMask.EDGE + LessonMask.BREATH)
	assert_bool(Rect2(Vector2.ZERO, screen).encloses(line)).is_true()


func test_mask_box_moves_off_the_lit_part() -> void:
	var lesson: LessonDef = _def.lesson("meet")
	var area := Rect2(lesson.at, Vector2(140, 100))
	var place: Vector2 = LessonMask.clear_place(lesson, area)
	assert_bool(Rect2(place, LessonMask.BOX).intersects(area)).is_false()


func test_mask_box_stays_where_nothing_is_in_its_way() -> void:
	var lesson: LessonDef = _def.lesson("meet")
	assert_vector(LessonMask.clear_place(lesson, Rect2(900, 20, 20, 20))).is_equal(lesson.at)


func test_mask_with_nothing_lit_is_a_talk() -> void:
	var talk: LessonMask = auto_free(LessonMask.make(_def.lesson("welcome"), Rect2()))
	var lit: LessonMask = auto_free(LessonMask.make(_def.lesson("meet"), Rect2(5, 5, 50, 50)))
	assert_array([talk.is_talk(), lit.is_talk()]).is_equal([true, false])


func test_faces_show_the_whole_head_in_two_parts_that_meet() -> void:
	for npc: String in CrewFaces.ORDER:
		var inside: Rect2 = CrewFaces.head_inside(npc, LessonMask.BOX.y)
		var above: Rect2 = CrewFaces.head_above(npc, LessonMask.BOX.y)
		assert_float(above.end.y).is_equal(inside.position.y)
		assert_bool(CrewFaces.portrait(npc).encloses(inside)).is_true()


## Playtest 2026-12-30: a new shelf names one thing to buy.
func test_new_upgrade_needs_a_job_done() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	assert_object(FirstRun.new_upgrade(profile, Session.progression())).is_null()


func test_new_upgrade_is_from_the_newest_shelf_and_the_cheapest() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	profile.quests["lee_spare_parts"] = QuestRules.DONE
	var found: UpgradeNode = FirstRun.new_upgrade(profile, Session.progression())
	assert_int(found.tier).is_equal(2)
	for node: UpgradeNode in Session.progression().tree_of("chief_engineer_lee").nodes:
		if node.tier == 2:
			assert_int(found.bits).is_less_equal(node.bits)


func test_new_upgrade_prefers_one_you_can_pay_for() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	profile.quests["lee_spare_parts"] = QuestRules.DONE
	profile.bit_pool.bits = 100000
	var dearest: UpgradeNode = null
	for node: UpgradeNode in Session.progression().tree_of("chief_engineer_lee").nodes:
		if node.tier == 2 and (dearest == null or node.bits > dearest.bits):
			dearest = node
	for part: String in dearest.parts:
		ProfileDebug.add_item(profile, part, int(dearest.parts[part]), GameData.catalog())
	assert_str(FirstRun.new_upgrade(profile, Session.progression()).id).is_equal(dearest.id)


func test_hint_is_never_a_lesson_and_waits_for_the_one_before() -> void:
	var profile: Profile = _profile()
	assert_object(FirstRun.hint(profile, _def, "deck", _always)).is_null()
	for lesson: LessonDef in _def.lessons:
		if not lesson.hint:
			FirstRun.see(profile, lesson.id)
	assert_object(FirstRun.next(profile, _def, "deck", _always)).is_null()
	assert_bool(FirstRun.hint(profile, _def, "deck", _always).hint).is_true()


func test_hint_lessons_off_gives_none() -> void:
	var profile: Profile = _profile(false)
	FirstRun.see(profile, "board")
	assert_object(FirstRun.hint(profile, _def, "deck", _always)).is_null()
