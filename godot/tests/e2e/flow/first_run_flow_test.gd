extends GdUnitTestSuite
## The first run and the mess hall through Main (Draft 94): the lit button does the
## step, nothing else can be pressed, a death starts it again, and the talk at a
## hand-in.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const LEE := "chief_engineer_lee"
const PART := "rust_finger"
const ROOM: Array[String] = [
	"####################",
	"#..................#",
	"#..P......N........#",
	"#..................#",
	"#................O.#",
	"####################",
]

## The same with a wall between you and the nest.
const WALLED: Array[String] = [
	"####################",
	"#.....#............#",
	"#..P..#...N........#",
	"#.....#............#",
	"#.....#..........O.#",
	"####################",
]
const CRATE: Array[String] = [
	"####################",
	"#..................#",
	"#..P..C............#",
	"#..................#",
	"#................O.#",
	"####################",
]

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _main: Main
var _root: String
## The nest in ROOM is there only with this on.
var _has_nest: bool = false
var _rows: Array[String] = ROOM


func before_test() -> void:
	_cues.clear()
	_has_nest = false
	_rows = ROOM
	Session.reset()
	Session.offer_seed = 4242
	_root = SaveScratch.make()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	get_tree().paused = false
	Session.reset()
	SaveScratch.remove(_root)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _raid() -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.rows_override = PackedStringArray(_rows)
	level.place_sleepers = _has_nest
	level.write_run_log = false
	return level


func _start(profile: Profile) -> MothershipScreen:
	Session.use_profile(profile)
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = SaveStore.new(_root, GameData.catalog())
	_main.make_raid = _raid
	_runner = scene_runner(_main)
	await _frames(3)
	return _main.mothership_screen()


func _new_merc() -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray(["recover_flight_recorder"]), 7)
	FirstRun.begin(profile, true)
	return profile


## Shows the lesson for here and now, and says which it is.
func _lesson(screen: MothershipScreen) -> String:
	screen.guide().look()
	var mask: LessonMask = screen.guide().mask()
	return mask.lesson_def().id if mask != null else ""


func test_first_run_goes_from_the_deck_to_the_cannon() -> void:
	var screen: MothershipScreen = await _start(_new_merc())
	TestCannon.quick(screen)
	for id: String in ["welcome", "rich", "job", "odds"]:
		assert_str(_lesson(screen)).is_equal(id)
		assert_bool(screen.guide().mask().is_talk()).is_true()
		screen.guide().mask().press()
		assert_str(screen.room).is_equal(MothershipScreen.DECK)
	assert_str(_lesson(screen)).is_equal("meet")
	assert_array(_cues).contains([&"lesson"])
	screen.guide().mask().press()
	assert_str(_lesson(screen)).is_equal("wear")
	assert_bool(screen.guide().mask().needs_double).is_true()
	screen.guide().mask().press()
	assert_str(Session.profile.guns[0].item_id).is_equal("smg")
	assert_int(Wardrobe.worn_count(Session.profile.gear)).is_equal(0)
	assert_str(_lesson(screen)).is_equal("best")
	screen.guide().mask().press()
	assert_int(Wardrobe.worn_count(Session.profile.gear)).is_equal(4)
	assert_array(_cues).contains([&"equip"])
	assert_bool(screen.loadout.freebie).is_false()
	assert_str(_lesson(screen)).is_equal("go")
	screen.guide().mask().press()
	assert_object(screen.cannon()).is_not_null()
	assert_int(screen.cannon().only).is_equal(HulkOffer.EASY_AT)
	assert_str((screen.cannon().get_node("Hint") as Label).text).not_contains("another")


func test_first_run_keys_do_nothing_else() -> void:
	var screen: MothershipScreen = await _start(_new_merc())
	_lesson(screen)
	_runner.simulate_key_pressed(KEY_2)
	await _frames(2)
	assert_str(screen.room).is_equal(MothershipScreen.DECK)


func test_first_run_skip_ends_it_and_saves() -> void:
	var screen: MothershipScreen = await _start(_new_merc())
	_lesson(screen)
	screen.guide().ask_skip()
	assert_bool(screen.guide().skip_box().visible).is_true()
	screen.guide().skip()
	assert_str(_lesson(screen)).is_empty()
	assert_bool(_main.store.load_profile(1).lessons_on).is_false()


func test_first_run_after_a_death_gives_the_gear_again() -> void:
	var profile: Profile = _new_merc()
	for id: String in ["meet", "wear", "go", "fire"]:
		FirstRun.see(profile, id)
	profile.died = 1
	var screen: MothershipScreen = await _start(profile)
	assert_str(_lesson(screen)).is_equal("again")
	assert_object(profile.guns[0]).is_not_null()


func test_first_run_home_sells_then_buys_the_upgrade() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 1
	ProfileDebug.add_item(profile, "smg", 1, GameData.catalog())
	var screen: MothershipScreen = await _start(profile)
	var seen := PackedStringArray()
	for k: int in 9:
		seen.append(_lesson(screen))
		if screen.guide().mask() != null:
			screen.guide().mask().press()
	assert_array(Array(seen)).is_equal(
		[
			"loop",
			"sell_tab",
			"sell_pick",
			"sell_go",
			"to_upgrades",
			"cartridge",
			"upgrade",
			"to_hall",
			"board",
		]
	)
	assert_bool(profile.unlocks.has(GameData.first_run().upgrade)).is_true()
	assert_bool(screen.quests().board().visible).is_true()


## Playtest 2026-12-30: you pick the cartridge yourself; nothing is picked before.
func test_first_run_upgrade_has_you_pick_the_cartridge() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 1
	FirstRun.see(profile, "loop")
	var screen: MothershipScreen = await _start(profile)
	screen.go("upgrades")
	assert_str(_lesson(screen)).is_equal("cartridge")
	assert_object(screen.upgrade_room().shown()).is_null()
	assert_bool(screen.upgrade_room().buy_button().visible).is_false()
	screen.guide().mask().press()
	assert_str(screen.upgrade_room().shown().id).is_equal(GameData.first_run().upgrade)
	assert_str(_lesson(screen)).is_equal("upgrade")


## A merc with Lee's first job done, sent to the console with `bits`.
func _at_the_new_shelf(bits: int) -> MothershipScreen:
	var profile: Profile = _new_merc()
	profile.extracted = 2
	profile.quests["lee_spare_parts"] = QuestRules.DONE
	profile.unlocks[GameData.first_run().upgrade] = 1
	profile.bit_pool.bits = bits
	for id: String in ["loop", "cartridge", "upgrade", "to_hall", "board", "better"]:
		FirstRun.see(profile, id)
	var tree: TreeDef = Session.progression().tree_of(LEE)
	if bits > 0:
		for node: UpgradeNode in tree.nodes:
			if node.tier == 2:
				for part: String in node.parts:
					ProfileDebug.add_item(profile, part, int(node.parts[part]), GameData.catalog())
	var screen: MothershipScreen = await _start(profile)
	screen.go("upgrades")
	return screen


func test_first_run_new_shelf_shows_what_to_buy() -> void:
	var screen: MothershipScreen = await _at_the_new_shelf(100000)
	assert_str(_lesson(screen)).is_equal("better_cart")
	screen.guide().mask().press()
	var picked: UpgradeNode = screen.upgrade_room().shown()
	assert_int(picked.tier).is_equal(2)
	assert_str(_lesson(screen)).is_equal("better_buy")
	screen.guide().mask().press()
	assert_bool(Session.profile.unlocks.has(picked.id)).is_true()
	assert_str(_lesson(screen)).is_not_equal("better_track")


func test_first_run_new_shelf_too_dear_is_tracked() -> void:
	var screen: MothershipScreen = await _at_the_new_shelf(0)
	assert_str(_lesson(screen)).is_equal("better_cart")
	screen.guide().mask().press()
	var picked: UpgradeNode = screen.upgrade_room().shown()
	assert_str(_lesson(screen)).is_equal("better_track")
	screen.guide().mask().press()
	assert_array(Session.profile.tracked).contains([picked.id])
	assert_str(_lesson(screen)).is_not_equal("better_buy")


func test_umbra_comes_and_calls_you_to_the_mess_hall() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 1
	profile.crew.assign(["bay_boss_gideon", "the_good_doctor", LEE])
	profile.quests["recover_flight_recorder"] = QuestRules.DONE
	profile.quests["doctor_fresh_samples"] = QuestRules.DONE
	for id: String in ["loop", "board", "lee"]:
		FirstRun.see(profile, id)
	ProfileDebug.add_item(profile, PART, 1, GameData.catalog())
	var screen: MothershipScreen = await _start(profile)
	assert_str(_lesson(screen)).is_equal("umbra")
	screen.guide().mask().press()
	assert_str(screen.room).is_equal("quests")
	assert_bool(screen.quests().seat(RitualDef.KEEPER).visible).is_true()


func test_first_homecoming_has_one_paper_on_the_board() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 1
	var screen: MothershipScreen = await _start(profile)
	screen.go("quests")
	assert_int(screen.quests().notices().size()).is_equal(1)
	assert_bool(screen.quests().seat(DeckNews.STORY_GIVER).visible).is_true()
	assert_bool(screen.quests().seat(LEE).visible).is_false()


## Mabel's first bounty from the deck to the hand-in, by the lit buttons alone.
func test_mabel_teaches_the_bench_in_one_visit() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 1
	profile.crew_home = 1
	profile.crew.assign(["bay_boss_gideon", DeckNews.SMITH])
	profile.quests["recover_flight_recorder"] = QuestRules.ACTIVE
	for id: String in ["loop", "board", "to_hall"]:
		FirstRun.see(profile, id)
	var screen: MothershipScreen = await _start(profile)
	assert_str(_lesson(screen)).is_equal("mabel")
	screen.guide().mask().press()
	screen.quests().open_board()
	screen.quests().button_of(DeckNews.SMITH).pressed.emit()
	for id: String in ["bench", "learn", "make", "show"]:
		assert_str(_lesson(screen)).is_equal(id)
		screen.guide().mask().press()
	assert_array(_cues).contains([&"blueprint_learn", &"craft_done"])
	TestMess.hand_in(screen, DeckNews.SMITH)
	assert_str(profile.quests["mabel_first_piece"]).is_equal(QuestRules.DONE)


func test_raid_nest_step_pauses_once() -> void:
	_has_nest = true
	var screen: MothershipScreen = await _start(_new_merc())
	screen.guide().set_process(false)
	await TestCannon.fire(_runner, screen)
	var level: RaidLevel = _main.raid()
	level.lessons.step(10.0)
	assert_str(level.lessons.mask().lesson_def().id).is_equal("nest")
	assert_bool(get_tree().paused).is_true()
	level.lessons.mask().press()
	assert_bool(get_tree().paused).is_false()
	assert_bool(FirstRun.has_seen(Session.profile, "nest")).is_true()


func test_raid_pause_menu_skips_the_lessons() -> void:
	var screen: MothershipScreen = await _start(_new_merc())
	screen.guide().set_process(false)
	await TestCannon.fire(_runner, screen)
	var menu: PauseMenu = _main.raid().open_pause_menu()
	assert_str(menu.button_text(3)).contains("SKIP")
	menu.skip_lessons()
	assert_bool(Session.profile.lessons_on).is_false()

# --- The mess hall ---


func test_mess_hall_idle_crew_say_one_line() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	screen.go("quests")
	assert_array(_cues).contains([&"mess_murmur"])
	screen.quests().seat(LEE).pressed.emit()
	assert_str(screen.quests().talk().words()).is_equal(GameData.npc(LEE).line_idle)
	await _frames(10)
	assert_array(_cues).contains([&"talk_line"])
	screen.quests().talk().go_button().pressed.emit()
	assert_bool(screen.quests().talk().is_open()).is_false()


func test_mess_hall_paper_that_is_done_sends_you_to_its_giver() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	screen.go("quests")
	screen.quests().open_board()
	screen.quests().button_of(LEE).pressed.emit()
	Session.profile.quest_progress["lee_spare_parts"] = 4
	screen.quests().refresh()
	assert_bool(screen.quests().is_waiting(LEE)).is_true()
	screen.quests().button_of(LEE).pressed.emit()
	assert_bool(screen.quests().board().visible).is_false()
	assert_str(screen.quests().talk().npc).is_equal(LEE)
	assert_str(Session.profile.quests["lee_spare_parts"]).is_equal(QuestRules.ACTIVE)


func test_mess_hall_esc_leaves_the_talk_without_handing_in() -> void:
	var profile: Profile = TestProgress.profile()
	profile.quests["lee_spare_parts"] = QuestRules.ACTIVE
	profile.quest_progress["lee_spare_parts"] = 4
	var screen: MothershipScreen = await _start(profile)
	screen.go("quests")
	screen.quests().talk_to(LEE)
	_runner.simulate_action_pressed("ui_cancel")
	await _frames(2)
	assert_bool(screen.quests().talk().is_open()).is_false()
	assert_str(screen.room).is_equal("quests")
	assert_str(profile.quests["lee_spare_parts"]).is_equal(QuestRules.ACTIVE)


func test_mess_hall_without_umbra_has_no_seat_for_her() -> void:
	var profile: Profile = TestProgress.profile()
	profile.umbra_here = false
	var screen: MothershipScreen = await _start(profile)
	screen.go("quests")
	assert_bool(screen.quests().seat(RitualDef.KEEPER).visible).is_false()


## From the board to the cannon with nothing left to find (Draft 101).
func test_first_bounty_is_guided_to_the_cannon() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 1
	profile.crew.assign([DeckNews.STORY_GIVER])
	profile.crew_home = 1
	for id: String in ["loop", "to_hall"]:
		FirstRun.see(profile, id)
	var screen: MothershipScreen = await _start(profile)
	TestCannon.quick(screen)
	ProfileDebug.add_item(profile, "smg", 1, GameData.catalog())
	BestGear.put_on(profile, GameData.catalog(), Upgrades.new())
	screen.go("quests")
	for id: String in ["board", "take", "to_launch", "launch_again"]:
		assert_str(_lesson(screen)).is_equal(id)
		screen.guide().mask().press()
	assert_str(profile.quests["recover_flight_recorder"]).is_equal(QuestRules.ACTIVE)
	assert_object(screen.cannon()).is_not_null()
	assert_int(screen.cannon().only).is_equal(-1)


func test_recorder_home_is_guided_to_gideon() -> void:
	var profile: Profile = _new_merc()
	profile.extracted = 2
	profile.crew.assign([DeckNews.STORY_GIVER])
	profile.crew_home = 2
	profile.quests["recover_flight_recorder"] = QuestRules.ACTIVE
	for id: String in ["loop", "to_hall", "board", "take", "to_launch"]:
		FirstRun.see(profile, id)
	ProfileDebug.add_item(profile, "flight_recorder", 1, GameData.catalog())
	var screen: MothershipScreen = await _start(profile)
	for id: String in ["recorder", "hand_in"]:
		assert_str(_lesson(screen)).is_equal(id)
		screen.guide().mask().press()
	assert_bool(screen.quests().talk().is_open()).is_true()


func test_raid_nest_behind_a_wall_says_nothing() -> void:
	_has_nest = true
	_rows = WALLED
	var screen: MothershipScreen = await _start(_new_merc())
	screen.guide().set_process(false)
	await TestCannon.fire(_runner, screen)
	var level: RaidLevel = _main.raid()
	level.lessons.step(10.0)
	assert_object(level.lessons.mask()).is_null()


func test_raid_crate_step_comes_before_you_break_one() -> void:
	_rows = CRATE
	var screen: MothershipScreen = await _start(_new_merc())
	screen.guide().set_process(false)
	await TestCannon.fire(_runner, screen)
	var level: RaidLevel = _main.raid()
	level.lessons.step(10.0)
	assert_str(level.lessons.mask().lesson_def().id).is_equal("pick_ups")
	assert_bool(level.containers.is_broken(0)).is_false()


func test_raid_crate_broken_first_ends_that_step() -> void:
	_rows = CRATE
	var screen: MothershipScreen = await _start(_new_merc())
	screen.guide().set_process(false)
	await TestCannon.fire(_runner, screen)
	var level: RaidLevel = _main.raid()
	level.lessons.crate_broken()
	level.lessons.step(10.0)
	assert_object(level.lessons.mask()).is_null()
	assert_bool(FirstRun.has_seen(Session.profile, "pick_ups")).is_true()


func test_raid_meter_box_holds_the_words_and_stays_on_screen() -> void:
	var screen: MothershipScreen = await _start(_new_merc())
	screen.guide().set_process(false)
	await TestCannon.fire(_runner, screen)
	var level: RaidLevel = _main.raid()
	level.lessons.rank_reached()
	level.lessons.step(10.0)
	var lit: Rect2 = level.lessons.mask().lit
	assert_bool(lit.has_point(Vector2(860, 125))).is_true()
	assert_bool(lit.has_point(Vector2(920, 455))).is_true()
	assert_float(lit.end.x).is_less(960.0)

# --- Never left without a next step (Draft 105) ---


## Home twice, Gideon's job done, the Doctor's bounty in `state`.
func _with_the_doctor(state: String) -> MothershipScreen:
	var profile: Profile = _new_merc()
	profile.extracted = 2
	profile.crew_home = 2
	profile.crew.assign([DeckNews.STORY_GIVER, "the_good_doctor"])
	profile.quests["recover_flight_recorder"] = QuestRules.DONE
	if not state.is_empty():
		profile.quests["doctor_fresh_samples"] = state
	for id: String in ["loop", "to_hall", "board", "take", "to_launch", "recorder", "hand_in"]:
		FirstRun.see(profile, id)
	return await _start(profile)


func test_doctor_bounty_taken_sends_you_to_the_launch_bay() -> void:
	var screen: MothershipScreen = await _with_the_doctor("")
	for id: String in ["doctor", "doctor_board", "doctor_paper"]:
		assert_str(_lesson(screen)).is_equal(id)
		screen.guide().mask().press()
	assert_bool(screen.quests().board().is_just_taken("the_good_doctor")).is_true()
	assert_str(_lesson(screen)).is_equal("doctor_go")
	screen.guide().mask().press()
	assert_str(screen.room).is_equal("launch")


## The samples were in the stash all along: it is done as you take it.
func test_doctor_bounty_you_can_do_at_once_is_handed_in() -> void:
	var screen: MothershipScreen = await _with_the_doctor("")
	ProfileDebug.add_item(Session.profile, "tissue_sample", 10, GameData.catalog())
	for id: String in ["doctor", "doctor_board", "doctor_paper", "doctor_have"]:
		assert_str(_lesson(screen)).is_equal(id)
		screen.guide().mask().press()
	assert_bool(screen.quests().talk().is_open()).is_true()


func test_doctor_bounty_done_calls_you_from_the_deck() -> void:
	var screen: MothershipScreen = await _with_the_doctor(QuestRules.ACTIVE)
	Session.profile.quest_progress["doctor_fresh_samples"] = 10
	for id: String in ["doctor_home", "doctor_done"]:
		assert_str(_lesson(screen)).is_equal(id)
		screen.guide().mask().press()
	assert_bool(screen.quests().talk().is_open()).is_true()


func test_deck_with_a_job_under_way_hints_at_the_launch_bay() -> void:
	var screen: MothershipScreen = await _with_the_doctor(QuestRules.ACTIVE)
	assert_str(_lesson(screen)).is_empty()
	assert_str(screen.guide().hint_mask().lesson_def().id).is_equal("out_job")
	screen.deck().spot("shop").pressed.emit()
	assert_str(screen.room).is_equal("shop")
	screen.guide().look()
	assert_object(screen.guide().hint_mask()).is_null()


func test_board_with_nothing_to_take_says_what_brings_the_next() -> void:
	var screen: MothershipScreen = await _with_the_doctor("")
	screen.go("quests")
	assert_array(screen.quests().board().next_note()).is_empty()
	Session.profile.quests["doctor_fresh_samples"] = QuestRules.ACTIVE
	screen.quests().refresh()
	var note: Array = screen.quests().board().next_note()
	assert_array(note).is_equal(BountyBoard.NEXT[Arrivals.Wait.RUN])

# --- Reminders and the bounties you have (Draft 106) ---


func test_deck_reminds_you_of_the_ship_before_the_launch_bay() -> void:
	var screen: MothershipScreen = await _with_the_doctor(QuestRules.ACTIVE)
	Session.profile.quests["recover_flight_recorder"] = QuestRules.AVAILABLE
	Session.profile.tended.clear()
	screen.guide().look()
	assert_str(screen.guide().hint_mask().lesson_def().id).is_equal("see_board")
	screen.go("quests")
	screen.guide().look()
	assert_str(_lesson(screen)).is_empty() # Gideon's paper is still up: no "off you go".
	screen.show_room(MothershipScreen.DECK)
	screen.guide().look()
	assert_str(screen.guide().hint_mask().lesson_def().id).is_equal("out_job")


func test_deck_lists_the_bounties_you_took() -> void:
	var screen: MothershipScreen = await _with_the_doctor(QuestRules.ACTIVE)
	Session.profile.quest_progress["doctor_fresh_samples"] = 6
	screen.refresh()
	assert_array(screen.deck().bounties().words()).is_equal(["Fresh samples 6/10"])
	screen.deck().bounties().button().pressed.emit()
	assert_bool(screen.quests().board().visible).is_true()


func test_deck_with_no_bounty_shows_no_list() -> void:
	var screen: MothershipScreen = await _start(_new_merc())
	assert_bool(screen.deck().bounties().button().visible).is_false()
