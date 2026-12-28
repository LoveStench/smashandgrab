extends GdUnitTestSuite
## The deck through Main (Draft 70): after a run it has the receipt and what you
## track, SAME AGAIN goes straight to the cannon, and a click never does two things.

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


func _extract() -> Deck:
	TestRaids.leave(_main.raid())
	await _ticks(70)
	await _press("interact")
	_main.pod_screen().try_launch()
	await _ticks(2)
	return _main.mothership_screen().deck()


func _die() -> Deck:
	_main.raid().player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	return _main.mothership_screen().deck()


func test_deck_has_the_receipt_after_an_extraction() -> void:
	await _launch(true, true)
	_main.raid().loot.haul.add_bits(300)
	_main.raid().loot.haul.add_item("servo_motor", 2)
	var deck: Deck = await _extract()
	assert_str(_main.mothership_screen().room).is_equal(MothershipScreen.DECK)
	assert_bool(deck.report.extracted).is_true()
	assert_int(deck.report.bits).is_equal(300)
	assert_str(deck.report.best_items(GameData.catalog())[0].id).is_equal("servo_motor")
	assert_bool(deck.again_button().visible).is_true()


## One press from the deck to the cannon of the next raid.
func test_deck_same_again_goes_to_the_cannon_facing_the_same_hulk() -> void:
	await _launch(true, true)
	var flown: String = Session.hulk.name
	var deck: Deck = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	deck.again_button().pressed.emit()
	await _ticks(2)
	assert_object(screen.cannon()).is_not_null()
	assert_str(screen.hulk().name).is_equal(flown)
	await _press("ui_cancel")
	assert_str(screen.room).is_equal(MothershipScreen.DECK)


## The hulk left meanwhile: you still go, and pick another in the cannon.
func test_deck_same_again_still_goes_when_that_hulk_has_left() -> void:
	await _launch(true, true)
	var deck: Deck = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	Session.profile.last_hulk = 1
	assert_bool(screen.hulk_left()).is_true()
	deck.again_button().pressed.emit()
	await _ticks(2)
	assert_object(screen.cannon()).is_not_null()


func test_deck_after_a_death_shows_what_was_lost() -> void:
	await _launch(true, false)
	var deck: Deck = await _die()
	assert_bool(deck.report.extracted).is_false()
	assert_array(Array(deck.report.item_ids)).contains(["rifle"])


## With nothing to put on again, the same button is the freebie.
func test_deck_after_a_death_with_no_gun_left_goes_with_the_freebie() -> void:
	await _launch(true, false)
	var deck: Deck = await _die()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	deck.again_button().pressed.emit()
	await _ticks(2)
	assert_bool(screen.loadout.freebie).is_true()
	assert_object(screen.cannon()).is_not_null()


func test_deck_after_a_death_same_again_puts_the_last_kit_back_on() -> void:
	await _launch(true, false)
	var deck: Deck = await _die()
	var screen: MothershipScreen = _main.mothership_screen()
	TestCannon.quick(screen)
	ProfileDebug.add_item(Session.profile, "rifle", 1, GameData.catalog())
	screen.changed(true)
	deck.again_button().pressed.emit()
	await _ticks(2)
	assert_str(Session.profile.guns[0].item_id).is_equal("rifle")
	assert_bool(screen.loadout.freebie).is_false()
	assert_object(screen.cannon()).is_not_null()


## Draft 69: Enter never launches from the deck, not even after a death.
func test_deck_after_a_death_enter_opens_the_launch_bay() -> void:
	await _launch(true, false)
	await _die()
	var screen: MothershipScreen = _main.mothership_screen()
	await _press("ui_accept")
	assert_str(screen.room).is_equal("launch")
	assert_object(screen.cannon()).is_null()


## The receipt stays while you go round the ship, and goes at the next launch.
func test_deck_receipt_stays_until_the_next_launch() -> void:
	await _launch(false, true)
	var deck: Deck = await _extract()
	var screen: MothershipScreen = _main.mothership_screen()
	screen.go("quests")
	await _press("ui_cancel")
	assert_object(deck.report).is_not_null()
	assert_object(_main.report).is_not_null()
	await TestCannon.fire(_runner, screen)
	assert_int(_main.flow.state).is_equal(GameFlow.State.RAID)
	assert_object(_main.report).is_null()


## A new game: no receipt, no last time, no numbers.
func test_deck_new_game_is_bare() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	var deck: Deck = (await _open(profile)).deck()
	assert_object(deck.report).is_null()
	assert_bool(deck.again_button().visible).is_false()
	assert_array(deck.shown()).is_empty()
	for id: String in RoomList.IDS:
		assert_int(deck.count(id)).is_equal(0)


func test_deck_back_from_the_title_offers_same_again() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	profile.runs = 3
	profile.last_hulk = 99
	var screen: MothershipScreen = await _open(profile)
	assert_object(screen.deck().report).is_null()
	assert_bool(screen.deck().again_button().visible).is_true()


## Owner, 2026-12-28: a quest you took is always followed, next to what you track.
func test_deck_always_shows_taken_quests() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	profile.unlocks["learned:shotgun_blueprint"] = 1
	var screen: MothershipScreen = await _open(profile)
	assert_array(screen.deck().shown()).is_empty()
	screen.deeds.take_work(DeckNews.STORY_GIVER)
	screen.deeds.track("shotgun")
	var ids: Array[String] = []
	for thing: Tracking in screen.deck().shown():
		ids.append(thing.id)
	assert_array(ids).contains_exactly_in_any_order([QUEST_ID, "shotgun"])
	screen.go("quests")
	assert_bool(screen.quests().button_of(DeckNews.STORY_GIVER).visible).is_false()


## Bug 2026-12-28: Enter in a room took the quest on offer, though Enter on the
## deck means "to the LAUNCH BAY".
func test_deck_enter_in_the_quest_room_does_not_take_a_quest() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	var screen: MothershipScreen = await _open(profile)
	screen.go("quests")
	await _press("ui_accept")
	assert_str(profile.quests[QUEST_ID]).is_equal(QuestRules.AVAILABLE)


## Bug 2026-12-28: TAKE came up under the mouse, so a double-click on the board
## took a quest.
func test_deck_double_click_on_a_room_only_opens_it() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray([QUEST_ID]), 4242)
	var screen: MothershipScreen = await _open(profile)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_bool(screen.is_stray_click(click)).is_false()
	screen.deck().spot("quests").pressed.emit()
	var second: InputEventMouseButton = click.duplicate()
	second.double_click = true
	assert_bool(screen.is_stray_click(second)).is_true()
	# A new click in the room counts, and so does a double-click on one place.
	assert_bool(screen.is_stray_click(click)).is_false()
	assert_bool(screen.is_stray_click(second)).is_false()


## Owner, 2026-12-28: no launch button; the launch bay itself is the biggest thing
## on the deck, and nothing else lies over a place but SAME AGAIN at its foot.
func test_deck_launch_bay_is_the_biggest_place_and_none_overlap() -> void:
	var page := Rect2(0, 0, 960, 540)
	var bay: Rect2 = Deck.SPOTS["launch"]
	for id: String in RoomList.IDS:
		var spot: Rect2 = Deck.SPOTS[id]
		assert_bool(page.encloses(spot)).override_failure_message(id).is_true()
		for other: String in RoomList.IDS:
			if other != id:
				assert_bool(spot.intersects(Deck.SPOTS[other])).is_false()
		if id != "launch":
			assert_float(bay.get_area()).is_greater(spot.get_area())
	assert_bool(bay.encloses(Deck.AGAIN)).is_true()
