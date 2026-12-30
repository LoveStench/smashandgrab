extends GdUnitTestSuite
## Draft 88 through Main: TUNE and FABRICATOR on the bench, from the BENCH debug
## profile (a full set in the fabricator, copies of it worn).

const MAIN := preload("res://scenes/main/main.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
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
	Session.reset()
	SaveScratch.remove(_root)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _profile() -> Profile:
	var profile: Profile = TestProgress.profile()
	for preset: DevProfileDef in GameData.dev_profiles():
		if preset.id == "bench":
			ProfileDebug.apply_preset(profile, preset, GameData.catalog(), Session.progression())
	return profile


func _start(profile: Profile) -> MothershipScreen:
	Session.use_profile(profile)
	var main: Main = auto_free(MAIN.instantiate())
	main.start_at_title = false
	main.play_entry = false
	main.write_run_log = false
	main.store = _store
	_runner = scene_runner(main)
	for i: int in 2:
		await get_tree().physics_frame
	var screen: MothershipScreen = main.mothership_screen()
	screen.go("bench")
	screen.bench().tune.settle_ms = 0
	return screen


func _disk() -> Profile:
	return _store.load_profile(1)


func test_reroll_pays_then_keeps_or_takes() -> void:
	var screen: MothershipScreen = await _start(_profile())
	var bits: int = screen.profile.bit_pool.bits
	screen.bench().open_tab(BenchRoom.TUNE)
	var tune: TunePage = screen.bench().tune
	var before: String = tune.piece().buffs[1]
	var grade: int = tune.piece().grade_of(1)
	tune.act_button().pressed.emit()
	assert_object(tune.offered).is_not_null()
	assert_int(_disk().bit_pool.bits).is_less(bits)
	tune.keep_button().pressed.emit()
	assert_str(tune.piece().buffs[1]).is_equal(before)
	tune.act_button().pressed.emit()
	var made: GearTune.Line = tune.offered
	tune.act_button().pressed.emit()
	assert_str(_disk().gear[0].buffs[1]).is_equal(made.stat)
	assert_int(_disk().gear[0].grade_of(1)).is_greater_equal(grade)
	assert_array(_cues).contains([&"gear_reroll"])


func test_double_click_on_reroll_does_not_answer() -> void:
	var screen: MothershipScreen = await _start(_profile())
	screen.bench().open_tab(BenchRoom.TUNE)
	var tune: TunePage = screen.bench().tune
	tune.settle_ms = 60000
	tune.act_button().pressed.emit()
	tune.act_button().pressed.emit()
	assert_object(tune.offered).is_not_null()


func test_inherit_asks_first_then_uses_the_piece_up() -> void:
	var screen: MothershipScreen = await _start(_profile())
	screen.bench().open_tab(BenchRoom.TUNE)
	var tune: TunePage = screen.bench().tune
	tune.pick_line(2)
	assert_bool(tune.act_button().disabled).is_true()
	var donor: PodSlot
	for piece: PodSlot in screen.profile.stash.slots:
		if piece.item_id == "gauntlets_epic":
			donor = piece
	tune.pick_piece(donor.uid)
	tune.act_button().pressed.emit()
	assert_bool(screen.is_modal_open()).is_true()
	await get_tree().process_frame
	var yes := tune.confirm_box().find_child("Yes", true, false) as Button
	var view := Rect2(Vector2.ZERO, Vector2(GameScreen.SOURCE_SIZE))
	assert_bool(view.encloses(yes.get_global_rect())).is_true()
	tune.confirm()
	assert_int(screen.profile.stash.count_of("gauntlets_epic")).is_equal(1)
	tune.confirm_box().confirmed.emit()
	assert_bool(screen.is_modal_open()).is_false()
	assert_int(_disk().stash.count_of("gauntlets_epic")).is_equal(0)
	assert_str(_disk().gear[0].buffs[2]).is_equal(donor.buffs[0])
	assert_array(_cues).contains([&"gear_inherit"])


func test_rebuild_after_a_death_puts_the_set_back_on() -> void:
	var profile: Profile = _profile()
	profile.gear = Profile.bare()
	var screen: MothershipScreen = await _start(profile)
	screen.bench().open_tab(BenchRoom.RACK)
	var rack: RackPage = screen.bench().rack
	assert_int(rack.bay).is_equal(RackPage.SET)
	assert_str(rack.act_button().text).is_equal("REBUILD 8")
	rack.act_button().pressed.emit()
	assert_int(Wardrobe.worn_count(_disk().gear)).is_equal(8)
	assert_str(rack.act_button().text).is_equal("NOTHING LOST")
	assert_array(_cues).contains([&"gear_copy"])


func test_bay_takes_a_piece_out_and_another_in() -> void:
	var screen: MothershipScreen = await _start(_profile())
	screen.bench().open_tab(BenchRoom.RACK)
	var rack: RackPage = screen.bench().rack
	rack.pick(0)
	rack.out_button().pressed.emit()
	assert_object(_disk().rack[0]).is_null()
	assert_int(rack.cards().size()).is_greater(1)
	var uid: int = rack.cards()[0].uid
	rack.slot_in(uid)
	assert_int(_disk().rack[0].uid).is_equal(uid)


func test_fabricator_is_shut_before_its_ritual_level() -> void:
	var profile: Profile = _profile()
	profile.ritual_level = 0
	var screen: MothershipScreen = await _start(profile)
	screen.bench().tab_button(BenchRoom.RACK).pressed.emit()
	assert_str(screen.bench().tab).is_equal(BenchRoom.CRAFT)
	assert_array(_cues).contains([&"kit_deny"])


func test_inherited_line_of_a_used_up_piece_cannot_be_picked() -> void:
	var profile: Profile = _profile()
	var donor: PodSlot = profile.rack[3].copy()
	donor.uid = profile.take_uid()
	profile.stash.slots.append(donor)
	var screen: MothershipScreen = await _start(profile)
	screen.bench().open_tab(BenchRoom.TUNE)
	var tune: TunePage = screen.bench().tune
	tune.pick_line(2)
	tune.pick_piece(donor.uid)
	assert_bool(tune.donor_line_button(1).disabled).is_false()
	assert_bool(tune.donor_line_button(2).disabled).is_true()
