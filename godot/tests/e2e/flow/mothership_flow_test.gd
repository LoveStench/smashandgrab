extends GdUnitTestSuite
## The mothership through Main (Stage 5 steps 5-6, Drafts 32, 67 and 69): the ship
## and the ways to and from its rooms, the LAUNCH BAY (the kit, supplies, the stash
## and selling, what hulks are out there), the rooms (hand-in, claims) and the
## cannon (hold to fire and Esc). Also the game flow it sits in. What the ship says
## after a run is tested in ship_hub_flow_test. Generated levels; saves go to a
## scratch folder.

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


## The same, gone on to the LAUNCH BAY.
func _start_bay(profile: Profile = null, invulnerable: bool = false) -> MothershipScreen:
	var screen: MothershipScreen = await _start(profile, invulnerable)
	screen.show_place(MothershipScreen.Place.LOAD_UP, false)
	return screen


func _disk() -> Profile:
	return _store.load_profile(1)


func _extract() -> void:
	var raid: RaidLevel = _main.raid()
	TestRaids.leave(raid)
	await _ticks(70)
	await _press("interact")

# --- the frame and the flow ---


func test_flow_game_opens_on_the_ship() -> void:
	var screen: MothershipScreen = await _start()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_object(screen).is_not_null()
	assert_int(screen.place).is_equal(MothershipScreen.Place.SHIP)
	assert_bool(screen.hub().visible).is_true()
	assert_bool(screen.load_up().visible).is_false()
	assert_object(_main.raid()).is_null()


func test_flow_mothership_fills_the_screen() -> void:
	var screen: MothershipScreen = await _start()
	assert_vector(screen.size).is_equal(screen.get_viewport_rect().size)


## Draft 69: 1 to 5 open the rooms in the order the ship shows them, from the
## ship, from another room and from the LAUNCH BAY.
func test_mothership_number_keys_open_the_rooms() -> void:
	var screen: MothershipScreen = await _start()
	var rooms: PackedStringArray = screen.rooms()
	assert_int(rooms.size()).is_equal(5)
	assert_str(rooms[3]).is_equal(CrewNews.GIDEON)
	assert_str(rooms[4]).is_equal(RitualDef.KEEPER)
	for k: int in rooms.size():
		await _press("mothership_room_%d" % (k + 1))
		assert_int(screen.place).is_equal(MothershipScreen.Place.CREW)
		assert_str(screen.crew().npc_id).is_equal(rooms[k])
	assert_array(_cues).contains([&"ui_select"])


func test_mothership_enter_on_the_ship_opens_the_launch_bay() -> void:
	var screen: MothershipScreen = await _start()
	await _press("ui_accept")
	assert_int(screen.place).is_equal(MothershipScreen.Place.LOAD_UP)
	assert_object(screen.cannon()).is_null()
	assert_array(_cues).contains([&"ui_select"])


## The places fill the screen and are drawn over the top bar: one that stops the
## mouse leaves BACK TO SHIP dead to clicks (pressed.emit() cannot see that).
func test_mothership_places_let_clicks_through_to_the_top_bar() -> void:
	var screen: MothershipScreen = await _start()
	for pane: Control in [screen.hub(), screen.crew(), screen.load_up()]:
		assert_int(pane.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_mothership_room_click_opens_it_and_back_returns() -> void:
	var screen: MothershipScreen = await _start()
	assert_bool(screen.back_button().visible).is_false()
	screen.hub().room(CrewNews.GIDEON).pressed.emit()
	await _ticks(1)
	assert_bool(screen.crew().visible).is_true()
	assert_bool(screen.hub().visible).is_false()
	assert_str(screen.crew().npc_id).is_equal(CrewNews.GIDEON)
	screen.back_button().pressed.emit()
	assert_int(screen.place).is_equal(MothershipScreen.Place.SHIP)


## Draft 69: the small switcher is in the rooms only; pointing at a square names
## whose it is, and a click goes there.
func test_mothership_switcher_names_and_opens_another_room() -> void:
	var screen: MothershipScreen = await _start()
	assert_bool(screen.switcher().visible).is_false()
	screen.open_room(CrewNews.GIDEON)
	assert_bool(screen.switcher().visible).is_true()
	var square: Button = screen.switcher().square(RitualDef.KEEPER)
	square.mouse_entered.emit()
	assert_str(screen.switcher().whose()).is_equal("Mother Umbra")
	square.pressed.emit()
	assert_str(screen.crew().npc_id).is_equal(RitualDef.KEEPER)
	screen.show_place(MothershipScreen.Place.LOAD_UP)
	assert_bool(screen.switcher().visible).is_false()
	assert_bool(screen.back_button().visible).is_true()


## Draft 67: an arrow brings up the frame, Esc puts it away, and only then does
## Esc leave.
func test_mothership_arrow_keys_bring_a_frame_and_esc_puts_it_away() -> void:
	var screen: MothershipScreen = await _start()
	await _press("ui_down")
	assert_bool(screen.focus().is_on()).is_true()
	await _press("ui_cancel")
	assert_bool(screen.focus().is_on()).is_false()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_mothership_esc_goes_back_to_the_ship() -> void:
	var screen: MothershipScreen = await _start()
	for place: int in [MothershipScreen.Place.CREW, MothershipScreen.Place.LOAD_UP]:
		screen.show_place(place)
		await _press("ui_cancel")
		assert_int(screen.place).is_equal(MothershipScreen.Place.SHIP)
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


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


## LAUNCH (Enter) in the LAUNCH BAY, quick cannon numbers.
func _enter(screen: MothershipScreen) -> CannonScreen:
	TestCannon.quick(screen)
	screen.show_place(MothershipScreen.Place.LOAD_UP, false)
	await _press("ui_accept")
	return screen.cannon()


## What the strip along the bottom says, in small letters.
func _strip(screen: MothershipScreen) -> String:
	return screen.load_up().strip.text().to_lower()


## Clicks row `index` of what fits the box picked.
func _choose(screen: MothershipScreen, index: int) -> void:
	screen.load_up().fits.rows()[index].pressed.emit()


## Clicks slot `index` of the stash.
func _click_stash(screen: MothershipScreen, index: int) -> void:
	screen.load_up().stash.grid().slot_clicked.emit(Session.profile.stash.slots[index].uid, false)


func _sell_picked(screen: MothershipScreen) -> void:
	screen.load_up().strip.sell_button().pressed.emit()


## Draft 69: the board only tells; there is nothing on it to press.
func test_launch_bay_board_names_four_hulks_and_picks_none() -> void:
	var screen: MothershipScreen = await _start_bay(_ritual_profile(2))
	var board: HulkBoard = screen.load_up().hulks
	assert_int(board.lines().size()).is_equal(4)
	for k: int in 4:
		var hulk: HulkDef = screen.hulks()[k]
		assert_str(board.lines()[k].text_shown()).contains(hulk.name)
		assert_str(board.lines()[k].text_shown()).contains(hulk.difficulty.name)
	assert_str(board.clock_text()).starts_with("new in ")
	assert_array(board.find_children("*", "BaseButton", true, false)).is_empty()
	assert_str(screen.load_up().launch_button().note).is_equal(LoadUp.LAUNCH_NOTE)


func test_launch_bay_board_marks_the_quest_until_its_item_is_held() -> void:
	var screen: MothershipScreen = await _start_bay()
	assert_str(_board_text(screen)).contains("Quest")
	ProfileDebug.add_item(Session.profile, "flight_recorder", 1, GameData.catalog())
	screen.load_up().refresh()
	assert_str(_board_text(screen)).not_contains("Quest")


func _board_text(screen: MothershipScreen) -> String:
	var words := PackedStringArray()
	for line: HulkBoard.Line in screen.load_up().hulks.lines():
		words.append(line.text_shown())
	return "\n".join(words)


## Drafts 68 and 69: the cannon names the prize and says what it does.
func test_cannon_readout_says_what_the_prize_does() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	for k: int in cannon.hulks.size():
		cannon.aim.aim = cannon.aim.positions[k]
		await _frames(2)
		var prize: PrizeDef = screen.content.prizes.prizes[cannon.hulks[k].prize]
		assert_str("\n".join(cannon.readout().tip_texts())).contains(prize.tip)


## Draft 69: you pick in the cannon only; it opens facing the hulk flown to last.
func test_cannon_faces_the_hulk_flown_to_last() -> void:
	var screen: MothershipScreen = await _start()
	var last: HulkDef = screen.hulks()[2]
	Session.profile.last_hulk = last.level_seed
	var cannon: CannonScreen = await _enter(screen)
	await _frames(2)
	assert_str(cannon.hulks[cannon.hovered()].name).is_equal(last.name)


## The offer changes while you look: the list changes too, and says so.
func test_launch_bay_hulks_change_while_you_look() -> void:
	Session.clock_override = 1_000_000
	var screen: MothershipScreen = await _start_bay()
	var was: int = screen.hulks()[0].level_seed
	Session.clock_override += Session.offer_def().small_window_seconds
	await _frames(3)
	assert_int(screen.hulks()[0].level_seed).is_not_equal(was)
	assert_str(_strip(screen)).contains("new hulks are in")
	assert_array(_cues).contains([&"shop_restock"])


## Draft 59: the altar is shut until Mother Umbra's first quest.
func test_altar_is_shut_until_umbra_opens_it() -> void:
	var screen: MothershipScreen = await _start(_profile(250, false))
	screen.open_room(RitualDef.KEEPER)
	screen.crew().altar_button().pressed.emit()
	assert_object(screen.altar()).is_null()
	assert_str(screen.crew().line_text()).contains("Not yet, child")
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_launch_enter_opens_the_cannon_with_the_offer() -> void:
	var screen: MothershipScreen = await _start()
	var cannon: CannonScreen = await _enter(screen)
	assert_object(cannon).is_not_null()
	assert_int(cannon.hulks.size()).is_equal(4)
	assert_bool(cannon.hulks[0].is_event).is_true()
	assert_bool(screen.load_up().visible).is_false()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_array(_cues).contains([&"cannon_enter"])


func test_mothership_launch_enter_refused_when_the_cart_is_over_the_pool() -> void:
	var screen: MothershipScreen = await _start(_profile(0, true))
	screen.loadout.cart.bits = 1000
	screen.loadout.cart.stims = 5
	screen.enter_cannon()
	assert_object(screen.cannon()).is_null()
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_cannon_esc_goes_back_to_load_up() -> void:
	var screen: MothershipScreen = await _start()
	await _enter(screen)
	await _press("ui_cancel")
	await _ticks(1)
	assert_object(screen.cannon()).is_null()
	assert_bool(screen.load_up().visible).is_true()
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)
	assert_int(screen.place).is_equal(MothershipScreen.Place.LOAD_UP)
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
	# It opens facing a hulk, not at zero.
	var from: Vector2 = cannon.aim.aim
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(40, -10)
	motion.position = Vector2(480, 270)
	Input.parse_input_event(motion)
	await _frames(2)
	var expected: Vector2 = Vector2(40, -10) * screen.cannon_def.sensitivity * cannon._window_to_game()
	assert_vector(cannon.aim.aim - from).is_equal_approx(expected, Vector2(0.01, 0.01))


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


func test_launch_bay_launch_button_opens_the_cannon() -> void:
	var screen: MothershipScreen = await _start_bay()
	TestCannon.quick(screen)
	screen.load_up().launch_button().pressed.emit()
	await _ticks(1)
	assert_object(screen.cannon()).is_not_null()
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

# --- the LAUNCH BAY: the kit ---


func test_mothership_loadout_opens_on_your_gear_with_a_gun() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(100, true))
	assert_bool(screen.loadout.freebie).is_false()
	assert_str(screen.load_up().kit.guns[0].title()).contains("RIFLE")


func test_mothership_loadout_opens_on_the_freebie_without_a_gun() -> void:
	var screen: MothershipScreen = await _start(_profile(100, false))
	assert_bool(screen.loadout.freebie).is_true()
	assert_bool(screen.loadout.cart.locked).is_true()


func test_mothership_loadout_freebie_toggle_locks_the_quartermaster() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(500, true))
	var desk: LoadUp = screen.load_up()
	desk.supplies.buy(Quartermaster.Supply.STIM)
	desk.kit.set_freebie(true)
	assert_bool(screen.loadout.cart.locked).is_true()
	assert_int(screen.loadout.cart.cost()).is_equal(0)
	assert_str(desk.supplies.total_text()).is_equal("FREE")
	assert_bool((desk.supplies.get_node("Plus0") as Button).visible).is_false()
	desk.kit.pick(LoadoutPlace.gun(0))
	assert_object(desk.kit.selected).is_null()
	assert_str(_strip(screen)).contains("nothing extra")
	assert_array(_cues).contains([&"kit_deny"])


## Draft 67: you may look at your own gear with no gun; LAUNCH says why not.
func test_mothership_loadout_your_gear_without_a_gun_blocks_launch() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(500, false))
	var desk: LoadUp = screen.load_up()
	desk.kit.set_freebie(false)
	assert_bool(desk.launch_button().disabled).is_true()
	assert_str(desk.launch_button().reason).is_equal(MothershipScreen.NO_GUN)
	desk.launch()
	assert_object(screen.cannon()).is_null()
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_loadout_buy_and_sell_move_the_total() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(500, true))
	var def: MothershipDef = screen.mothership_def
	screen.load_up().supplies.buy(Quartermaster.Supply.STIM)
	screen.load_up().supplies.buy(Quartermaster.Supply.GRENADE)
	assert_int(screen.loadout.cart.cost()).is_equal(def.stim_price + def.grenade_price)
	screen.load_up().supplies.sell(Quartermaster.Supply.STIM)
	assert_int(screen.loadout.cart.cost()).is_equal(def.grenade_price)
	assert_array(_cues).contains([&"vend_buy"])
	assert_int(Session.profile.bit_pool.bits).is_equal(500)


func test_mothership_loadout_cart_cannot_pass_the_pool() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(50, true))
	screen.load_up().supplies.buy(Quartermaster.Supply.STIM)
	screen.load_up().supplies.buy(Quartermaster.Supply.STIM)
	assert_int(screen.loadout.cart.stims).is_equal(1)
	assert_str(_strip(screen)).contains("not enough bits")
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_loadout_launch_pays_and_takes_the_supplies() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(200, true), true)
	screen.load_up().supplies.buy(Quartermaster.Supply.STIM)
	var price: int = screen.mothership_def.stim_price
	await TestCannon.fire(_runner, screen)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_int(Session.profile.bit_pool.bits).is_equal(200 - price)
	assert_int(_main.run_kit.stims).is_equal(1)
	assert_str(_main.run_kit.weapon_ids[0]).is_equal("rifle")
	assert_int(_disk().bit_pool.bits).is_equal(200 - price)


func test_mothership_loadout_cart_resets_after_a_run() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(500, true))
	screen.load_up().supplies.buy(Quartermaster.Supply.GRENADE)
	await TestCannon.fire(_runner, screen)
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	var home: MothershipScreen = _main.mothership_screen()
	assert_int(home.loadout.cart.cost()).is_equal(0)
	assert_int(home.loadout.cart.grenades).is_equal(0)


func test_mothership_loadout_list_shows_the_gun_on_then_the_stash_guns() -> void:
	var screen: MothershipScreen = await _start_bay(
		_profile(0, true, ["shotgun", "scrap_plating", "smg"])
	)
	screen.load_up().kit.guns[0].gun_cell().pressed.emit()
	await _ticks(1)
	assert_array(
		screen
		.load_up()
		.fits
		.rows()
		.map(
			func(row: LoadoutCell) -> String:
				return row.choice.item_id,
		)
	).contains_exactly(["rifle", "shotgun", "smg"])


func test_mothership_loadout_list_swaps_and_autosaves() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	screen.load_up().kit.pick(LoadoutPlace.gun(0))
	_choose(screen, 1)
	assert_str(Session.profile.guns[0].item_id).is_equal("shotgun")
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_array(_cues).contains([&"equip"])
	var disk: Profile = _disk()
	assert_str(disk.guns[0].item_id).is_equal("shotgun")
	assert_int(disk.stash.count_of("rifle")).is_equal(1)


## How many rows say they are what you have on.
func _on_now(screen: MothershipScreen) -> int:
	return screen.load_up().fits.text().count("ON NOW")


func test_mothership_loadout_list_nothing_on_marks_no_row() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	screen.load_up().kit.pick(LoadoutPlace.gun(1))
	assert_int(screen.load_up().fits.rows().size()).is_equal(1)
	assert_int(_on_now(screen)).is_equal(0)


func test_mothership_loadout_list_marks_only_the_gun_on() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun", "smg"]))
	screen.load_up().kit.pick(LoadoutPlace.gun(0))
	assert_int(screen.load_up().fits.rows().size()).is_equal(3)
	assert_int(_on_now(screen)).is_equal(1)


func test_mothership_loadout_list_taking_off_leaves_no_row_marked() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	screen.load_up().kit.pick(LoadoutPlace.gun(1))
	_choose(screen, 0)
	assert_int(_on_now(screen)).is_equal(1)
	_choose(screen, 0)
	assert_int(_on_now(screen)).is_equal(0)


## Playtest bug: a list rebuilt at the same length lost its scroll range.
func test_mothership_loadout_list_still_scrolls_after_a_change() -> void:
	var ids: Array[String] = []
	for k: int in 14:
		ids.append("shotgun")
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ids))
	var tab: KitPanel = screen.load_up().kit
	tab.pick(LoadoutPlace.gun(0))
	await _ticks(3)
	screen.load_up().refresh()
	await _ticks(3)
	var scroll := screen.load_up().fits.get_node("Scroll") as ScrollContainer
	scroll.scroll_vertical = 100
	await _ticks(3)
	assert_int(scroll.scroll_vertical).is_equal(100)


## Draft 40: the second slot takes a gun from the stash, and can be emptied.
## Draft 40: the second slot takes a gun from the stash, and can be emptied.
func test_mothership_loadout_second_slot_equips_then_empties() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	var tab: KitPanel = screen.load_up().kit
	assert_str(tab.guns[1].gun_cell().text).contains("empty")
	tab.pick(LoadoutPlace.gun(1))
	_choose(screen, 0)
	assert_str(Session.profile.guns[1].item_id).is_equal("shotgun")
	assert_str(tab.guns[1].title()).contains("SHOTGUN")
	assert_str(_disk().guns[1].item_id).is_equal("shotgun")
	_choose(screen, 0)
	assert_object(Session.profile.guns[1]).is_null()
	assert_int(Session.profile.stash.count_of("shotgun")).is_equal(1)


func test_mothership_loadout_esc_puts_the_box_down_without_change() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	var tab: KitPanel = screen.load_up().kit
	tab.pick(LoadoutPlace.gun(0))
	await _press("ui_cancel")
	assert_object(tab.selected).is_null()
	assert_int(screen.load_up().side).is_equal(LoadUp.Column.STASH)
	assert_str(Session.profile.guns[0].item_id).is_equal("rifle")
	assert_int(_main.flow.state).is_equal(GameFlow.State.MOTHERSHIP)


func test_mothership_loadout_list_with_no_guns_says_so() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, false))
	screen.load_up().kit.set_freebie(false)
	screen.load_up().kit.pick(LoadoutPlace.gun(0))
	assert_array(screen.load_up().fits.rows()).is_empty()
	assert_str(screen.load_up().fits.text()).contains("Nothing in the stash fits")


func test_launch_bay_totals_open_and_close() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true))
	screen.load_up().toggle_totals()
	assert_str(screen.load_up().fits.heading()).is_equal("YOUR TOTALS")
	screen.load_up().toggle_totals()
	assert_int(screen.load_up().side).is_equal(LoadUp.Column.STASH)


## A double-click in the stash puts it on.
func test_mothership_loadout_equip_from_the_freebie_switches_to_your_gear() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, false, ["smg"]))
	screen.load_up().stash.grid().slot_opened.emit(Session.profile.stash.slots[0].uid)
	assert_bool(screen.loadout.freebie).is_false()
	assert_str(Session.profile.guns[0].item_id).is_equal("smg")
	assert_int(Session.profile.stash.used()).is_equal(0)


func test_launch_bay_put_on_button_wears_what_is_picked() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["helmet_rare"]))
	_click_stash(screen, 0)
	assert_bool(screen.load_up().strip.put_on_button().visible).is_true()
	screen.load_up().strip.put_on_button().pressed.emit()
	assert_str(_disk().gear[0].item_id).is_equal("helmet_rare")
	assert_array(_cues).contains([&"equip"])


## Draft 58: nothing covers the screen, so the room keys work with a box picked.
func test_mothership_number_keys_change_place_with_a_box_picked() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	screen.load_up().kit.pick(LoadoutPlace.gun(0))
	await _press("mothership_room_2")
	assert_int(screen.place).is_equal(MothershipScreen.Place.CREW)


## What fits a box takes the board's place, and Esc brings the board back.
func test_launch_bay_board_makes_way_for_what_fits() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["shotgun"]))
	screen.load_up().kit.pick(LoadoutPlace.gun(0))
	assert_bool(screen.load_up().hulks.visible).is_false()
	await _press("ui_cancel")
	assert_bool(screen.load_up().hulks.visible).is_true()

# --- the LAUNCH BAY: the stash ---


func test_mothership_stash_has_no_recycler() -> void:
	var screen: MothershipScreen = await _start(_profile(10, false, ["smg"]))
	await _press("pod_recycle")
	assert_bool(screen.is_modal_open()).is_false()
	assert_int(Session.profile.stash.used()).is_equal(1)
	assert_int(Session.profile.bit_pool.bits).is_equal(10)


## Draft 64: click, then SELL, without going to a shop.
## Draft 64: click, then SELL, without going to a shop.
func test_mothership_stash_sells_what_is_picked() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(10, false, ["smg", "scrap_plating"]))
	_click_stash(screen, 0)
	_sell_picked(screen)
	var paid: int = GameData.catalog().item("smg").recycle_bits
	assert_int(Session.profile.bit_pool.bits).is_equal(10 + paid)
	assert_int(_disk().bit_pool.bits).is_equal(10 + paid)
	assert_int(_disk().stash.used()).is_equal(1)
	assert_array(_cues).contains([&"shop_sell"])


func test_mothership_stash_clear_sells_nothing() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(10, false, ["smg"]))
	_click_stash(screen, 0)
	await _press("ui_cancel")
	assert_array(screen.load_up().stash.picked()).is_empty()
	_sell_picked(screen)
	assert_int(Session.profile.stash.used()).is_equal(1)
	assert_int(Session.profile.bit_pool.bits).is_equal(10)


func test_mothership_stash_story_item_cannot_be_sold_while_quest_open() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, false, ["flight_recorder"]))
	_click_stash(screen, 0)
	assert_bool(screen.load_up().strip.sell_button().visible).is_false()
	assert_str(_strip(screen)).contains("hand it in to whoever sent you")
	_sell_picked(screen)
	assert_int(Session.profile.stash.count_of("flight_recorder")).is_equal(1)
	var uid: int = Session.profile.stash.slots[0].uid
	screen.load_up().stash.grid().slot_clicked.emit(uid, true)
	assert_array(_cues).contains([&"shop_refuse"])


## A spare one is worth nothing once its quest is done, but it can go.
func test_mothership_stash_throws_out_a_spare_story_item_after_the_quest() -> void:
	var profile: Profile = _profile(0, false, ["flight_recorder"])
	profile.quests[QUEST_ID] = "done"
	var screen: MothershipScreen = await _start_bay(profile)
	_click_stash(screen, 0)
	assert_str(screen.load_up().strip.sell_button().text).is_equal("THROW OUT")
	_sell_picked(screen)
	assert_int(Session.profile.stash.used()).is_equal(0)
	assert_int(Session.profile.bit_pool.bits).is_equal(0)


func test_mothership_stash_spares_ask_first_and_cancel_sells_nothing() -> void:
	var profile: Profile = _profile(0, false)
	ProfileDebug.add_item(profile, "scrap_plating", 500, GameData.catalog())
	var screen: MothershipScreen = await _start_bay(profile)
	var tab: LoadUp = screen.load_up()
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
	var screen: MothershipScreen = await _start_bay(profile)
	var button: Button = screen.load_up().kit.get_node("LastKit")
	assert_bool(button.visible).is_true()
	button.pressed.emit()
	assert_str(_disk().guns[0].item_id).is_equal("rifle")
	assert_bool(screen.loadout.freebie).is_false()
	assert_int(screen.loadout.cart.stims).is_equal(1)
	assert_bool(button.visible).is_false()
	assert_array(_cues).contains([&"equip"])

# --- claims ---


## Lee's shop, on the SELL side.
func test_mothership_sale_lets_claims_in() -> void:
	var ids: Array[String] = ["smg"]
	while ids.size() < 60:
		ids.append("smg")
	var profile: Profile = _profile(0, false, ids)
	profile.claims.append(PodSlot.make(profile.take_uid(), "rifle", 1))
	var screen: MothershipScreen = await _start_bay(profile)
	assert_int(Session.profile.claims.size()).is_equal(1)
	_click_stash(screen, 0)
	_sell_picked(screen)
	assert_array(Session.profile.claims).is_empty()
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_array(_disk().claims).is_empty()
	screen.open_room(CrewNews.GIDEON)
	assert_str(screen.crew().line_text()).contains("Rifle")


## Draft 67: CREW's shops only buy your spare parts, after asking.
func test_mothership_crew_shop_sells_spares_after_asking() -> void:
	var profile: Profile = _profile(0, false)
	ProfileDebug.add_item(profile, "scrap_plating", 500, GameData.catalog())
	var screen: MothershipScreen = await _start(profile)
	screen.show_place(MothershipScreen.Place.CREW)
	screen.crew().ask_spares()
	assert_bool(screen.is_modal_open()).is_true()
	await _press("ui_accept")
	assert_bool(screen.is_modal_open()).is_false()
	assert_int(Session.profile.bit_pool.bits).is_greater(0)
	assert_array(_cues).contains([&"shop_sell"])


func test_mothership_opening_settles_claims_and_saves() -> void:
	var profile: Profile = _profile(0, false, ["scrap_plating"])
	profile.claims.append(PodSlot.make(profile.take_uid(), "rifle", 1))
	await _start(profile)
	assert_array(Session.profile.claims).is_empty()
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_int(_disk().stash.count_of("rifle")).is_equal(1)

# --- CREW ---


## Bay Boss Gideon in his room, at his work.
func _gideon(screen: MothershipScreen) -> Crew:
	screen.open_room(CrewNews.GIDEON)
	return screen.crew()


func _quest(screen: MothershipScreen) -> QuestDef:
	return screen.content.quests[QUEST_ID]


func test_mothership_crew_shows_gideon_and_his_quest() -> void:
	var screen: MothershipScreen = await _start()
	var tab: Crew = _gideon(screen)
	assert_str(tab.npc.name).is_equal("Bay Boss Gideon")
	assert_str(tab.line_text()).is_equal(_quest(screen).line_open)


func test_ship_room_counts_a_hand_in_that_is_ready() -> void:
	var empty: MothershipScreen = await _start()
	assert_int(empty.hub().room(CrewNews.GIDEON).count()).is_equal(0)
	assert_bool(empty.switcher().has_dot(CrewNews.GIDEON)).is_false()
	_main.queue_free()
	await _ticks(2)
	var ready: MothershipScreen = await _start(_profile(0, false, ["flight_recorder"]))
	assert_int(ready.hub().room(CrewNews.GIDEON).count()).is_equal(1)
	assert_str(ready.hub().room(CrewNews.GIDEON).status()).is_equal("Hand in ready")
	assert_bool(ready.switcher().has_dot(CrewNews.GIDEON)).is_true()


func test_mothership_crew_hand_in_pays_and_saves() -> void:
	var screen: MothershipScreen = await _start(_profile(40, false, ["flight_recorder"]))
	var tab: Crew = _gideon(screen)
	assert_str(tab.line_text()).is_equal(_quest(screen).line_ready)
	assert_str(tab.work.action().text).is_equal("HAND IN")
	tab.work.action().pressed.emit()
	assert_int(Session.profile.bit_pool.bits).is_equal(290)
	assert_int(Session.profile.stash.count_of("rifle")).is_equal(1)
	assert_int(Session.profile.stash.count_of("flight_recorder")).is_equal(0)
	assert_array(_cues).contains([&"quest_complete"])
	assert_str(tab.line_text()).contains("250 bits")
	tab.show_npc(CrewNews.GIDEON)
	assert_str(tab.line_text()).is_equal(_quest(screen).line_done)
	var disk: Profile = _disk()
	assert_str(disk.quests[QUEST_ID]).is_equal("done")
	assert_int(disk.bit_pool.bits).is_equal(290)


func test_mothership_crew_hand_in_without_the_item_is_refused() -> void:
	var screen: MothershipScreen = await _start(_profile(40, false))
	_gideon(screen).hand_in()
	assert_int(Session.profile.bit_pool.bits).is_equal(40)
	assert_str(Session.profile.quests[QUEST_ID]).is_equal("active")
	assert_array(_cues).contains([&"kit_deny"])


func test_mothership_crew_hand_in_removes_the_quest_room_from_the_offer() -> void:
	var screen: MothershipScreen = await _start(_profile(0, false, ["flight_recorder"]))
	_gideon(screen).hand_in()
	for hulk: HulkDef in _offer():
		var level: GeneratedLevel = LevelGenerator.generate(screen.content, hulk)
		assert_bool(level.quest_rooms.has(QUEST_ID)).is_false()


## A new game: the quest is only available (owner feedback 2026-12-11).
func _available_profile() -> Profile:
	var profile: Profile = _profile(0, false)
	profile.quests[QUEST_ID] = QuestRules.AVAILABLE
	return profile


func test_mothership_crew_available_quest_shows_take_it_and_the_pitch() -> void:
	var screen: MothershipScreen = await _start_bay(_available_profile())
	assert_str(_strip(screen)).contains("gideon has a job for you")
	var tab: Crew = _gideon(screen)
	assert_str(tab.work.action().text).is_equal("TAKE IT")
	assert_bool(tab.work.action().disabled).is_false()
	assert_str(tab.line_text()).is_equal(_quest(screen).line_available)


func test_mothership_crew_available_quest_room_is_not_on_the_offer() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	for hulk: HulkDef in _offer():
		var level: GeneratedLevel = LevelGenerator.generate(screen.content, hulk)
		assert_bool(level.quest_rooms.has(QUEST_ID)).is_false()


func test_mothership_crew_accept_plays_its_cue_and_saves() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	var tab: Crew = _gideon(screen)
	tab.work.action().pressed.emit()
	await _ticks(1)
	assert_array(_cues).contains([&"quest_accept"])
	assert_str(Session.profile.quests[QUEST_ID]).is_equal(QuestRules.ACTIVE)
	assert_str(_disk().quests[QUEST_ID]).is_equal(QuestRules.ACTIVE)
	assert_object(tab.work.action()).is_null()
	tab.show_npc(CrewNews.GIDEON)
	assert_str(tab.line_text()).is_equal(_quest(screen).line_open)


func test_mothership_crew_accept_puts_the_quest_room_on_the_offer() -> void:
	var screen: MothershipScreen = await _start(_available_profile())
	_gideon(screen).take_work()
	var placed: bool = false
	for hulk: HulkDef in _offer():
		var level: GeneratedLevel = LevelGenerator.generate(screen.content, hulk)
		placed = placed or level.quest_rooms.has(QUEST_ID)
	assert_bool(placed).is_true()


func test_mothership_crew_available_quest_cannot_be_handed_in() -> void:
	var profile: Profile = _available_profile()
	var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), "flight_recorder", 1)]
	profile.stash.store(kept)
	var screen: MothershipScreen = await _start(profile)
	_gideon(screen).hand_in()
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
	_gideon(screen).hand_in()
	var disk: Profile = _disk()
	assert_str(disk.quests[QUEST_ID]).is_equal("done")
	assert_int(disk.stash.count_of("rifle")).is_equal(1)
	assert_int(disk.stash.count_of("flight_recorder")).is_equal(0)
	Session.use_profile(disk)
	assert_bool(Session.level_content().done_quests.has(QUEST_ID)).is_true()


## Owner feedback 2026-12-11: hovering an item shows its flavour second, and a
## weapon's flavour replaces the old "Equip it on LOADOUT" line.
## Owner feedback 2026-12-11: hovering a weapon shows its flavour.
func test_mothership_stash_hover_shows_a_weapons_flavour() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, false, ["shotgun"]))
	screen.load_up().stash.grid().cell_hovered.emit(0)
	var text: String = screen.load_up().strip.text()
	assert_str(text).contains("SHOTGUN").contains(GameData.catalog().item("shotgun").flavour)


## Draft 67: a part says what needs it, then what it sells for.
func test_mothership_stash_hover_shows_what_needs_a_part_then_its_value() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, false, ["scrap_plating"]))
	screen.load_up().stash.grid().cell_hovered.emit(0)
	var text: String = screen.load_up().strip.text()
	assert_str(text).contains(screen.deeds.needs().line("scrap_plating"))
	assert_str(text).contains("Sells for").contains("to spare")


func test_mothership_loadout_gun_title_names_only_the_gun() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true))
	assert_str(screen.load_up().kit.guns[0].title()).is_equal("1  RIFLE")


func test_mothership_loadout_freebie_says_you_keep_the_smg() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true))
	screen.load_up().kit.set_freebie(true)
	assert_str(screen.load_up().kit.guns[0].title()).contains("SMG")
	var free: Label = screen.load_up().kit.get_node("Free")
	assert_bool(free.visible).is_true()
	assert_str(free.text).contains("the guns are yours")


## F9 (dev): a ready-made profile is applied, saved and shown in the same room.
func test_mothership_debug_panel_sets_the_profile_and_saves_it() -> void:
	var screen: MothershipScreen = await _start()
	screen.open_room(RitualDef.KEEPER)
	await _press("debug_profile")
	assert_bool(_main.debug_panel().visible).is_true()
	assert_bool(_main.debug_panel().press("RICH")).is_true()
	await _ticks(2)
	assert_int(_disk().bit_pool.bits).is_equal(10000)
	assert_int(_main.mothership_screen().place).is_equal(MothershipScreen.Place.CREW)
	assert_str(_main.mothership_screen().crew().npc_id).is_equal(RitualDef.KEEPER)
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
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["helmet_rare", "smg"]))
	var tab: KitPanel = screen.load_up().kit
	tab.body.cell(0).pressed.emit()
	assert_int(screen.load_up().fits.rows().size()).is_equal(1)
	_choose(screen, 0)
	assert_str(Session.profile.gear[0].item_id).is_equal("helmet_rare")
	assert_str(_disk().gear[0].item_id).is_equal("helmet_rare")
	assert_int(Session.profile.stash.count_of("helmet_rare")).is_equal(0)
	assert_array(_cues).contains([&"equip"])
	tab.body.cell(0).mouse_entered.emit()
	assert_str(_strip(screen)).contains("oxygen")
	_choose(screen, 0)
	assert_object(_disk().gear[0]).is_null()
	assert_int(Session.profile.stash.count_of("helmet_rare")).is_equal(1)


func test_mothership_loadout_shut_socket_is_refused_and_an_open_one_lists() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["heart_common"]))
	var tab: KitPanel = screen.load_up().kit
	assert_bool(tab.body.cell(6).visible).is_false()
	tab.pick(LoadoutPlace.gear(6))
	assert_object(tab.selected).is_null()
	assert_str(_strip(screen)).contains("doctor")
	assert_array(_cues).contains([&"kit_deny"])
	tab.pick(LoadoutPlace.gear(0))
	assert_array(screen.load_up().fits.rows()).is_empty()
	tab.pick(LoadoutPlace.gear(4))
	assert_int(screen.load_up().fits.rows().size()).is_equal(1)


## Picking a gun box after a gear one lists guns.
func test_mothership_loadout_gun_box_after_gear_picks_a_gun() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["helmet_rare", "smg"]))
	var tab: KitPanel = screen.load_up().kit
	tab.pick(LoadoutPlace.gear(0))
	tab.pick(LoadoutPlace.gun(1))
	_choose(screen, 0)
	assert_str(Session.profile.guns[1].item_id).is_equal("smg")
	assert_object(Session.profile.gear[0]).is_null()


## Draft 58: a mod is fitted, moved by dragging, and taken off by dropping it on
## the list.
func test_mothership_loadout_mod_is_fitted_dragged_and_taken_off() -> void:
	var screen: MothershipScreen = await _start_bay(_profile(0, true, ["smg", "scorcher"]))
	var tab: KitPanel = screen.load_up().kit
	tab.pick(LoadoutPlace.gun(1))
	_choose(screen, 0)
	tab.pick(LoadoutPlace.mod(0, 0))
	_choose(screen, 0)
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
	var screen: MothershipScreen = await _start_bay(_profile(0, true))
	screen.load_up().kit.pick(LoadoutPlace.mod(0, 1))
	assert_str(_strip(screen)).contains("mabel")
	assert_array(_cues).contains([&"kit_deny"])


## Draft 58: with Mabel's last upgrade, two of a one-handed gun go out together.
func test_mothership_loadout_pair_is_made_and_goes_on_the_raid() -> void:
	var profile: Profile = _profile(0, false, ["smg", "smg"])
	profile.unlocks["gun_dual_wield"] = 1
	var screen: MothershipScreen = await _start_bay(profile)
	var tab: KitPanel = screen.load_up().kit
	tab.set_freebie(false)
	tab.pick(LoadoutPlace.gun(0))
	_choose(screen, 0)
	tab.pick(LoadoutPlace.off_hand(0))
	_choose(screen, 0)
	assert_array(_cues).contains([&"gun_pair"])
	assert_object(_disk().guns[0].off_hand).is_not_null()
	await TestCannon.fire(_runner, screen)
	assert_object(_main.raid().player.armament.off_hand_in(0)).is_not_null()


## Draft 69 (owner, 2026-12-28): a full stash is said before you go, on both ways
## out, and stops nothing.
func test_mothership_full_stash_warns_but_still_launches() -> void:
	var profile: Profile = _profile(0, true)
	profile.last_hulk = 1
	var screen: MothershipScreen = await _start_bay(profile)
	assert_str(screen.load_up().launch_button().note).is_equal(LoadUp.LAUNCH_NOTE)
	while profile.stash.free_slots() > 0:
		profile.stash.slots.append(PodSlot.make(profile.take_uid(), "smg", 1))
	screen.load_up().refresh()
	screen.hub().refresh()
	for button: ActionButton in [screen.load_up().launch_button(), screen.hub().again_button()]:
		assert_str(button.note).contains("Stash full")
		assert_bool(button.warns).is_true()
		assert_bool(button.disabled).is_false()
