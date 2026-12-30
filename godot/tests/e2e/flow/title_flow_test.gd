extends GdUnitTestSuite
## The title screen through Main (Stage 5 step 4, Draft 31): new game,
## continue, delete (with a confirm, focus on CANCEL), damaged and newer-build
## slots, "Last run lost", Esc from the mothership back to the title, and the
## full loop with saves on disk. Saves go to a scratch folder.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const NOW := "2026-12-11T21:00:00"
const CORRIDOR: Array[String] = [
	"#############################",
	"#.......#...................#",
	"#..P....D................O..#",
	"#.......D...................#",
	"#.......#...................#",
	"#############################",
]

var _runner: GdUnitSceneRunner
var _main: Main
var _root: String
var _store: SaveStore
var _cues: Array[StringName] = []


func before_test() -> void:
	Session.reset()
	_root = SaveScratch.make()
	_store = SaveStore.new(_root, GameData.catalog())
	_cues.clear()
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


func _corridor() -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.rows_override = PackedStringArray(CORRIDOR)
	level.place_sleepers = false
	level.invulnerable = true
	level.write_run_log = false
	return level


func _open() -> TitleScreen:
	_main = auto_free(MAIN.instantiate())
	_main.write_run_log = false
	# Straight into the raid: the entry has its own flow tests (Stage 6).
	_main.play_entry = false
	_main.store = _store
	_main.make_raid = _corridor
	_runner = scene_runner(_main)
	await _ticks(2)
	_main.title_screen().now = NOW
	return _main.title_screen()


func _saved(slot: int, bits: int, armed: bool = false) -> Profile:
	var profile: Profile = Profile.new_game(slot, PackedStringArray(), 1)
	profile.bit_pool.bits = bits
	if armed:
		profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	_store.write(profile)
	return profile


func _write_raw(slot: int, text: String) -> void:
	var handle: FileAccess = FileAccess.open(_store.path(slot), FileAccess.WRITE)
	handle.store_string(text)
	handle.close()


func _too_new(slot: int) -> void:
	var data: Dictionary = SaveCodec.encode(Profile.new_game(slot, PackedStringArray(), 1))
	data["version"] = SaveCodec.VERSION + 1
	_write_raw(slot, JSON.stringify(data))


func test_title_opens_first() -> void:
	var title: TitleScreen = await _open()
	assert_int(_main.flow.state).is_equal(GameFlow.State.TITLE)
	assert_object(title).is_not_null()
	assert_str(title.card(0).button_text(0)).contains("NEW GAME")


func test_title_new_game_writes_and_opens_mothership() -> void:
	var title: TitleScreen = await _open()
	title.new_game_seed = 5
	await _press("pick_slot_2")
	await _press("ui_accept")
	var disk: Profile = _store.load_profile(2)
	assert_object(disk).is_not_null()
	assert_array([disk.bit_pool.bits, disk.stash.used(), disk.runs]).is_equal([0, 0, 0])
	assert_bool(disk.quests.is_empty()).is_false()
	assert_int(Session.profile.slot).is_equal(2)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_main.mothership_screen()).is_not_null()


func test_title_first_save_starts_with_the_lessons() -> void:
	await _open()
	await _press("ui_accept")
	var disk: Profile = _store.load_profile(1)
	assert_array([disk.lessons_on, disk.umbra_here]).is_equal([true, false])
	assert_object(_main.mothership_screen().guide()).is_not_null()


func test_title_second_save_asks_and_skip_starts_without_lessons() -> void:
	_saved(1, 10)
	var title: TitleScreen = await _open()
	title.press(1, 0)
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.FIRST_RUN)
	title.dialog_pick(1)
	await _ticks(2)
	assert_bool(_store.load_profile(2).lessons_on).is_false()


func test_title_first_run_question_esc_starts_nothing() -> void:
	_saved(1, 10)
	var title: TitleScreen = await _open()
	title.press(1, 0)
	await _press("ui_cancel")
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.NONE)
	assert_int(_store.state(2)).is_equal(SaveStore.State.EMPTY)


func test_title_continue_loads_the_slot() -> void:
	_saved(3, 450, true)
	await _open()
	await _press("pick_slot_3")
	await _press("ui_accept")
	assert_int(Session.profile.slot).is_equal(3)
	assert_int(Session.bit_pool.bits).is_equal(450)
	assert_str(Session.profile.guns[0].item_id).is_equal("rifle")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_title_highlights_the_last_slot_played() -> void:
	_saved(1, 10)
	_saved(3, 30)
	# Written in the same second: make slot 1 older on disk.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_store.path(1)))
	data["saved_at"] = "2026-12-01T09:00:00"
	_write_raw(1, JSON.stringify(data))
	var title: TitleScreen = await _open()
	assert_int(title.slot_focus).is_equal(2)


func test_title_continue_after_close_shows_lost_notice_once() -> void:
	var profile: Profile = _saved(1, 10)
	profile.run_in_progress = true
	profile.run_guns = PackedStringArray(["rifle"])
	_store.write(profile)
	var title: TitleScreen = await _open()
	assert_str(title.card(0).summary.rows[0][1]).is_equal("10")
	assert_bool(title.card(0).summary.lost_run).is_true()
	await _press("ui_accept")
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.LOST)
	assert_str(title.dialog_text()).contains("Your RIFLE and your supplies are gone")
	assert_array(_cues).contains([&"run_lost"])
	var disk: Profile = _store.load_profile(1)
	assert_array([disk.died, disk.lost_at_close, disk.run_in_progress]).is_equal([1, 1, false])
	await _press("ui_accept")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	await _press("pause")
	assert_bool(_main.title_screen().card(0).summary.lost_run).is_false()


func test_title_delete_needs_confirm_and_cancel_is_default() -> void:
	_saved(1, 1240, true)
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	var title: TitleScreen = await _open()
	await _press("slot_delete")
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.DELETE)
	assert_str(title.dialog_text()).contains("1,240 bits, 0 stash slots and your RIFLE.")
	await _press("ui_accept")
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.NONE)
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()


func test_title_delete_esc_backs_out() -> void:
	_saved(1, 5)
	var title: TitleScreen = await _open()
	await _press("slot_delete")
	await _press("ui_cancel")
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.NONE)
	assert_int(_store.state(1)).is_equal(SaveStore.State.OK)


func test_title_delete_confirmed_removes_only_that_slot() -> void:
	_saved(1, 5)
	_saved(2, 6)
	var other: PackedByteArray = SaveScratch.bytes(_store.path(2))
	var title: TitleScreen = await _open()
	title.press(0, 1)
	title.dialog_pick(0)
	await _ticks(2)
	assert_int(_store.state(1)).is_equal(SaveStore.State.EMPTY)
	assert_bool(SaveScratch.bytes(_store.path(2)) == other).is_true()
	assert_str(title.card(0).button_text(0)).contains("NEW GAME")


func test_title_damaged_slot_new_game_needs_confirm() -> void:
	_write_raw(1, "not a save")
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	var title: TitleScreen = await _open()
	assert_str(title.card(0).button_text(0)).contains("NEW GAME HERE")
	title.press(0, 0)
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.NEW_HERE)
	await _press("ui_cancel")
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()
	title.press(0, 0)
	title.dialog_pick(0)
	await _ticks(2)
	assert_int(_store.state(1)).is_equal(SaveStore.State.OK)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_title_newer_build_untouched() -> void:
	_too_new(1)
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	var title: TitleScreen = await _open()
	assert_int(title.card(0).button_count()).is_equal(0)
	title.press(0, 0)
	await _press("pick_slot_1")
	await _press("ui_accept")
	await _press("slot_delete")
	assert_int(title.dialog).is_equal(TitleScreen.Dialog.NONE)
	assert_array(_cues).contains([&"kit_deny"])
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.TITLE)


func test_title_keys_move_between_slots_and_footer() -> void:
	var title: TitleScreen = await _open()
	await _press("ui_down")
	assert_int(title.slot_focus).is_equal(1)
	await _press("ui_down")
	await _press("ui_down")
	assert_int(title.slot_focus).is_equal(TitleScreen.FOOTER)
	await _press("ui_right")
	assert_int(title.button_focus).is_equal(1)
	await _press("ui_up")
	assert_int(title.slot_focus).is_equal(2)
	assert_array(_cues).contains([&"ui_select"])


func test_title_esc_on_mothership_returns_to_title() -> void:
	_saved(1, 5)
	await _open()
	await _press("ui_accept")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	await _press("pause")
	assert_int(_main.flow.state).is_equal(GameFlow.State.TITLE)
	assert_object(_main.title_screen()).is_not_null()


func test_title_licences_button_asks_for_licences() -> void:
	var title: TitleScreen = await _open()
	var asked: Array[bool] = []
	title.licences_requested.connect(
		func() -> void:
			asked.append(true),
	)
	title.press(TitleScreen.FOOTER, 1)
	assert_array(asked).is_equal([true])


## New game, launch the freebie, extract, LAUNCH, back to the title,
## continue: the SMG and the runs persist on disk.
func test_flow_full_loop_persists_through_the_title() -> void:
	var title: TitleScreen = await _open()
	title.new_game_seed = 3
	await _press("ui_accept")
	_main.mothership_screen().guide().skip()
	await TestCannon.fire(_runner, _main.mothership_screen())
	var raid: RaidLevel = _main.raid()
	TestRaids.leave(raid)
	await _ticks(70)
	await _press("interact")
	_main.pod_screen().try_launch()
	await _ticks(2)
	# You land on the ship, so one step back is the title.
	await _press("pause")
	await _press("ui_accept")
	assert_str(Session.profile.guns[0].item_id).is_equal("smg")
	assert_array([Session.profile.runs, Session.profile.extracted]).is_equal([1, 1])


## Launch, then the game closes (Main goes, only the file stays), reopen:
## Last run lost, counted once, the gun gone.
func test_flow_close_mid_run_reopens_as_lost() -> void:
	_saved(1, 50, true)
	await _open()
	await _press("ui_accept")
	await TestCannon.fire(_runner, _main.mothership_screen())
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	_main.queue_free()
	await _ticks(2)
	var title: TitleScreen = await _open()
	assert_bool(title.card(0).summary.lost_run).is_true()
	await _press("ui_accept")
	assert_str(title.dialog_text()).contains("RIFLE")
	var disk: Profile = _store.load_profile(1)
	assert_object(disk.guns[0]).is_null()
	assert_int(disk.died).is_equal(1)


func test_title_licences_screen_opens_and_esc_returns() -> void:
	var title: TitleScreen = await _open()
	title.press(TitleScreen.FOOTER, 1)
	await _ticks(2)
	var licences: LicencesScreen = _main.licences_screen()
	assert_object(licences).is_not_null()
	assert_str(licences.text()).contains("GODOT ENGINE")
	# The first third-party assets (the music, 2026-12-13) replaced "None yet".
	assert_str(licences.text()).contains("mus_space (music)  by Ruskerdax  CC0")
	assert_str(licences.text()).contains("mus_raid (music)  by nene  CC0")
	assert_bool(title.visible).is_false()
	await _press("ui_page_down")
	assert_int(licences.scroll_position()).is_greater(0)
	await _press("ui_cancel")
	assert_object(_main.licences_screen()).is_null()
	assert_bool(title.visible).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.TITLE)


## Draft 67: SETTINGS opens over the title and Esc comes back to it.
func test_title_settings_screen_opens_and_esc_returns() -> void:
	var title: TitleScreen = await _open()
	title.press(TitleScreen.FOOTER, 0)
	await _ticks(2)
	assert_object(_main.settings_screen()).is_not_null()
	assert_bool(title.visible).is_false()
	await _press("ui_cancel")
	assert_object(_main.settings_screen()).is_null()
	assert_bool(title.visible).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.TITLE)
	assert_array(_cues).contains([&"ui_select"])


## Draft 96: the slots stand in a column, so Down goes through a card's own
## buttons before it leaves the card, and Up stops at the top.
func test_title_keys_go_through_a_cards_buttons_first() -> void:
	_saved(1, 5)
	var title: TitleScreen = await _open()
	await _press("ui_up")
	assert_array([title.slot_focus, title.button_focus]).is_equal([0, 0])
	await _press("ui_down")
	assert_array([title.slot_focus, title.button_focus]).is_equal([0, 1])
	await _press("ui_down")
	assert_array([title.slot_focus, title.button_focus]).is_equal([1, 0])
	await _press("ui_up")
	assert_array([title.slot_focus, title.button_focus]).is_equal([0, 1])


func test_title_continue_flies_into_the_ring() -> void:
	_saved(1, 450)
	var title: TitleScreen = await _open()
	title.press(0, 0)
	await _ticks(2)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_array(_cues).contains([&"ship_board"])
	var flights: Array[Node] = _main.find_children("*", "TitleFlight", true, false)
	assert_int(flights.size()).is_equal(1)
	assert_int((flights[0] as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_title_flight_frees_itself() -> void:
	_saved(1, 450)
	var title: TitleScreen = await _open()
	title.press(0, 0)
	await _ticks(2)
	var flight: Node = _main.find_children("*", "TitleFlight", true, false)[0]
	await get_tree().create_timer(TitleFlight.SECONDS + TitleFlight.FADE + 0.3).timeout
	assert_bool(is_instance_valid(flight)).is_false()
