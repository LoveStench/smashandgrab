extends GdUnitTestSuite
## The altar through Main (Draft 59): Mother Umbra opens it, RITUAL shows it, a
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
	screen.open_room(RitualDef.KEEPER)
	screen.crew().altar_button().pressed.emit()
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
	assert_bool(screen.crew().visible).is_false()
	assert_array(_cues).contains([&"altar_open"])
	await _press("pause")
	assert_object(screen.altar()).is_null()
	assert_bool(screen.crew().visible).is_true()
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
	assert_str(altar.message_text()).contains("1 more")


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
	assert_str(altar.title_text()).is_equal("RITUAL LEVEL 1")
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
	assert_str(altar.mode_button(AltarState.Mode.MAJOR).text).is_equal("DEEPENING")
	assert_str(altar.body_text()).contains("QUIET HEART")
	assert_str(altar.body_text()).contains("Elites hunt on Extreme")
	altar.fill()
	await _hold(altar)
	assert_str(altar.title_text()).is_equal("THE FIRST DEEPENING")
	assert_int(Session.profile.stash.count_of("quiet_heart")).is_equal(1)
	assert_array(_cues).contains([&"ritual_deepen"])


func test_altar_after_the_last_deepening_has_nothing_more_to_take() -> void:
	var top: int = GameData.rituals().max_level()
	var screen: MothershipScreen = await _start({ "black_heart": 9 }, 5, top)
	var altar: AltarScreen = await _open(screen)
	altar.show_mode(AltarState.Mode.MAJOR)
	altar.fill()
	assert_bool(altar.do_button().disabled).is_true()
	assert_bool((altar.get_node("PartsHead/Fill") as Button).disabled).is_true()
	assert_str(altar.body_text()).contains("nothing under this")


func test_umbra_first_quest_in_her_room_opens_the_altar() -> void:
	var screen: MothershipScreen = await _start({ }, 0)
	await _press("mothership_room_5")
	var crew: Crew = screen.crew()
	assert_str(crew.npc_id).is_equal(RitualDef.KEEPER)
	assert_str(crew.line_text()).contains("Bring me four")
	assert_object(crew.upgrades.buy_button()).is_null()
	crew.altar_button().pressed.emit()
	assert_object(screen.altar()).is_null()
	assert_str(crew.line_text()).contains("Not yet")
	crew.take_work()
	screen.profile.quest_progress["umbra_bring_pieces"] = 4
	crew.hand_in()
	crew.altar_button().pressed.emit()
	await _ticks(1)
	assert_object(screen.altar()).is_not_null()


## A part carried out lands in the stash and counts for the quest; an
## extraction without what the next Major needs raises the luck.
func test_raid_parts_come_home_and_count_for_umbra() -> void:
	var screen: MothershipScreen = await _start({ }, 0)
	screen.crew().show_npc(RitualDef.KEEPER)
	screen.crew().take_work()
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


## Three hulks with long names and three biomes used to push the odds under the
## parts below them.
func test_altar_every_mode_stays_above_the_parts() -> void:
	for level: int in [0, 4]:
		var screen: MothershipScreen = await _start({ "rust_finger": 9 }, 5, level)
		screen.open_altar()
		await _ticks(2)
		var altar: AltarScreen = screen.altar()
		for hulk: HulkDef in altar.small_hulks():
			hulk.name = "The Drowned Cathedral"
			hulk.biomes = PackedStringArray(["industrial", "science", "flesh"])
		for mode: AltarState.Mode in [AltarState.Mode.MINOR, AltarState.Mode.MAJOR]:
			altar.show_mode(mode)
			await _ticks(2)
			var body: Control = altar.get_node("Body")
			var parts: Control = altar.get_node("PartsHead")
			assert_float(body.get_global_rect().end.y).is_less_equal(parts.global_position.y)
