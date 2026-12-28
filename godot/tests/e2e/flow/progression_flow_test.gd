extends GdUnitTestSuite
## Stage 8 through Main: buying an upgrade, the side quests from accept to
## hand-in across a run, the bench, tracking, and the run-start buffs.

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


## The mothership with `profile`, CREW open.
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
	_main.mothership_screen().show_place(MothershipScreen.Place.CREW, false)
	return _main.mothership_screen()


func _disk() -> Profile:
	return _store.load_profile(1)


func test_ship_has_a_room_for_every_npc_with_their_pages() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	var tab: Crew = screen.crew()
	for id: String in [LEE, "the_good_doctor", MABEL, CrewNews.GIDEON]:
		assert_object(screen.hub().room(id)).is_not_null()
	assert_object(tab.upgrades.buy_button()).is_null()
	assert_bool(tab.page_button(Crew.Page.BENCH).visible).is_false()
	tab.show_npc(MABEL)
	assert_bool(tab.page_button(Crew.Page.BENCH).visible).is_true()


func test_crew_buy_upgrade_pays_saves_and_plays_its_cue() -> void:
	var node: UpgradeNode = Session.progression().tree_of(LEE).nodes[0]
	var screen: MothershipScreen = await _start(TestProgress.profile(node.bits, node.parts))
	var tab: Crew = screen.crew()
	assert_int(screen.hub().room(LEE).count()).is_equal(1)
	assert_bool(screen.switcher().has_dot(LEE)).is_true()
	var before: int = screen.pod_def.pod_capacity
	tab.show_npc(LEE)
	tab.upgrades.buy_button().pressed.emit()
	assert_array(_cues).contains([&"upgrade_buy"])
	assert_int(screen.pod_def.pod_capacity).is_equal(before + 4)
	assert_bool(_disk().unlocks.has(node.id)).is_true()
	assert_int(_disk().bit_pool.bits).is_equal(0)


func test_crew_buy_short_is_refused() -> void:
	var tab: Crew = (await _start(TestProgress.profile())).crew()
	tab.show_npc(LEE)
	assert_object(tab.upgrades.buy_button()).is_null()
	tab.buy_upgrade()
	assert_array(_cues).contains([&"kit_deny"])
	assert_dict(Session.profile.unlocks).is_empty()


func test_side_quest_brings_home_through_the_pod_and_opens_tier_two() -> void:
	var screen: MothershipScreen = await _start(TestProgress.profile())
	screen.crew().show_npc(LEE)
	screen.crew().take_work()
	assert_array(_cues).contains([&"quest_accept"])
	await TestCannon.fire(_runner, screen)
	_main.raid().loot.haul.add_item("scrap_plating", 20)
	TestRaids.leave(_main.raid())
	await _ticks(70)
	_runner.simulate_action_pressed("interact")
	await _ticks(2)
	_runner.simulate_action_pressed("pod_launch")
	await _ticks(3)
	var tab: Crew = _main.mothership_screen().crew()
	assert_int(int(_disk().quest_progress["lee_spare_parts"])).is_equal(20)
	tab.show_npc(LEE)
	tab.hand_in()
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
	var tab: Crew = (await _start(profile)).crew()
	tab.show_npc(MABEL)
	tab.show_page(Crew.Page.BENCH)
	tab.learn("shotgun_blueprint")
	tab.craft("shotgun")
	assert_array(_cues).contains([&"blueprint_learn", &"craft_done"])
	assert_int(_disk().stash.count_of("shotgun")).is_equal(1)
	assert_bool(BenchRules.is_learned(_disk(), "shotgun_blueprint")).is_true()


## Draft 67: TRACK shows in the rooms and in the LAUNCH BAY, with its own cue, and making
## the thing ends it.
func test_track_shows_everywhere_until_it_is_made() -> void:
	var gun: ItemDef = GameData.catalog().item("shotgun")
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.deeds.track("shotgun")
	assert_array(_cues).contains([&"track_on"])
	assert_str(_disk().tracked).is_equal("shotgun")
	assert_str(screen.crew().tracking_text().to_lower()).contains("shotgun")
	screen.show_place(MothershipScreen.Place.LOAD_UP)
	assert_str(screen.load_up().strip.text()).contains("Shotgun")
	assert_str(screen.load_up().strip.act_button().text).is_equal("CRAFT")
	screen.load_up().strip.act_button().pressed.emit()
	assert_int(_disk().stash.count_of("shotgun")).is_equal(1)
	assert_str(_disk().tracked).is_empty()


## The bench's work without going to the bench: made, and put on.
func test_launch_bay_makes_what_fits_and_puts_it_on() -> void:
	var gun: ItemDef = GameData.catalog().item("shotgun")
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.show_place(MothershipScreen.Place.LOAD_UP)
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
	screen.show_place(MothershipScreen.Place.LOAD_UP)
	var stock: PackedStringArray = screen.loadout.start_buffs.stock
	screen.load_up().pick_buff(stock[1])
	screen.load_up().pick_buff(stock[0])
	assert_array(_cues).contains([&"start_buff_pick"])
	assert_array(screen.loadout.start_buffs.picked).is_equal([stock[0]])
	assert_str(screen.load_up().supplies.total_text()).is_equal("60 bits")
	await TestCannon.fire(_runner, screen)
	assert_int(_disk().bit_pool.bits).is_equal(40)
	assert_str(_main.raid().hud().start_buffs_text()).contains("DMG")


func test_launch_bay_buff_short_of_bits_is_refused() -> void:
	var profile: Profile = TestProgress.profile(10)
	profile.unlocks["spacers_buff_slot_1"] = 1
	var screen: MothershipScreen = await _start(profile)
	screen.show_place(MothershipScreen.Place.LOAD_UP)
	screen.load_up().pick_buff(screen.loadout.start_buffs.stock[0])
	assert_array(screen.loadout.start_buffs.picked).is_empty()
	assert_array(_cues).contains([&"kit_deny"])
