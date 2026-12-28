extends GdUnitTestSuite
## The mothership through Main (Stage 5 steps 5-6, Draft 32): the four tabs
## and their keys, the LOADOUT tab (kit switch, quartermaster, gun chooser),
## the STASH tab, selling in a SHOP (story items, claims), the COMMS tab (hand-in) and
## the LAUNCH tab (Stage 7a: ENTER SHIP into the cannon, REROLL, the
## clocks; the cannon's hold to fire and Esc). Also the game flow it sits in: a
## death goes home to the mothership, an extraction through the pod screen.
## Generated levels; saves go to a scratch folder.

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


## Process frames: the cannon works in _process, and after a slow frame
## several physics ticks can run before one process frame.
func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


## A generated raid on the chosen hulk, quiet and (optionally) unkillable.
func _raid(invulnerable: bool) -> RaidLevel:
	var level: RaidLevel = LEVEL.instantiate()
	level.generated = true
	level.place_sleepers = false
	level.invulnerable = invulnerable
	level.write_run_log = false
	return level


## A slot 1 profile with `bits`, a rifle in the loadout slot if `armed`, and
## `stash_ids` in the stash.
func _profile(bits: int, armed: bool, stash_ids: Array[String] = []) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	profile.quests[QUEST_ID] = QuestRules.ACTIVE # accepted; the offer tests reset it
	profile.bit_pool.bits = bits
	if armed:
		profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	for id: String in stash_ids:
		var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), id, 1)]
		profile.stash.store(kept)
	return profile


func _start(profile: Profile = null, invulnerable: bool = false) -> MothershipScreen:
	Session.use_profile(profile if profile != null else _profile(0, false))
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	# Straight into the raid: the entry has its own flow tests (Stage 6).
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_main.make_raid = _raid.bind(invulnerable)
	_runner = scene_runner(_main)
	await _ticks(2)
	return _main.mothership_screen()


func _disk() -> Profile:
	return _store.load_profile(1)


func _extract() -> void:
	var raid: RaidLevel = _main.raid()
	TestRaids.leave(raid)
	await _ticks(70)
	await _press("interact")

# --- the frame and the flow ---


func test_flow_game_opens_at_the_mothership_on_loadout() -> void:
	var screen: MothershipScreen = await _start()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(screen).is_not_null()
	assert_int(screen.tab).is_equal(MothershipScreen.Tab.LOADOUT)
	assert_bool(screen.loadout_tab().visible).is_true()
	assert_object(_main.raid()).is_null()


func test_flow_mothership_fills_the_screen() -> void:
	var screen: MothershipScreen = await _start()
	assert_vector(screen.size).is_equal(screen.get_viewport_rect().size)


func test_mothership_tabs_switch_with_number_keys() -> void:
	var screen: MothershipScreen = await _start()
	var expected: Array[MothershipScreen.Tab] = [
		MothershipScreen.Tab.STASH,
		MothershipScreen.Tab.COMMS,
		MothershipScreen.Tab.LAUNCH,
		MothershipScreen.Tab.LOADOUT,
	]
	var keys: Array[String] = [
		"mothership_tab_2",
		"mothership_tab_3",
		"mothership_tab_4",
		"mothership_tab_1",
	]
	for k: int in keys.size():
		await _press(keys[k])
		assert_int(screen.tab).is_equal(expected[k])
		assert_bool(screen.tab_button(expected[k]).button_pressed).is_true()
	assert_array(_cues).contains([&"ui_select"])


func test_mothership_tab_click_switches() -> void:
	var screen: MothershipScreen = await _start()
	screen.tab_button(MothershipScreen.Tab.COMMS).pressed.emit()
	await _ticks(1)
	assert_bool(screen.comms_tab().visible).is_true()
	assert_bool(screen.loadout_tab().visible).is_false()


func test_mothership_esc_goes_to_the_title() -> void:
	await _start()
	await _press("pause")
	assert_int(_main.flow.state).is_equal(GameFlow.State.TITLE)


## Every one of Mother Umbra's quests done, at this ritual level.
func _ritual_profile(level: int) -> Profile:
	var profile: Profile = _profile(250, false)
	for quest: SideQuestDef in GameData.progression().line_of(RitualDef.KEEPER):
		profile.quests[quest.id] = QuestRules.DONE
	ProfileDebug.set_ritual_level(profile, level)
	return profile


func _offer() -> Array[HulkDef]:
	return Session.offer()


## ENTER SHIP (Enter) on the LAUNCH tab, quick cannon numbers.
func _enter(screen: MothershipScreen) -> CannonScreen:
	TestCannon.quick(screen)
	await _press("mothership_tab_4")
	await _press("ui_accept")
	return screen.cannon()


func test_mothership_launch_bay_shows_enter_ritual_and_the_clocks() -> void:
	var screen: MothershipScreen = await _start(_ritual_profile(2))
	await _press("mothership_tab_4")
	var tab: LaunchTab = screen.launch_tab()
	assert_str(tab.enter_button().text).contains("ENTER SHIP")
	assert_str(tab.ritual_button().text).is_equal("RITUAL · LEVEL 2")
	assert_bool(tab.ritual_button().disabled).is_false()
	assert_str(tab.clock_texts()[0]).starts_with("New hulks in ")
	assert_str(tab.clock_texts()[1]).starts_with("Event hulk leaves in ")


## Draft 59: the paid reroll is gone; the altar is shut until Mother Umbra's
## first quest.
func test_mothership_launch_ritual_is_greyed_until_umbra_opens_it() -> void:
	var screen: MothershipScreen = await _start(_profile(250, false))
	await _press("mothership_tab_4")
	assert_bool(screen.launch_tab().ritual_button().disabled).is_true()
	assert_str(screen.launch_tab().ritual_button().text).contains("Mother Umbra")
	screen.open_altar()
	assert_object(screen.altar()).is_null()
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_launch_enter_opens_the_cannon_with_the_offer() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	assert_object(cannon).is_not_null()
	assert_int(cannon.hulks.size()).is_equal(4)
	assert_bool(cannon.hulks[0].is_event).is_true()
	assert_bool(screen.get_node("Panes").visible).is_false()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_array(_cues).contains([&"cannon_enter"])


func test_mothership_launch_enter_refused_when_the_cart_is_over_the_pool() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true))
	screen.loadout.cart.bits = 1000
	screen.loadout.cart.stims = 5
	screen.enter_cannon()
	assert_object(screen.cannon()).is_null()
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_cannon_esc_goes_back_to_the_launch_tab() -> void:
	var screen: MothershipScreen = await _start()
	await _enter(screen)
	await _press("ui_cancel")
	await _ticks(1)
	assert_object(screen.cannon()).is_null()
	assert_bool(screen.get_node("Panes").visible).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_int(screen.tab).is_equal(MothershipScreen.Tab.LAUNCH)
	assert_array(_cues).contains([&"cannon_exit"])


func test_mothership_cannon_reticle_on_a_hulk_shows_its_readout() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	cannon.aim.aim = cannon.aim.positions[2]
	await _frames(2)
	assert_int(cannon.hovered()).is_equal(2)
	assert_bool(cannon.readout().visible).is_true()
	assert_str(cannon.readout().title_text()).is_equal(cannon.hulks[2].name.to_upper())
	assert_array(_cues).contains([&"cannon_hover"])


## Bug (owner, 2026-12-13): the cannon locked up on entry. The full-screen
## cannon swallowed mouse events as GUI input, so with the mouse captured
## nothing moved and nothing fired. These go through the real input path.
func test_mothership_cannon_real_mouse_motion_moves_the_aim() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(40, -10)
	motion.position = Vector2(480, 270)
	Input.parse_input_event(motion)
	await _frames(2)
	var expected: Vector2 = Vector2(40, -10) * screen.cannon_def.sensitivity * cannon._window_to_game()
	assert_vector(cannon.aim.aim).is_equal_approx(expected, Vector2(0.01, 0.01))


func test_mothership_cannon_real_mouse_button_charges() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	screen.cannon_def.hold_seconds = 5.0
	cannon.aim.aim = cannon.aim.positions[1]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(480, 270)
	Input.parse_input_event(click)
	await _frames(4)
	assert_int(cannon.aim.locked).is_equal(1)
	assert_float(cannon.aim.charge).is_greater(0.0)
	click = click.duplicate()
	click.pressed = false
	Input.parse_input_event(click)
	await _frames(2)
	assert_float(cannon.aim.charge).is_equal(0.0)


func test_mothership_cannon_letting_go_early_resets_and_stays() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	screen.cannon_def.hold_seconds = 5.0
	cannon.aim.aim = cannon.aim.positions[1]
	_runner.simulate_action_press("fire")
	await _frames(6)
	assert_float(cannon.aim.charge).is_greater(0.0)
	_runner.simulate_action_release("fire")
	await _frames(2)
	assert_float(cannon.aim.charge).is_equal(0.0)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_array(_cues).contains([&"cannon_charge", &"cannon_release"])


func test_mothership_cannon_hold_fires_and_launches_a_new_part_of_that_hulk() -> void:
	var screen: MothershipScreen = await _start()
	var target: HulkDef = _offer()[2]
	await TestCannon.fire(_runner, screen, 2)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_str(Session.hulk.name).is_equal(target.name)
	assert_int(Session.hulk.level_seed).is_equal(target.for_launch(0).level_seed)
	assert_str(_main.raid().level.hulk.name).is_equal(target.name)
	assert_array(_cues).contains([&"cannon_fire", &"ship_launch"])
	assert_bool(_disk().run_in_progress).is_true()
	assert_int(_disk().launches).is_equal(1)


func test_mothership_launch_button_on_loadout_opens_the_launch_tab() -> void:
	var screen: MothershipScreen = await _start()
	(screen.loadout_tab().get_node("Launch") as Button).pressed.emit()
	await _ticks(1)
	assert_int(screen.tab).is_equal(MothershipScreen.Tab.LAUNCH)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_flow_death_goes_home_to_the_mothership() -> void:
	await _start()
	await TestCannon.fire(_runner, _main.mothership_screen())
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_main.mothership_screen()).is_not_null()
	assert_object(_main.pod_screen()).is_null()


func test_flow_extraction_goes_through_the_pod_screen_home() -> void:
	await _start(null, true)
	await TestCannon.fire(_runner, _main.mothership_screen())
	await _extract()
	assert_object(_main.pod_screen()).is_not_null()
	_main.pod_screen().try_launch()
	await _ticks(2)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(_main.mothership_screen()).is_not_null()


func test_flow_f8_switches_the_raid_to_the_test_level() -> void:
	await _start(null, true)
	await TestCannon.fire(_runner, _main.mothership_screen())
	var first: RaidLevel = _main.raid()
	await _press("debug_test_level")
	assert_object(_main.raid()).is_not_same(first)
	assert_bool(_main.raid().generated).is_false()
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)

# --- LOADOUT ---


func test_mothership_loadout_opens_on_your_gear_with_a_gun() -> void:
	var screen: MothershipScreen = await _start(_profile(100, true))
	assert_bool(screen.loadout.freebie).is_false()
	assert_str(LaunchTab.summary(screen.loadout, screen)).contains("RIFLE")


func test_mothership_loadout_opens_on_the_freebie_without_a_gun() -> void:
	var screen: MothershipScreen = await _start(_profile(100, false))
	assert_bool(screen.loadout.freebie).is_true()
	assert_bool(screen.loadout.cart.locked).is_true()


func test_mothership_loadout_freebie_toggle_locks_the_quartermaster() -> void:
	var screen: MothershipScreen = await _start(_profile(500, true))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.buy(Quartermaster.Supply.STIM)
	tab.set_freebie(true)
	assert_bool(screen.loadout.cart.locked).is_true()
	assert_int(screen.loadout.cart.cost()).is_equal(0)
	tab.buy(Quartermaster.Supply.STIM)
	assert_int(screen.loadout.cart.cost()).is_equal(0)
	assert_str(tab.message_text()).contains("locked")
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_loadout_your_gear_without_a_gun_is_refused() -> void:
	var screen: MothershipScreen = await _start(_profile(500, false))
	screen.loadout_tab().set_freebie(false)
	assert_bool(screen.loadout.freebie).is_true()
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_loadout_buy_and_sell_move_the_total() -> void:
	var screen: MothershipScreen = await _start(_profile(500, true))
	var tab: LoadoutTab = screen.loadout_tab()
	var def: MothershipDef = screen.mothership_def
	tab.buy(Quartermaster.Supply.STIM)
	tab.buy(Quartermaster.Supply.GRENADE)
	assert_int(screen.loadout.cart.cost()).is_equal(def.stim_price + def.grenade_price)
	tab.sell(Quartermaster.Supply.STIM)
	assert_int(screen.loadout.cart.cost()).is_equal(def.grenade_price)
	assert_array(_cues).contains([&"vend_buy"])
	assert_int(Session.profile.bit_pool.bits).is_equal(500)


func test_mothership_loadout_cart_cannot_pass_the_pool() -> void:
	var screen: MothershipScreen = await _start(_profile(50, true))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.buy(Quartermaster.Supply.STIM)
	tab.buy(Quartermaster.Supply.STIM)
	assert_int(screen.loadout.cart.stims).is_equal(1)
	assert_str(tab.message_text()).contains("Not enough bits")
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_loadout_launch_pays_and_takes_the_supplies() -> void:
	var screen: MothershipScreen = await _start(_profile(200, true), true)
	screen.loadout_tab().buy(Quartermaster.Supply.STIM)
	var price: int = screen.mothership_def.stim_price
	await TestCannon.fire(_runner, screen)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_int(Session.profile.bit_pool.bits).is_equal(200 - price)
	assert_int(_main.run_kit.stims).is_equal(1)
	assert_str(_main.run_kit.weapon_ids[0]).is_equal("rifle")
	assert_int(_disk().bit_pool.bits).is_equal(200 - price)


func test_mothership_loadout_cart_resets_after_a_run() -> void:
	var screen: MothershipScreen = await _start(_profile(500, true))
	screen.loadout_tab().buy(Quartermaster.Supply.GRENADE)
	await TestCannon.fire(_runner, screen)
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	var home: MothershipScreen = _main.mothership_screen()
	assert_int(home.loadout.cart.cost()).is_equal(0)
	assert_int(home.loadout.cart.grenades).is_equal(0)


func test_mothership_loadout_list_shows_the_gun_on_then_the_stash_guns() -> void:
	var screen: MothershipScreen = await _start(
		_profile(0, true, ["shotgun", "scrap_plating", "smg"])
	)
	var tab: LoadoutTab = screen.loadout_tab()
	tab.guns[0].gun_cell().pressed.emit()
	await _ticks(1)
	assert_array(
		tab.fits.rows().map(
			func(row: LoadoutCell) -> String:
				return row.choice.item_id,
		)
	).contains_exactly(["rifle", "shotgun", "smg"])


func test_mothership_loadout_list_keys_swap_and_autosave() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun"]))
	screen.loadout_tab().pick(LoadoutPlace.gun(0))
	await _press("ui_down")
	await _press("ui_accept")
	assert_str(Session.profile.guns[0].item_id).is_equal("shotgun")
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_array(_cues).contains([&"equip"])
	var disk: Profile = _disk()
	assert_str(disk.guns[0].item_id).is_equal("shotgun")
	assert_int(disk.stash.count_of("rifle")).is_equal(1)


func _yellow(row: LoadoutCell) -> bool:
	return (row.get_theme_stylebox("normal") as StyleBoxFlat).border_color == UiStyle.BRAND


func test_mothership_loadout_list_nothing_on_has_no_yellow_row() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun", "smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(1))
	assert_int(tab.fits.rows().size()).is_equal(2)
	assert_bool(tab.fits.rows().any(_yellow)).is_false()


func test_mothership_loadout_list_only_the_gun_on_is_yellow() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun", "smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	await _press("ui_down")
	assert_int(tab.focus_row).is_equal(1)
	assert_array(tab.fits.rows().map(_yellow)).is_equal([true, false, false])


func test_mothership_loadout_list_taking_off_leaves_no_yellow_row() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun", "smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(1))
	tab.choose(0)
	assert_bool(_yellow(tab.fits.rows()[0])).is_true()
	tab.choose(0)
	assert_bool(tab.fits.rows().any(_yellow)).is_false()


func test_mothership_loadout_list_first_key_lands_on_the_top_row() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun", "smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(1))
	await _press("ui_down")
	assert_int(tab.focus_row).is_equal(0)


## Playtest bug: a list rebuilt at the same length lost its scroll range.
func test_mothership_loadout_list_still_scrolls_after_a_change() -> void:
	var ids: Array[String] = []
	for k: int in 14:
		ids.append("shotgun")
	var screen: MothershipScreen = await _start(_profile(0, true, ids))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	await _ticks(3)
	tab.refresh()
	await _ticks(3)
	var scroll := tab.fits.get_node("Box/Scroll") as ScrollContainer
	scroll.scroll_vertical = 100
	await _ticks(3)
	assert_int(scroll.scroll_vertical).is_equal(100)


func test_mothership_loadout_list_keys_scroll_to_the_row() -> void:
	var ids: Array[String] = []
	for k: int in 14:
		ids.append("shotgun")
	var screen: MothershipScreen = await _start(_profile(0, true, ids))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	for k: int in 10:
		await _press("ui_down")
	# The list scrolls once it is laid out, which takes drawn frames, not ticks.
	for k: int in 4:
		await get_tree().process_frame
	var row: Rect2 = tab.fits.rows()[tab.focus_row].get_global_rect()
	var view: Rect2 = (tab.fits.get_node("Box/Scroll") as Control).get_global_rect()
	assert_int(tab.focus_row).is_equal(10)
	assert_bool(view.grow(1.0).encloses(Rect2(view.position.x, row.position.y, 1, row.size.y))).is_true()


## Draft 40: the second slot takes a gun from the stash, and can be emptied.
func test_mothership_loadout_second_slot_equips_then_empties() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun"]))
	var tab: LoadoutTab = screen.loadout_tab()
	assert_str(tab.guns[1].gun_cell().text).is_equal("EMPTY")
	tab.pick(LoadoutPlace.gun(1))
	tab.choose(0)
	assert_str(Session.profile.guns[1].item_id).is_equal("shotgun")
	assert_str(tab.guns[1].title()).contains("SHOTGUN")
	assert_str(LaunchTab.summary(screen.loadout, screen)).starts_with("RIFLE · SHOTGUN")
	assert_str(_disk().guns[1].item_id).is_equal("shotgun")
	tab.choose(0)
	assert_object(Session.profile.guns[1]).is_null()
	assert_int(Session.profile.stash.count_of("shotgun")).is_equal(1)


func test_mothership_loadout_esc_puts_the_box_down_without_change() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	await _press("ui_cancel")
	assert_object(tab.selected).is_null()
	assert_str(tab.fits.heading()).is_equal("YOUR TOTALS")
	assert_str(Session.profile.guns[0].item_id).is_equal("rifle")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_mothership_loadout_list_with_no_guns_says_so() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	assert_array(tab.fits.rows()).is_empty()
	assert_str(tab.fits.text()).contains("No other guns")


func test_mothership_loadout_equip_from_the_freebie_switches_to_your_gear() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	tab.choose(0)
	assert_bool(screen.loadout.freebie).is_false()
	assert_str(Session.profile.guns[0].item_id).is_equal("smg")
	assert_int(Session.profile.stash.used()).is_equal(0)


## Draft 58: nothing covers the screen now, so the tab keys work with a box
## picked, though the tabs no longer show their numbers.
func test_mothership_number_keys_change_tab_with_a_box_picked() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["shotgun"]))
	screen.loadout_tab().pick(LoadoutPlace.gun(0))
	await _press("mothership_tab_3")
	assert_int(screen.tab).is_equal(MothershipScreen.Tab.COMMS)


func test_mothership_tabs_show_no_numbers() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true))
	for button: Node in screen.find_children("*", "Button", true, false):
		for label: String in ["LOADOUT", "STASH", "COMMS"]:
			if (button as Button).text.ends_with(label):
				assert_str((button as Button).text).is_equal(label)

# --- STASH ---


func test_mothership_stash_has_no_recycler() -> void:
	var screen: MothershipScreen = await _start(_profile(10, false, ["smg"]))
	await _press("mothership_tab_2")
	await _press("pod_recycle")
	assert_bool(screen.is_modal_open()).is_false()
	assert_int(Session.profile.stash.used()).is_equal(1)
	assert_int(Session.profile.bit_pool.bits).is_equal(10)


## Draft 64: click, then SELL, without going to a shop.
func test_mothership_stash_sells_what_is_picked() -> void:
	var screen: MothershipScreen = await _start(_profile(10, false, ["smg", "scrap_plating"]))
	screen.show_tab(MothershipScreen.Tab.STASH)
	var tab: StashTab = screen.stash_tab()
	tab.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	(tab.get_node("Sell") as Button).pressed.emit()
	var paid: int = GameData.catalog().item("smg").recycle_bits
	assert_int(Session.profile.bit_pool.bits).is_equal(10 + paid)
	assert_int(_disk().stash.used()).is_equal(1)
	assert_array(_cues).contains([&"shop_sell"])


func test_mothership_stash_story_item_refused_while_quest_open() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["flight_recorder"]))
	screen.show_tab(MothershipScreen.Tab.STASH)
	var tab: StashTab = screen.stash_tab()
	tab.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	assert_dict(tab.sort.selected).is_empty()
	assert_array(_cues).contains([&"shop_refuse"])


func test_mothership_stash_spares_ask_first_and_cancel_sells_nothing() -> void:
	var profile: Profile = _profile(0, false)
	ProfileDebug.add_item(profile, "scrap_plating", 500, GameData.catalog())
	var screen: MothershipScreen = await _start(profile)
	screen.show_tab(MothershipScreen.Tab.STASH)
	var tab: StashTab = screen.stash_tab()
	tab.ask_spares()
	assert_bool(screen.is_modal_open()).is_true()
	await _press("ui_cancel")
	assert_bool(screen.is_modal_open()).is_false()
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_equal(500)
	tab.ask_spares()
	await _press("ui_accept")
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_less(500)
	assert_int(Session.profile.bit_pool.bits).is_greater(0)


func test_mothership_loadout_rebuilds_the_last_kit() -> void:
	var profile: Profile = _profile(500, false, ["rifle"])
	profile.last_kit = LastKit.from_dict(
		{ "guns": [{ "id": "rifle" }], "stims": 1 },
		GameData.catalog(),
	)
	var screen: MothershipScreen = await _start(profile)
	var button: Button = screen.loadout_tab().get_node("LastKit")
	assert_bool(button.visible).is_true()
	button.pressed.emit()
	assert_str(_disk().guns[0].item_id).is_equal("rifle")
	assert_bool(screen.loadout.freebie).is_false()
	assert_int(screen.loadout.cart.stims).is_equal(1)
	assert_bool(button.visible).is_false()
	assert_array(_cues).contains([&"equip"])

# --- selling in an NPC's SHOP (Draft 60; the recycler was on STASH before) ---


## Lee's shop, on the SELL side.
func _sell_side(screen: MothershipScreen) -> ShopPanel:
	screen.show_tab(MothershipScreen.Tab.COMMS)
	screen.comms_tab().show_npc("chief_engineer_lee")
	screen.comms_tab().show_sub(CommsTab.Sub.SHOP)
	screen.comms_tab().shop.show_side(true)
	return screen.comms_tab().shop


func test_mothership_shop_sell_pays_full_value_and_autosaves() -> void:
	var screen: MothershipScreen = await _start(_profile(10, false, ["smg", "scrap_plating"]))
	var shop: ShopPanel = _sell_side(screen)
	shop.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	(shop.find_child("Sell", true, false) as Button).pressed.emit()
	var paid: int = GameData.catalog().item("smg").recycle_bits
	assert_int(Session.profile.bit_pool.bits).is_equal(10 + paid)
	assert_int(Session.profile.stash.used()).is_equal(1)
	assert_array(_cues).contains([&"shop_sell"])
	assert_int(_disk().bit_pool.bits).is_equal(10 + paid)
	assert_int(_disk().stash.used()).is_equal(1)


func test_mothership_shop_clear_sells_nothing() -> void:
	var screen: MothershipScreen = await _start(_profile(10, false, ["smg"]))
	var shop: ShopPanel = _sell_side(screen)
	shop.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	shop.clear_pick()
	assert_bool((shop.find_child("Sell", true, false) as Button).disabled).is_true()
	shop.sell_picked()
	assert_int(Session.profile.stash.used()).is_equal(1)
	assert_int(Session.profile.bit_pool.bits).is_equal(10)


func test_mothership_shop_story_item_refused_while_quest_open() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["flight_recorder"]))
	var shop: ShopPanel = _sell_side(screen)
	shop.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	shop.sell_picked()
	assert_int(Session.profile.stash.count_of("flight_recorder")).is_equal(1)
	assert_str(screen.comms_tab().news_text()).contains("Story items")
	assert_array(_cues).contains([&"shop_refuse"])


func test_mothership_shop_takes_a_spare_story_item_after_the_quest() -> void:
	var profile: Profile = _profile(0, false, ["flight_recorder"])
	profile.quests[QUEST_ID] = "done"
	var screen: MothershipScreen = await _start(profile)
	var shop: ShopPanel = _sell_side(screen)
	shop.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	shop.sell_picked()
	assert_int(Session.profile.stash.used()).is_equal(0)
	assert_int(Session.profile.bit_pool.bits).is_equal(0)


func test_mothership_shop_sale_lets_claims_in() -> void:
	var ids: Array[String] = ["smg"]
	while ids.size() < 60:
		ids.append("scrap_plating")
	var profile: Profile = _profile(0, false, ids)
	profile.claims.append(PodSlot.make(profile.take_uid(), "rifle", 1))
	var screen: MothershipScreen = await _start(profile)
	assert_int(Session.profile.claims.size()).is_equal(1)
	var shop: ShopPanel = _sell_side(screen)
	shop.grid().slot_clicked.emit(Session.profile.stash.slots[0].uid, false)
	shop.sell_picked()
	assert_array(Session.profile.claims).is_empty()
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_array(_disk().claims).is_empty()
	assert_str(screen.comms_tab().news_text()).contains("RIFLE")


func test_mothership_opening_settles_claims_and_saves() -> void:
	var profile: Profile = _profile(0, false, ["scrap_plating"])
	profile.claims.append(PodSlot.make(profile.take_uid(), "rifle", 1))
	await _start(profile)
	assert_array(Session.profile.claims).is_empty()
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_int(_disk().stash.count_of("rifle")).is_equal(1)

# --- COMMS ---


func test_mothership_comms_shows_gideon_and_his_quest() -> void:
	var screen: MothershipScreen = await _start()
	await _press("mothership_tab_3")
	var tab: CommsTab = screen.comms_tab()
	assert_str(tab.npc.name).is_equal("Bay Boss Gideon")
	assert_str(tab.quest.id).is_equal(QUEST_ID)
	assert_str(tab.line_text()).is_equal(tab.quest.line_open)


func test_mothership_comms_dot_shows_when_a_hand_in_is_ready() -> void:
	var empty: MothershipScreen = await _start()
	assert_bool(empty.get_node("Tabs/List/Comms/Dot").visible).is_false()
	_main.queue_free()
	await _ticks(2)
	var ready: MothershipScreen = await _start(_profile(0, false, ["flight_recorder"]))
	assert_bool(ready.get_node("Tabs/List/Comms/Dot").visible).is_true()


func test_mothership_comms_hand_in_pays_and_saves() -> void:
	var screen: MothershipScreen = await _start(_profile(40, false, ["flight_recorder"]))
	await _press("mothership_tab_3")
	var tab: CommsTab = screen.comms_tab()
	assert_str(tab.line_text()).is_equal(tab.quest.line_ready)
	tab.hand_in()
	assert_int(Session.profile.bit_pool.bits).is_equal(290)
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_int(Session.profile.stash.count_of("flight_recorder")).is_equal(0)
	assert_array(_cues).contains([&"quest_complete"])
	assert_str(tab.news_text()).contains("250 bits")
	assert_str(tab.line_text()).is_equal(tab.quest.line_done)
	var disk: Profile = _disk()
	assert_str(disk.quests[QUEST_ID]).is_equal("done")
	assert_int(disk.bit_pool.bits).is_equal(290)


func test_mothership_comms_hand_in_without_the_item_is_refused() -> void:
	var screen: MothershipScreen = await _start(_profile(40, false))
	screen.comms_tab().hand_in()
	assert_int(Session.profile.bit_pool.bits).is_equal(40)
	assert_str(Session.profile.quests[QUEST_ID]).is_equal("active")
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_comms_hand_in_removes_the_quest_room_from_the_offer() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["flight_recorder"]))
	screen.comms_tab().hand_in()
	for hulk: HulkDef in _offer():
		var level: GeneratedLevel = LevelGenerator.generate(screen.content, hulk)
		assert_bool(level.quest_rooms.has(QUEST_ID)).is_false()


## A new game: the quest is only available (owner feedback 2026-12-11).
func _available_profile() -> Profile:
	var profile: Profile = _profile(0, false)
	profile.quests[QUEST_ID] = QuestRules.AVAILABLE
	return profile


func test_mothership_comms_available_quest_shows_accept_and_the_pitch() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	await _press("mothership_tab_3")
	var tab: CommsTab = screen.comms_tab()
	var button: Button = tab.get_node("Quest/Box/HandIn")
	assert_str(button.text).is_equal("ACCEPT")
	assert_bool(button.disabled).is_false()
	assert_str(tab.line_text()).is_equal(tab.quest.line_available)
	assert_bool(screen.get_node("Tabs/List/Comms/Dot").visible).is_true()


func test_mothership_comms_available_quest_room_is_not_on_the_offer() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	for hulk: HulkDef in _offer():
		var level: GeneratedLevel = LevelGenerator.generate(screen.content, hulk)
		assert_bool(level.quest_rooms.has(QUEST_ID)).is_false()


func test_mothership_comms_accept_plays_its_cue_and_saves() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	await _press("mothership_tab_3")
	var tab: CommsTab = screen.comms_tab()
	(tab.get_node("Quest/Box/HandIn") as Button).pressed.emit()
	await _ticks(1)
	assert_array(_cues).contains([&"quest_accept"])
	assert_str(Session.profile.quests[QUEST_ID]).is_equal(QuestRules.ACTIVE)
	assert_str(_disk().quests[QUEST_ID]).is_equal(QuestRules.ACTIVE)
	assert_str((tab.get_node("Quest/Box/HandIn") as Button).text).is_equal("HAND IN")
	assert_str(tab.line_text()).is_equal(tab.quest.line_open)


func test_mothership_comms_accept_puts_the_quest_room_on_the_offer() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	screen.comms_tab().accept()
	var placed: bool = false
	for hulk: HulkDef in _offer():
		var level: GeneratedLevel = LevelGenerator.generate(screen.content, hulk)
		placed = placed or level.quest_rooms.has(QUEST_ID)
	assert_bool(placed).is_true()


func test_mothership_comms_available_quest_cannot_be_handed_in() -> void:
	var profile: Profile = _available_profile()
	var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), "flight_recorder", 1)]
	profile.stash.store(kept)
	var screen: MothershipScreen = await _start(profile)
	screen.comms_tab().hand_in()
	assert_int(Session.profile.stash.count_of("flight_recorder")).is_equal(1)
	assert_array(_cues).contains([&"kit_deny"])


## The whole quest: find the recorder in a raid (F6 stands in for the black-box
## room), bring it home, hand it in, reload the slot: done and paid.
func test_flow_full_quest_hand_in_survives_a_reload() -> void:
	await _start(_profile(0, false), true)
	await TestCannon.fire(_runner, _main.mothership_screen())
	await _press("debug_quest_item")
	await _extract()
	_main.pod_screen().try_launch()
	await _ticks(2)
	var screen: MothershipScreen = _main.mothership_screen()
	assert_int(Session.profile.stash.count_of("flight_recorder")).is_equal(1)
	await _press("mothership_tab_3")
	screen.comms_tab().hand_in()
	var disk: Profile = _disk()
	assert_str(disk.quests[QUEST_ID]).is_equal("done")
	assert_int(disk.stash.count_of("rifle")).is_equal(1)
	assert_int(disk.stash.count_of("flight_recorder")).is_equal(0)
	Session.use_profile(disk)
	assert_bool(Session.level_content().done_quests.has(QUEST_ID)).is_true()


## Owner feedback 2026-12-11: hovering an item shows its flavour second, and a
## weapon's flavour replaces the old "Equip it on LOADOUT" line.
func test_mothership_stash_hover_shows_the_weapons_flavour_second() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["shotgun"]))
	await _press("mothership_tab_2")
	var tab: StashTab = screen.stash_tab()
	tab.grid().cell_hovered.emit(0)
	var lines: PackedStringArray = tab.info_text().split("\n")
	assert_str(lines[1]).contains(GameData.catalog().item("shotgun").flavour)
	assert_str(tab.info_text()).not_contains("Equip it on LOADOUT")


func test_mothership_stash_hover_shows_a_parts_flavour_then_its_value() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["scrap_plating"]))
	await _press("mothership_tab_2")
	var tab: StashTab = screen.stash_tab()
	tab.grid().cell_hovered.emit(0)
	var lines: PackedStringArray = tab.info_text().split("\n")
	assert_str(lines[1]).contains(GameData.catalog().item("scrap_plating").flavour)
	assert_str(lines[2]).starts_with("Sells for")


func test_mothership_loadout_gun_title_names_only_the_gun() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true))
	assert_str(screen.loadout_tab().guns[0].title()).is_equal("WEAPON 1  ·  RIFLE")


func test_mothership_loadout_freebie_title_says_you_keep_the_smg() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true))
	screen.loadout_tab().set_freebie(true)
	var title: String = screen.loadout_tab().guns[0].title()
	assert_str(title).contains("SMG").contains("yours if you extract")


## F9 (dev): a ready-made profile is applied, saved and shown on the same tab.
func test_mothership_debug_panel_sets_the_profile_and_saves_it() -> void:
	var screen: MothershipScreen = await _start()
	screen.show_tab(MothershipScreen.Tab.STASH)
	await _press("debug_profile")
	assert_bool(_main.debug_panel().visible).is_true()
	assert_bool(_main.debug_panel().press("RICH")).is_true()
	await _ticks(2)
	assert_int(_disk().bit_pool.bits).is_equal(10000)
	assert_int(_main.mothership_screen().tab).is_equal(MothershipScreen.Tab.STASH)
	assert_str(_main.debug_panel().status_text()).is_equal("Profile set to RICH")


func test_mothership_debug_panel_steps_a_quest_and_restores_a_snapshot() -> void:
	await _start(_profile(50, false))
	_main.debug_panel().state_path = _root.path_join("snapshot.json")
	_main.debug_panel().press("QUICK SAVE")
	_main.debug_panel().press("STATE: ACTIVE")
	await _ticks(2)
	assert_str(_disk().quests[QUEST_ID]).is_equal(QuestRules.DONE)
	_main.debug_panel().state_path = _root.path_join("snapshot.json")
	_main.debug_panel().press("QUICK LOAD")
	await _ticks(2)
	assert_str(_disk().quests[QUEST_ID]).is_equal(QuestRules.ACTIVE)


func test_mothership_debug_panel_esc_closes_it_not_the_mothership() -> void:
	await _start()
	await _press("debug_profile")
	await _press("ui_cancel")
	assert_bool(_main.debug_panel().visible).is_false()
	assert_object(_main.mothership_screen()).is_not_null()


## Background music: space aboard the mothership; with the entry off (no
## insertion crash), the raid music starts as the raid opens.
func test_flow_music_space_at_home_hulk_in_the_raid() -> void:
	var screen: MothershipScreen = await _start()
	assert_str(_main.music.current).is_equal("space")
	await TestCannon.fire(_runner, screen)
	# The entry is off here, so there is no crash to wait for: it starts now.
	assert_str(_main.music.current).is_equal("raid")


## Draft 53: gear goes on from the stash, comes off, and is saved each time.
func test_mothership_loadout_gear_is_worn_then_taken_off() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["helmet_rare", "smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.body.cell(0).pressed.emit()
	assert_int(tab.fits.rows().size()).is_equal(1)
	tab.choose(0)
	assert_str(Session.profile.gear[0].item_id).is_equal("helmet_rare")
	assert_str(_disk().gear[0].item_id).is_equal("helmet_rare")
	assert_int(Session.profile.stash.count_of("helmet_rare")).is_equal(0)
	assert_array(_cues).contains([&"equip"])
	tab.describe(LoadoutPlace.gear(0))
	assert_str(tab.message_text()).contains("oxygen")
	tab.choose(0)
	assert_object(_disk().gear[0]).is_null()
	assert_int(Session.profile.stash.count_of("helmet_rare")).is_equal(1)


func test_mothership_loadout_shut_socket_is_refused_and_an_open_one_lists() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["heart_common"]))
	var tab: LoadoutTab = screen.loadout_tab()
	assert_str(tab.body.cell(6).text).is_equal("SHUT")
	tab.pick(LoadoutPlace.gear(6))
	assert_object(tab.selected).is_null()
	assert_str(tab.message_text()).contains("Doctor")
	assert_array(_cues).contains([&"kit_deny"])
	tab.pick(LoadoutPlace.gear(0))
	assert_array(tab.fits.rows()).is_empty()
	tab.pick(LoadoutPlace.gear(4))
	assert_int(tab.fits.rows().size()).is_equal(1)


## Picking a gun box after a gear one lists guns.
func test_mothership_loadout_gun_box_after_gear_picks_a_gun() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["helmet_rare", "smg"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gear(0))
	tab.pick(LoadoutPlace.gun(1))
	tab.choose(0)
	assert_str(Session.profile.guns[1].item_id).is_equal("smg")
	assert_object(Session.profile.gear[0]).is_null()


## Draft 58: a mod is fitted, moved by dragging, and taken off by dropping it on
## the list.
func test_mothership_loadout_mod_is_fitted_dragged_and_taken_off() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true, ["smg", "scorcher"]))
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(1))
	tab.choose(0)
	tab.pick(LoadoutPlace.mod(0, 0))
	tab.choose(0)
	assert_str(_disk().guns[0].mod_in(0)).is_equal("scorcher")
	assert_array(_cues).contains([&"mod_fit"])
	var from: LoadoutCell = tab.guns[0].mod_cell(0)
	var data: Dictionary = tab.drag_from(from)
	assert_bool(tab.can_drop(tab.guns[1].mod_cell(0), data)).is_true()
	assert_bool(tab.can_drop(tab.body.cell(0), data)).is_false()
	tab.drop(tab.guns[1].mod_cell(0), data)
	assert_str(_disk().guns[1].mod_in(0)).is_equal("scorcher")
	assert_str(_disk().guns[0].mod_in(0)).is_empty()
	tab.drop(null, tab.drag_from(tab.guns[1].mod_cell(0)))
	assert_int(_disk().stash.count_of("scorcher")).is_equal(1)


func test_mothership_loadout_shut_mod_slot_names_who_opens_it() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true))
	screen.loadout_tab().pick(LoadoutPlace.mod(0, 1))
	assert_str(screen.loadout_tab().message_text()).contains("Mabel")
	assert_array(_cues).contains([&"kit_deny"])


## Draft 58: with Mabel's last upgrade, two of a one-handed gun go out together.
func test_mothership_loadout_pair_is_made_and_goes_on_the_raid() -> void:
	var profile: Profile = _profile(0, false, ["smg", "smg"])
	profile.unlocks["gun_dual_wield"] = 1
	var screen: MothershipScreen = await _start(profile)
	var tab: LoadoutTab = screen.loadout_tab()
	tab.pick(LoadoutPlace.gun(0))
	tab.choose(0)
	tab.pick(LoadoutPlace.off_hand(0))
	tab.choose(0)
	assert_array(_cues).contains([&"gun_pair"])
	assert_object(_disk().guns[0].off_hand).is_not_null()
	await TestCannon.fire(_runner, screen)
	assert_object(_main.raid().player.armament.off_hand_in(0)).is_not_null()
