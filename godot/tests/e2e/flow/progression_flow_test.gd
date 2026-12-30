extends GdUnitTestSuite
## Stage 8 through Main: buying an upgrade, the side quests from accept to
## hand-in across a run, the bench, tracking, and the run-start buffs.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const LEE := "chief_engineer_lee"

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


## The mothership with `profile`.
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
	return _main.mothership_screen()


func _disk() -> Profile:
	return _store.load_profile(1)


## Draft 70: the tree of an upgrade is a tab of the console.
func _tab_of(screen: MothershipScreen, npc: String) -> void:
	screen.go("upgrades")
	for k: int in Session.progression().trees.size():
		screen.upgrade_room().show_tree(k)
		if screen.upgrade_room().tree().npc == npc:
			return


func test_upgrades_have_a_cartridge_for_every_node() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	for tree: TreeDef in Session.progression().trees:
		_tab_of(screen, tree.npc)
		for node: UpgradeNode in tree.nodes:
			assert_object(screen.upgrade_room().cart(node.id)) \
					.override_failure_message(node.id) \
					.is_not_null()


func test_upgrades_buy_pays_saves_and_plays_its_cue() -> void:
	var node: UpgradeNode = Session.progression().tree_of(LEE).nodes[0]
	var screen: MothershipScreen = await _start(TestProgress.profile(node.bits, node.parts))
	assert_int(screen.deck().count("upgrades")).is_greater_equal(1)
	var before: int = screen.pod_def.pod_capacity
	_tab_of(screen, LEE)
	assert_bool(screen.header().has_dot("upgrades")).is_true()
	screen.upgrade_room().cart(node.id).pressed.emit()
	screen.upgrade_room().buy_button().pressed.emit()
	assert_array(_cues).contains([&"upgrade_buy"])
	assert_int(screen.pod_def.pod_capacity).is_equal(before + 4)
	assert_bool(_disk().unlocks.has(node.id)).is_true()
	assert_int(_disk().bit_pool.bits).is_equal(0)


## Draft 70: any order inside an open tier.
func test_upgrades_the_second_of_a_tier_can_be_bought_first() -> void:
	var node: UpgradeNode = Session.progression().tree_of(LEE).nodes[1]
	var screen: MothershipScreen = await _start(TestProgress.profile(node.bits, node.parts))
	_tab_of(screen, LEE)
	screen.upgrade_room().pick(node.id)
	screen.upgrade_room().buy()
	assert_bool(_disk().unlocks.has(node.id)).is_true()


func test_upgrades_short_of_bits_is_refused() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	_tab_of(screen, LEE)
	assert_bool(screen.upgrade_room().buy_button().disabled).is_true()
	screen.upgrade_room().buy()
	assert_array(_cues).contains([&"kit_deny"])
	assert_dict(Session.profile.unlocks).is_empty()


func test_side_quest_brings_home_through_the_pod_and_opens_tier_two() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	screen.deeds.take_work(LEE)
	assert_array(_cues).contains([&"quest_accept"])
	await TestCannon.fire(_runner, screen)
	_main.raid().loot.haul.add_item("scrap_plating", 20)
	TestRaids.leave(_main.raid())
	await _ticks(70)
	_runner.simulate_action_pressed("interact")
	await _ticks(2)
	_runner.simulate_action_pressed("pod_launch")
	await _ticks(3)
	assert_int(int(_disk().quest_progress["lee_spare_parts"])).is_equal(20)
	var home: MothershipScreen = _main.mothership_screen()
	home.go("quests")
	home.quests().button_of(LEE).pressed.emit()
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
	var screen: MothershipScreen = await _start(profile)
	screen.go("bench")
	screen.bench().pick("shotgun_blueprint")
	assert_str(screen.bench().act_button().text).is_equal("LEARN")
	screen.bench().act_button().pressed.emit()
	assert_str(screen.bench().picked().id).is_equal("shotgun")
	assert_str(screen.bench().act_button().text).is_equal("CRAFT")
	screen.bench().act_button().pressed.emit()
	assert_array(_cues).contains([&"blueprint_learn", &"craft_done"])
	assert_int(_disk().stash.count_of("shotgun")).is_equal(1)
	assert_bool(BenchRules.is_learned(_disk(), "shotgun_blueprint")).is_true()


func test_bench_is_bought_in_its_own_room() -> void:
	var node: UpgradeNode
	for tree: TreeDef in Session.progression().trees:
		for each: UpgradeNode in tree.nodes:
			if each.effect == BenchRoom.BENCH_NODE:
				node = each
	var screen: MothershipScreen = await _start(TestProgress.profile(node.bits, node.parts))
	screen.go("bench")
	assert_bool(screen.bench().is_open()).is_false()
	assert_str(screen.bench().act_button().text).is_equal("BUY")
	screen.bench().act_button().pressed.emit()
	assert_bool(screen.bench().is_open()).is_true()
	assert_bool(_disk().unlocks.has(node.id)).is_true()


## Draft 70: as many as you like, each until it is made.
func test_track_many_stay_until_each_is_made() -> void:
	var gun: ItemDef = GameData.catalog().item("shotgun")
	var node: UpgradeNode = Session.progression().tree_of(LEE).nodes[0]
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.deeds.track("shotgun")
	screen.deeds.track(node.id)
	assert_array(_cues).contains([&"track_on"])
	assert_array(_disk().tracked).is_equal(["shotgun", node.id])
	screen.go("bench")
	screen.bench().pick("shotgun")
	screen.bench().act_button().pressed.emit()
	assert_int(_disk().stash.count_of("shotgun")).is_equal(1)
	assert_array(_disk().tracked).is_equal([node.id])


## Draft 88, TUNE: pay to reroll, keep the old line, then take a new one.
func test_bench_reroll_keeps_the_line_you_choose() -> void:
	var profile: Profile = _gear_profile()
	var screen: MothershipScreen = await _start(profile)
	screen.go("bench")
	screen.bench().tab_button(BenchRoom.TUNE).pressed.emit()
	var tune: TunePage = screen.bench().tune()
	tune.pick(701)
	tune.line_button(1).pressed.emit()
	assert_str(tune.act_button().text).is_equal("REROLL")
	tune.act_button().pressed.emit()
	assert_array(_cues).contains([&"gear_reroll"])
	assert_int(_disk().bit_pool.bits).is_equal(850)
	tune.keep_button().pressed.emit()
	assert_str(tune.piece().buffs[1]).is_equal("light")
	assert_bool(_cues.has(&"gear_line_set")).is_false()
	tune.act_button().pressed.emit()
	var new: GearLine = tune.rolled()
	tune.act_button().pressed.emit()
	assert_array(_cues).contains([&"gear_line_set"])
	assert_str(_disk().stash.slots[0].buffs[1]).is_equal(new.stat)
	assert_int(_disk().bit_pool.bits).is_equal(700)


## The donor is used up only after USE IT UP; Esc keeps it.
func test_bench_inherit_asks_then_uses_the_other_piece_up() -> void:
	var screen: MothershipScreen = await _start(_gear_profile())
	screen.go("bench")
	screen.bench().tab_button(BenchRoom.TUNE).pressed.emit()
	var tune: TunePage = screen.bench().tune()
	tune.pick(701)
	tune.line_button(2).pressed.emit()
	assert_bool(tune.act_button().disabled).is_true()
	tune.tile(702).pressed.emit()
	tune.act_button().pressed.emit()
	assert_bool(screen.bench().is_modal_open()).is_true()
	assert_bool(screen.bench().step_back()).is_true()
	assert_int(_disk().stash.count_of("nerve_epic")).is_equal(1)
	tune.act_button().pressed.emit()
	tune.confirm_box().confirmed.emit()
	assert_array(_cues).contains([&"gear_inherit"])
	assert_int(_disk().stash.count_of("nerve_epic")).is_equal(0)
	assert_array(Array(_disk().stash.slots[0].buffs)).is_equal(["max_health", "light", "pop"])


## Draft 88, FABRICATOR: shut until three Major rituals are done.
func test_bench_fabricator_is_shut_before_its_ritual_level() -> void:
	var profile: Profile = _gear_profile()
	profile.ritual_level = 2
	var screen: MothershipScreen = await _start(profile)
	screen.go("bench")
	screen.bench().tab_button(BenchRoom.RACK).pressed.emit()
	assert_str(screen.bench().page).is_equal(BenchRoom.CRAFT)
	assert_array(_cues).contains([&"kit_deny"])


## Lock a piece in, rebuild the set in one press, take the piece out again.
func test_bench_fabricator_locks_in_copies_and_gives_back() -> void:
	var screen: MothershipScreen = await _start(_gear_profile())
	screen.go("bench")
	screen.bench().tab_button(BenchRoom.RACK).pressed.emit()
	var rack: RackPage = screen.bench().rack()
	rack.bay_button(2).pressed.emit()
	assert_int(rack.choices()[0].uid).is_equal(701)
	rack.choice_button(0).pressed.emit()
	assert_array(_cues).contains([&"rack_lock"])
	assert_int(_disk().rack[2].uid).is_equal(701)
	rack.bay_button(RackPage.SET).pressed.emit()
	assert_str(rack.act_button().text).is_equal("REBUILD 1")
	rack.act_button().pressed.emit()
	assert_array(_cues).contains([&"gear_copy"])
	assert_bool(Fabricator.has_copy(_disk(), 2)).is_true()
	assert_bool(rack.act_button().disabled).is_true()
	rack.bay_button(2).pressed.emit()
	rack.out_button().pressed.emit()
	assert_object(_disk().rack[2]).is_null()


## A bench, 1000 bits, gauntlets (uid 701) with their parts, and a nerve (702).
func _gear_profile() -> Profile:
	var recipe: Dictionary = GameData.catalog().item("gauntlets_epic").recipe
	var profile: Profile = TestProgress.profile(1000, recipe)
	profile.unlocks["gun_bench"] = 1
	profile.ritual_level = 3
	profile.stash.slots.push_front(TestGear.piece(702, "nerve_epic", ["damage", "pop"], [1, 2]))
	profile.stash.slots.push_front(TestGear.piece(701, "gauntlets_epic"))
	profile.next_uid = 800
	return profile


## The bench's work without going to the bench: made, and put on.
func test_launch_bay_makes_what_fits_and_puts_it_on() -> void:
	var gun: ItemDef = GameData.catalog().item("shotgun")
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.go("launch")
	screen.load_up().kit.set_freebie(false)
	screen.load_up().make_for(LoadoutPlace.gun(0), "shotgun")
	assert_str(_disk().guns[0].item_id).is_equal("shotgun")
	assert_array(_cues).contains([&"craft_done", &"equip"])


## A start buff is picked in the LAUNCH BAY (at the cannon before Draft 67) and the
## launch pays for it. With the slot full, another one takes its place.
func test_launch_bay_buffs_are_picked_and_the_launch_pays() -> void:
	var profile: Profile = TestProgress.profile(100)
	profile.unlocks["spacers_buff_slot_1"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.go("launch")
	var stock: PackedStringArray = screen.loadout.start_buffs.stock
	screen.load_up().pick_buff(stock[1])
	screen.load_up().pick_buff(stock[0])
	assert_array(_cues).contains([&"start_buff_pick"])
	assert_array(screen.loadout.start_buffs.picked).is_equal([stock[0]])
	assert_int(screen.loadout.cost()).is_equal(60)
	await TestCannon.fire(_runner, screen)
	assert_int(_disk().bit_pool.bits).is_equal(40)
	assert_str(_main.raid().hud().start_buffs_text()).contains("DMG")


func test_launch_bay_buff_short_of_bits_is_refused() -> void:
	var profile: Profile = TestProgress.profile(10)
	profile.unlocks["spacers_buff_slot_1"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.go("launch")
	screen.load_up().pick_buff(screen.loadout.start_buffs.stock[0])
	assert_array(screen.loadout.start_buffs.picked).is_empty()
	assert_array(_cues).contains([&"kit_deny"])
