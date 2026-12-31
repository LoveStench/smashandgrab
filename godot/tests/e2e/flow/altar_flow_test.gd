extends GdUnitTestSuite
## The altar through Main (Draft 59): Mother Umbra opens it, a
## Minor changes one hulk and a Major all three, both saved; a Deepening pays in
## hearts and gives its item; a raid's parts come home and count for her quests.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _main: Main
var _root: String
var _store: SaveStore


func before_test() -> void:
	_cues.clear()
	Session.reset()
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


func _raid() -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.generated = true
	level.place_sleepers = false
	level.invulnerable = true
	level.write_run_log = false
	return level


## A slot 1 profile with `items`, the first `taught` of Umbra's quests done.
func _start(items: Dictionary, taught: int = 5, level: int = 0) -> MothershipScreen:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 4242)
	for quest: SideQuestDef in GameData.progression().line_of(RitualDef.KEEPER).slice(0, taught):
		profile.quests[quest.id] = QuestRules.DONE
	ProfileDebug.set_ritual_level(profile, level)
	for id: String in items:
		ProfileDebug.add_item(profile, id, int(items[id]), GameData.catalog())
	Session.use_profile(profile)
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_main.make_raid = _raid
	_runner = scene_runner(_main)
	await _ticks(2)
	return _main.mothership_screen()


func _open(screen: MothershipScreen) -> AltarScreen:
	screen.go("altar")
	await _ticks(1)
	return screen.altar()


func _seeds() -> Array[int]:
	var out: Array[int] = []
	for hulk: HulkDef in Session.offer():
		out.append(hulk.level_seed)
	return out


## Holds the button down for the whole ritual.
func _hold(altar: AltarScreen) -> void:
	altar.do_button().button_down.emit()
	altar.advance_hold(AltarScreen.HOLD_SECONDS)
	await _ticks(1)


func test_altar_opens_over_the_mothership_and_esc_closes_only_it() -> void:
	var screen: MothershipScreen = await _start({ })
	var altar: AltarScreen = await _open(screen)
	assert_object(altar).is_not_null()
	assert_bool(screen.is_modal_open()).is_true()
	assert_bool(screen.deck().visible).is_false()
	assert_bool(screen.header().visible).is_true()
	assert_array(_cues).contains([&"altar_open"])
	await _press("pause")
	assert_object(screen.altar()).is_null()
	assert_bool(screen.deck().visible).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_altar_minor_changes_the_picked_hulk_and_saves() -> void:
	var screen: MothershipScreen = await _start({ "rust_finger": 5 })
	var altar: AltarScreen = await _open(screen)
	var was: Array[int] = _seeds()
	altar.pick_hulk(1)
	altar.pick_lean(RitualRules.NASTIER)
	altar.fill()
	assert_bool(altar.do_button().disabled).is_false()
	altar.do_button().button_down.emit()
	await _ticks(1)
	var now: Array[int] = _seeds()
	assert_array([now[0], now[1], now[3]]).is_equal([was[0], was[1], was[3]])
	assert_int(now[2]).is_not_equal(was[2])
	assert_str(altar.message_text()).contains(Session.offer()[2].name)
	var saved: Profile = _store.load_profile(1)
	assert_int(saved.stash.count_of("rust_finger")).is_equal(1)
	assert_object(saved.summons[1]).is_not_null()
	assert_int(saved.ritual_level).is_equal(0)
	assert_array(_cues).contains([&"altar_place", &"ritual_minor"])


func test_altar_minor_with_a_rare_part_asks_twice() -> void:
	var screen: MothershipScreen = await _start({ "rust_hand": 4 })
	var altar: AltarScreen = await _open(screen)
	altar.fill()
	altar.do_button().button_down.emit()
	await _ticks(1)
	assert_int(Session.profile.rituals_done).is_equal(0)
	assert_str(altar.message_text()).contains("rare")
	altar.do_button().button_down.emit()
	await _ticks(1)
	assert_int(Session.profile.rituals_done).is_equal(1)


func test_altar_minor_short_of_parts_is_greyed() -> void:
	var screen: MothershipScreen = await _start({ "rust_finger": 3 })
	var altar: AltarScreen = await _open(screen)
	altar.fill()
	assert_bool(altar.do_button().disabled).is_true()
	assert_int(altar.state.laid.size()).is_equal(3)


func test_altar_major_is_held_and_raises_the_level_for_good() -> void:
	var screen: MothershipScreen = await _start({ "glass_twins": 3 })
	var altar: AltarScreen = await _open(screen)
	altar.show_mode(AltarState.Mode.MAJOR)
	altar.fill()
	altar.do_button().button_down.emit()
	altar.advance_hold(AltarScreen.HOLD_SECONDS * 0.5)
	altar.do_button().button_up.emit()
	assert_int(Session.profile.ritual_level).is_equal(0)
	assert_array(_cues).contains([&"altar_charge", &"altar_release"])
	await _hold(altar)
	assert_int(_store.load_profile(1).ritual_level).is_equal(1)
	assert_str(altar.body_text()).starts_with("1 > 2")
	var hard: bool = false
	for hulk: HulkDef in altar.small_hulks():
		hard = hard or hulk.difficulty.id == "hard"
	assert_bool(hard).is_true()
	assert_array(_cues).contains([&"ritual_major"])


func test_altar_major_shut_until_umbra_teaches_it() -> void:
	var screen: MothershipScreen = await _start({ "glass_twins": 3 }, 1)
	var altar: AltarScreen = await _open(screen)
	altar.show_mode(AltarState.Mode.MAJOR)
	altar.fill()
	assert_bool(altar.do_button().disabled).is_true()
	assert_str(altar.message_text()).contains("Mother Umbra")


func test_altar_deepening_pays_hearts_and_gives_its_item() -> void:
	var screen: MothershipScreen = await _start({ "black_heart": 3 }, 5, 4)
	var altar: AltarScreen = await _open(screen)
	altar.show_mode(AltarState.Mode.MAJOR)
	assert_str(altar.body_text()).starts_with("4 > 5")
	assert_str(altar.body_text()).contains("Elites hunt on Extreme")
	altar.fill()
	await _hold(altar)
	assert_str(altar.message_text()).contains("Quiet heart")
	assert_int(Session.profile.stash.count_of("quiet_heart")).is_equal(1)
	assert_array(_cues).contains([&"ritual_deepen"])


func test_altar_after_the_last_deepening_has_nothing_more_to_take() -> void:
	var top: int = GameData.rituals().max_level()
	var screen: MothershipScreen = await _start({ "black_heart": 9 }, 5, top)
	var altar: AltarScreen = await _open(screen)
	altar.show_mode(AltarState.Mode.MAJOR)
	altar.fill()
	assert_bool(altar.do_button().visible).is_false()
	assert_array(altar.state.laid).is_empty()


func test_umbra_first_quest_on_the_board_opens_the_altar() -> void:
	var screen: MothershipScreen = await _start({ }, 0)
	screen.go("quests")
	assert_str(screen.quests().notice_of(RitualDef.KEEPER).line).contains("They leave pieces")
	screen.go("altar")
	assert_object(screen.altar()).is_null()
	assert_str(screen.header().news_text()).contains("Mother Umbra")
	screen.quests().button_of(RitualDef.KEEPER).pressed.emit()
	screen.profile.quest_progress["umbra_bring_pieces"] = 2
	screen.quests().refresh()
	TestMess.hand_in(screen, RitualDef.KEEPER)
	screen.go("altar")
	await _ticks(1)
	assert_object(screen.altar()).is_not_null()


## The altar's last ritual is Umbra's: waits until the cannon it opens stands there.
func _to_cannon(screen: MothershipScreen) -> CannonScreen:
	TestCannon.quick(screen)
	for k: int in 240:
		await _ticks(1)
		if screen.cannon() != null:
			break
	return screen.cannon()


## Draft 107: the Minor she asks for takes her bounty and you to its hulk, the only one
## you can fire at; launching is enough, and it is saved before the raid begins.
func test_umbra_minor_takes_you_to_its_hulk_and_a_launch_is_enough() -> void:
	var screen: MothershipScreen = await _start({ "rust_finger": 4 }, 1)
	var altar: AltarScreen = await _open(screen)
	altar.pick_hulk(2)
	altar.fill()
	altar.do_button().button_down.emit()
	assert_str(Session.profile.quests["umbra_ask_nicely"]).is_equal(QuestRules.ACTIVE)
	var cannon: CannonScreen = await _to_cannon(screen)
	assert_object(cannon).is_not_null()
	assert_object(screen.altar()).is_null()
	assert_int(cannon.only).is_equal(3)
	assert_vector(cannon.aim.aim).is_equal(cannon.aim.positions[3])
	await _press("pause")
	assert_str(screen.room).is_equal("launch")
	await TestCannon.fire(_runner, screen, 1)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	await _press("pause")
	await TestCannon.fire(_runner, screen, 3)
	var saved: Profile = _store.load_profile(1)
	assert_int(saved.quest_progress["umbra_ask_nicely"]).is_equal(1)
	assert_int(RitualMission.held(Session.profile)).is_equal(-1)


func test_umbra_major_takes_you_to_the_promised_hulk() -> void:
	var screen: MothershipScreen = await _start({ "glass_twins": 3 }, 3)
	var altar: AltarScreen = await _open(screen)
	altar.show_mode(AltarState.Mode.MAJOR)
	altar.fill()
	await _hold(altar)
	var cannon: CannonScreen = await _to_cannon(screen)
	var only: int = cannon.only
	assert_str(cannon.hulks[only].difficulty.id).is_equal("hard")
	await _press("pause")
	await TestCannon.fire(_runner, screen, only)
	assert_int(_store.load_profile(1).quest_progress["umbra_mean_it"]).is_equal(1)


## With her bounties done a ritual leaves you at the altar.
func test_later_rituals_stay_at_the_altar() -> void:
	var screen: MothershipScreen = await _start({ "rust_finger": 4 })
	var altar: AltarScreen = await _open(screen)
	altar.fill()
	altar.do_button().button_down.emit()
	await _ticks(130)
	assert_object(screen.altar()).is_not_null()


## The first Major is shown step by step, and the permanent part is said first.
func test_first_major_is_guided() -> void:
	var screen: MothershipScreen = await _start({ "glass_twins": 3 }, 3)
	TestCannon.quick(screen)
	Session.profile.lessons_on = true
	Session.profile.extracted = 5
	Session.profile.lessons.append_array(["loop", "board", "altar", "altar_lay", "everyone"])
	_main._show_mothership()
	await _ticks(20)
	screen = _main.mothership_screen()
	TestCannon.quick(screen)
	var seen: Array[String] = []
	for k: int in 600:
		await _ticks(1)
		var mask: LessonMask = screen.guide().mask()
		if mask != null:
			seen.append(mask.lesson_def().id)
			if mask.lesson_def().id == "major_tab":
				var tab: Button = screen.altar().mode_button(AltarState.Mode.MAJOR)
				assert_that(mask.lit).is_equal(tab.get_global_rect())
			mask.press()
		var hint: LessonMask = screen.guide().hint_mask()
		if hint != null and hint.lesson_def().id == "major_hold":
			break
	assert_array(
		seen.filter(
			func(id: String) -> bool:
				return id.begins_with("major_"),
		)
	).is_equal(["major_deck", "major_tab", "major_lay", "major_mean"])
	assert_bool(screen.altar().do_button().disabled).is_false()
	await _hold(screen.altar())
	await _to_cannon(screen)
	await _ticks(20)
	assert_bool(FirstRun.has_seen(Session.profile, "called_major")).is_true()
	var voices: Array[Node] = screen.cannon().get_children().filter(
		func(each: Node) -> bool:
			return each is LessonMask,
	)
	assert_int(voices.size()).is_equal(1)


## Draft 70: a number key leaves the altar for another room.
func test_altar_number_key_goes_to_another_room() -> void:
	var screen: MothershipScreen = await _start({ })
	await _open(screen)
	await _press("mothership_room_1")
	assert_object(screen.altar()).is_null()
	assert_str(screen.room).is_equal("shop")


## A part carried out lands in the stash and counts for the quest; an
## extraction without what the next Major needs raises the luck.
func test_raid_parts_come_home_and_count_for_umbra() -> void:
	var screen: MothershipScreen = await _start({ }, 0)
	screen.deeds.take_work(RitualDef.KEEPER)
	screen.launch_requested.emit(screen.loadout, Session.offer()[1])
	await _ticks(2)
	var raid: RaidLevel = _main.raid()
	raid.loot.haul.add_item("meat_tongue", 2)
	TestRaids.leave(raid)
	await _ticks(70)
	await _press("interact")
	_main.pod_screen().try_launch()
	await _ticks(2)
	assert_int(Session.profile.stash.count_of("meat_tongue")).is_equal(2)
	assert_int(Session.profile.quest_progress["umbra_bring_pieces"]).is_equal(2)
	assert_int(Session.profile.part_misses).is_equal(1)


## Every kind of monster part held at once stays on the screen, clear of the news.
func test_altar_every_part_fits_the_tray() -> void:
	var items: Dictionary = { }
	for item: ItemDef in GameData.catalog().items.values():
		if item.kind == "monster_part":
			items[item.id] = 1
	var altar: AltarScreen = await _open(await _start(items))
	var screen_box := Rect2(Vector2.ZERO, altar.size)
	for id: String in items:
		var cell: FaceButton = altar.part_button(id)
		assert_object(cell).override_failure_message(id).is_not_null()
		assert_bool(screen_box.encloses(cell.get_rect())).override_failure_message(id).is_true()
