extends GdUnitTestSuite
## Stage 8 through Main: buying an upgrade, the side quests from accept to
## hand-in across a run, the bench, and the run-start buffs at the cannon.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const LEE := "chief_engineer_lee"
const MABEL := "mabel_brasswell"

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


func _raid() -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.generated = true
	level.place_sleepers = false
	level.invulnerable = true
	level.write_run_log = false
	return level


## The mothership with `profile`, COMMS open.
func _start(profile: Profile) -> MothershipScreen:
	Session.use_profile(profile)
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_main.make_raid = _raid
	_runner = scene_runner(_main)
	await _ticks(2)
	_main.mothership_screen().show_tab(MothershipScreen.Tab.COMMS, false)
	return _main.mothership_screen()


func _disk() -> Profile:
	return _store.load_profile(1)


func test_comms_lists_every_npc_and_opens_on_gideon() -> void:
	var tab: CommsTab = (await _start(TestProgress.profile())).comms_tab()
	assert_str(tab.npc_id).is_equal(CommsTab.NPC_ID)
	for id: String in [LEE, "the_good_doctor", MABEL, CommsTab.NPC_ID]:
		assert_object(tab.npc_row(id)).is_not_null()
	assert_bool(tab.sub_button(CommsTab.Sub.UPGRADES).visible).is_false()
	tab.show_npc(MABEL)
	assert_bool(tab.sub_button(CommsTab.Sub.BENCH).visible).is_true()


func test_comms_buy_upgrade_pays_saves_and_plays_its_cue() -> void:
	var node: UpgradeNode = Session.progression().tree_of(LEE).nodes[0]
	var screen: MothershipScreen = await _start(TestProgress.profile(node.bits, node.parts))
	var tab: CommsTab = screen.comms_tab()
	assert_bool(tab.npc_row(LEE).has_badge()).is_true()
	var before: int = screen.pod_def.pod_capacity
	tab.show_npc(LEE)
	tab.show_sub(CommsTab.Sub.UPGRADES)
	(tab.upgrades.find_child("Buy", true, false) as Button).pressed.emit()
	assert_array(_cues).contains([&"upgrade_buy"])
	assert_int(screen.pod_def.pod_capacity).is_equal(before + 4)
	assert_bool(_disk().unlocks.has(node.id)).is_true()
	assert_int(_disk().bit_pool.bits).is_equal(0)


func test_comms_buy_short_is_refused() -> void:
	var tab: CommsTab = (await _start(TestProgress.profile())).comms_tab()
	tab.show_npc(LEE)
	tab.show_sub(CommsTab.Sub.UPGRADES)
	assert_bool((tab.upgrades.find_child("Buy", true, false) as Button).disabled).is_true()
	tab.upgrades.buy_next()
	assert_array(_cues).contains([&"kit_deny"])
	assert_dict(Session.profile.unlocks).is_empty()


func test_side_quest_brings_home_through_the_pod_and_opens_tier_two() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	screen.comms_tab().show_npc(LEE)
	screen.comms_tab().side_quests.accept()
	assert_array(_cues).contains([&"quest_accept"])
	await TestCannon.fire(_runner, screen)
	_main.raid().loot.haul.add_item("scrap_plating", 20)
	TestRaids.leave(_main.raid())
	await _ticks(70)
	_runner.simulate_action_pressed("interact")
	await _ticks(2)
	_runner.simulate_action_pressed("pod_launch")
	await _ticks(3)
	var tab: CommsTab = _main.mothership_screen().comms_tab()
	assert_int(int(_disk().quest_progress["lee_spare_parts"])).is_equal(20)
	tab.show_npc(LEE)
	tab.side_quests.hand_in()
	assert_array(_cues).contains([&"quest_complete"])
	var open: int = SideQuestRules.open_tier(_disk(), Session.progression(), LEE)
	assert_int(open).is_equal(2)
	# What you brought back is still yours.
	assert_int(_disk().stash.count_of("scrap_plating")).is_equal(20)


func test_launch_write_already_holds_the_loss_of_a_without_dying_quest() -> void:
	var profile: Profile = TestProgress.profile()
	for id: String in ["doctor_fresh_samples", "doctor_census"]:
		profile.quests[id] = QuestRules.DONE
	profile.quests["doctor_living_thought"] = QuestRules.ACTIVE
	profile.quest_progress["doctor_living_thought"] = 2
	var screen: MothershipScreen = await _start(profile)
	await TestCannon.fire(_runner, screen)
	assert_int(int(_disk().quest_progress["doctor_living_thought"])).is_equal(0)


func test_bench_learns_then_crafts() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var gun: ItemDef = catalog.item("shotgun")
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	ProfileDebug.add_item(profile, "shotgun_blueprint", 1, catalog)
	profile.unlocks["gun_bench"] = 1
	var tab: CommsTab = (await _start(profile)).comms_tab()
	tab.show_npc(MABEL)
	tab.show_sub(CommsTab.Sub.BENCH)
	tab.bench.learn("shotgun_blueprint")
	tab.bench.craft("shotgun")
	assert_array(_cues).contains([&"blueprint_learn", &"craft_done"])
	assert_int(_disk().stash.count_of("shotgun")).is_equal(1)
	assert_bool(BenchRules.is_learned(_disk(), "shotgun_blueprint")).is_true()


func test_cannon_keys_pick_buffs_the_launch_pays_for() -> void:
	var profile: Profile = TestProgress.profile(100)
	profile.unlocks["spacers_buff_slot_1"] = 1
	var screen: MothershipScreen = await _start(profile)
	TestCannon.quick(screen)
	screen.show_tab(MothershipScreen.Tab.LAUNCH, false)
	screen.enter_cannon()
	await _ticks(2)
	_runner.simulate_action_pressed("buff_pick_1")
	await _ticks(2)
	assert_array(_cues).contains([&"start_buff_pick"])
	assert_str(screen.cannon().rack().head_text()).contains("-60 bits")
	_cues.clear()
	_runner.simulate_action_pressed("buff_pick_5")
	await _ticks(2)
	assert_array(_cues).contains([&"kit_deny"])
	screen.close_cannon()
	await TestCannon.fire(_runner, screen)
	assert_int(_disk().bit_pool.bits).is_equal(40)
	assert_str(_main.raid().hud().start_buffs_text()).contains("DMG")
