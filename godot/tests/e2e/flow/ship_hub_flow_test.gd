extends GdUnitTestSuite
## The MOTHERSHIP through Main (Drafts 67 and 69): after a run it has the receipt,
## it hands in and takes work without leaving, SAME AGAIN goes straight to the
## cannon, and a new game shows where to begin.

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


func _open(profile: Profile, lives: bool = true) -> MothershipScreen:
	Session.use_profile(profile)
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_main.make_raid = _raid.bind(lives)
	_runner = scene_runner(_main)
	await _ticks(2)
	return _main.mothership_screen()


## In a raid with a rifle, or the freebie kit.
func _launch(armed: bool, lives: bool) -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	profile.quests[QUEST_ID] = QuestRules.ACTIVE
	if armed:
		profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	await TestCannon.fire(_runner, await _open(profile, lives))


func _extract() -> ShipHub:
	TestRaids.leave(_main.raid())
	await _ticks(70)
	await _press("interact")
	_main.pod_screen().try_launch()
	await _ticks(2)
	return _main.mothership_screen().hub()


func _die() -> ShipHub:
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	return _main.mothership_screen().hub()


func test_ship_has_the_receipt_after_an_extraction() -> void:
	await _launch(true, true)
	_main.raid().loot.haul.add_bits(300)
	var hub: ShipHub = await _extract()
	assert_int(_main.mothership_screen().place).is_equal(MothershipScreen.Place.SHIP)
	assert_bool(hub.receipt().visible).is_true()
	assert_bool(hub.report.extracted).is_true()
	assert_int(hub.report.bits).is_equal(300)
	assert_bool(hub.freebie_button().visible).is_false()


func test_ship_hands_in_then_offers_the_next_work() -> void:
	await _launch(true, true)
	_main.raid().loot.haul.add_item("flight_recorder", 1)
	var hub: ShipHub = await _extract()
	assert_int(hub.rows()[0].kind).is_equal(HomeTodo.Kind.HAND_IN)
	hub.row_button(0).pressed.emit()
	assert_array(_cues).contains([&"quest_complete"])
	assert_str(_store.load_profile(1).quests[QUEST_ID]).is_equal(QuestRules.DONE)
	assert_int(hub.rows()[0].kind).is_equal(HomeTodo.Kind.TAKE)
	hub.row_button(0).pressed.emit()
	assert_array(_cues).contains([&"quest_accept"])
	assert_bool(hub.row_button(0).disabled).is_true()


## One press from the ship to the cannon of the next raid.
func test_ship_same_again_goes_to_the_cannon_facing_the_same_hulk() -> void:
	await _launch(true, true)
	var flown: String = Session.hulk.name
	var hub: ShipHub = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	assert_str(hub.again_button().note).contains(flown)
	hub.again_button().pressed.emit()
	await _ticks(2)
	assert_object(screen.cannon()).is_not_null()
	assert_str(screen.hulk().name).is_equal(flown)
	await _press("ui_cancel")
	assert_int(screen.place).is_equal(MothershipScreen.Place.SHIP)


## The hulk left meanwhile: you still go, and pick another in the cannon.
func test_ship_same_again_still_goes_when_that_hulk_has_left() -> void:
	await _launch(true, true)
	var hub: ShipHub = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	Session.profile.last_hulk = 1
	hub.refresh()
	assert_str(hub.again_button().note).contains("has left")
	hub.again_button().pressed.emit()
	await _ticks(2)
	assert_object(screen.cannon()).is_not_null()


func test_ship_after_a_death_names_what_was_lost() -> void:
	await _launch(true, false)
	var hub: ShipHub = await _die()
	assert_bool(hub.report.extracted).is_false()
	assert_str(hub.report.foot()).contains("Rifle")
	assert_bool(hub.again_button().disabled).is_true()
	assert_bool(hub.freebie_button().visible).is_true()


func test_ship_after_a_death_freebie_kit_goes_to_the_cannon() -> void:
	await _launch(true, false)
	var hub: ShipHub = await _die()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	hub.freebie_button().pressed.emit()
	await _ticks(2)
	assert_bool(screen.loadout.freebie).is_true()
	assert_object(screen.cannon()).is_not_null()


## Draft 69: Enter never launches from the ship, not even after a death.
func test_ship_after_a_death_enter_opens_the_launch_bay() -> void:
	await _launch(true, false)
	await _die()
	var screen: MothershipScreen = _main.mothership_screen()
	await _press("ui_accept")
	assert_int(screen.place).is_equal(MothershipScreen.Place.LOAD_UP)
	assert_object(screen.cannon()).is_null()


## With a gun put on again the last kit is not the question any more.
func test_ship_after_a_death_a_new_gun_brings_same_again_back() -> void:
	await _launch(true, false)
	var hub: ShipHub = await _die()
	Session.profile.guns[0] = PodSlot.make(Session.profile.take_uid(), "smg", 1)
	hub.refresh()
	assert_bool(hub.freebie_button().visible).is_false()
	assert_str(hub.again_button().text).is_equal("SAME AGAIN")
	assert_bool(hub.again_button().disabled).is_false()


## Your own gear with no gun in it can not go, here or in the LAUNCH BAY.
func test_ship_same_again_is_refused_without_a_gun() -> void:
	await _launch(false, true)
	var hub: ShipHub = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	Session.profile.guns[0] = null
	screen.loadout.set_freebie(false)
	hub.refresh()
	assert_str(hub.again_button().reason).is_equal(MothershipScreen.NO_GUN)
	hub.go_again()
	assert_object(screen.cannon()).is_null()
	assert_array(_cues).contains([&"kit_deny"])


## The receipt stays while you go round the ship, and goes at the next launch.
func test_ship_receipt_stays_until_the_next_launch() -> void:
	await _launch(false, true)
	var hub: ShipHub = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	screen.open_room(CrewNews.GIDEON)
	await _press("ui_cancel")
	assert_bool(hub.receipt().visible).is_true()
	assert_object(_main.report).is_not_null()
	await TestCannon.fire(_runner, screen)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_object(_main.report).is_null()


## A new game: no receipt, no last time, and one clear place to begin.
func test_ship_new_game_points_at_gideon() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	var screen: MothershipScreen = await _open(profile)
	var hub: ShipHub = screen.hub()
	assert_bool(hub.receipt().visible).is_false()
	assert_bool(hub.again_button().visible).is_false()
	assert_str(hub.room(CrewNews.GIDEON).status()).is_equal("Has a job for you")
	assert_int(hub.rows()[0].kind).is_equal(HomeTodo.Kind.SEE)
	hub.row_button(0).pressed.emit()
	assert_int(screen.place).is_equal(MothershipScreen.Place.CREW)
	assert_str(screen.crew().npc_id).is_equal(CrewNews.GIDEON)


func test_ship_back_from_the_title_offers_same_again() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	profile.runs = 3
	profile.last_hulk = 99
	var screen: MothershipScreen = await _open(profile)
	assert_bool(screen.hub().receipt().visible).is_false()
	assert_bool(screen.hub().again_button().visible).is_true()


## The receipt makes the rows short, and the longest upgrade names ran under BUY.
func test_ship_row_words_stay_clear_of_their_button() -> void:
	await _launch(false, true)
	var hub: ShipHub = await _extract()
	var list: Control = hub.get_node("List")
	for tree: TreeDef in Session.progression().trees:
		for node: UpgradeNode in tree.nodes:
			var row := HomeTodo.Row.new()
			row.kind = HomeTodo.Kind.BUY
			row.title = node.name
			hub.call("_add_row", row, 0)
			var plate: Node = list.get_child(-1)
			var button := plate.get_node("Do") as Button
			for label: Node in plate.find_children("*", "Label", false, false):
				assert_float((label as Label).get_rect().end.x).is_less(button.position.x)


## Bug 2026-12-28: Enter in a room took the quest on offer, though Enter on the
## ship means "to the LAUNCH BAY".
func test_ship_enter_in_a_room_does_not_take_the_job() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	var screen: MothershipScreen = await _open(profile)
	screen.open_room(CrewNews.GIDEON)
	await _press("ui_accept")
	assert_str(profile.quests[QUEST_ID]).is_equal(QuestRules.AVAILABLE)


## Bug 2026-12-28: TAKE IT came up under the mouse, so a double-click on Gideon's
## room took his job.
func test_ship_double_click_on_a_room_only_opens_it() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	var screen: MothershipScreen = await _open(profile)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_bool(screen.is_stray_click(click)).is_false()
	screen.hub().room(CrewNews.GIDEON).pressed.emit()
	var second: InputEventMouseButton = click.duplicate()
	second.double_click = true
	assert_bool(screen.is_stray_click(second)).is_true()
	# A new click in the room counts, and so does a double-click on one place.
	assert_bool(screen.is_stray_click(click)).is_false()
	assert_bool(screen.is_stray_click(second)).is_false()
