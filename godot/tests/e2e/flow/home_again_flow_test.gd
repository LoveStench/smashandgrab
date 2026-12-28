extends GdUnitTestSuite
## HOME AGAIN through Main (Draft 67): it opens after a run, hands in and sells
## without leaving, and its way out goes straight to the cannon.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const QUEST_ID := "recover_flight_recorder"

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _main: Main
var _root: String
var _store: SaveStore


func before_test() -> void:
	_cues.clear()
	Session.reset()
	Session.offer_seed = 4242
	_root = SaveScratch.make()
	_store = SaveStore.new(_root, GameData.catalog())
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	get_tree().paused = false
	Session.reset()
	SaveScratch.remove(_root)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


func _raid(invulnerable: bool) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.generated = true
	level.place_sleepers = false
	level.invulnerable = invulnerable
	level.write_run_log = false
	return level


## In a raid with a rifle, or the freebie kit.
func _launch(armed: bool, lives: bool) -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	profile.quests[QUEST_ID] = QuestRules.ACTIVE
	if armed:
		profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	Session.use_profile(profile)
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_main.make_raid = _raid.bind(lives)
	_runner = scene_runner(_main)
	await _ticks(2)
	await TestCannon.fire(_runner, _main.mothership_screen())


func _extract() -> HomeAgain:
	TestRaids.leave(_main.raid())
	await _ticks(70)
	await _press("interact")
	_main.pod_screen().try_launch()
	await _ticks(2)
	return _main.mothership_screen().home_again()


func _die() -> HomeAgain:
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	return _main.mothership_screen().home_again()


func test_home_again_opens_after_an_extraction() -> void:
	await _launch(true, true)
	_main.raid().loot.haul.add_bits(300)
	var home: HomeAgain = await _extract()
	assert_int(_main.mothership_screen().place).is_equal(MothershipScreen.Place.HOME)
	assert_bool(home.report.extracted).is_true()
	assert_int(home.report.bits).is_equal(300)
	assert_bool(home.freebie_button().visible).is_false()


func test_home_again_hands_in_then_offers_the_next_work() -> void:
	await _launch(true, true)
	_main.raid().loot.haul.add_item("flight_recorder", 1)
	var home: HomeAgain = await _extract()
	assert_int(home.rows()[0].kind).is_equal(HomeTodo.Kind.HAND_IN)
	home.row_button(0).pressed.emit()
	assert_array(_cues).contains([&"quest_complete"])
	assert_str(_store.load_profile(1).quests[QUEST_ID]).is_equal(QuestRules.DONE)
	assert_int(home.rows()[0].kind).is_equal(HomeTodo.Kind.TAKE)
	home.row_button(0).pressed.emit()
	assert_array(_cues).contains([&"quest_accept"])
	assert_bool(home.row_button(0).disabled).is_true()


## Two presses from one raid to the cannon of the next.
func test_home_again_enter_goes_to_the_cannon_facing_the_same_hulk() -> void:
	await _launch(true, true)
	var flown: String = Session.hulk.name
	await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	await _press("ui_accept")
	assert_object(screen.cannon()).is_not_null()
	assert_str(screen.hulk().name).is_equal(flown)


func test_home_again_after_a_death_names_what_was_lost() -> void:
	await _launch(true, false)
	var home: HomeAgain = await _die()
	assert_bool(home.report.extracted).is_false()
	assert_str(home.report.foot()).contains("Rifle")
	assert_bool(home.again_button().disabled).is_true()
	assert_bool(home.freebie_button().visible).is_true()


## No gun left: Enter takes the freebie kit.
func test_home_again_after_a_death_enter_takes_the_freebie() -> void:
	await _launch(true, false)
	await _die()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	await _press("ui_accept")
	assert_bool(screen.loadout.freebie).is_true()
	assert_object(screen.cannon()).is_not_null()


func test_home_again_esc_goes_to_load_up_and_does_not_come_back() -> void:
	await _launch(false, true)
	await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	await _press("ui_cancel")
	assert_int(screen.place).is_equal(MothershipScreen.Place.LOAD_UP)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
