extends GdUnitTestSuite
## The NPC shops through Main (Stage 12, Draft 60): buying a basic part (press
## and hold) and a lot, the stock changing on its clock, and Umbra's shut shop.
## Selling is in mothership_flow_test (the LAUNCH BAY, and the rooms for spare parts).

const MAIN := preload("res://scenes/main/main.tscn")
const LEE := "chief_engineer_lee"
const UMBRA := "mother_umbra"
const NOW := 1800 * 1000 + 600

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _main: Main
var _root: String
var _store: SaveStore


func before_test() -> void:
	_cues.clear()
	Session.reset()
	Session.clock_override = NOW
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


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _open(npc: String, bits: int) -> Crew:
	Session.use_profile(TestProgress.profile(bits))
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_runner = scene_runner(_main)
	await _frames(2)
	var screen: MothershipScreen = _main.mothership_screen()
	screen.show_place(MothershipScreen.Place.CREW, false)
	screen.crew().show_npc(npc)
	screen.crew().show_page(Crew.Page.SHOP)
	await _frames(1)
	return screen.crew()


func _disk() -> Profile:
	return _store.load_profile(1)


func test_shop_press_buys_one_part_plays_its_cue_and_saves() -> void:
	var tab: Crew = await _open(LEE, 100)
	tab.shop.basic_button("scrap_plating").button_down.emit()
	assert_int(_disk().bit_pool.bits).is_equal(90)
	assert_int(_disk().stash.count_of("scrap_plating")).is_equal(1)
	assert_array(_cues).contains([&"shop_buy"])


func test_shop_hold_buys_more_until_let_go() -> void:
	var tab: Crew = await _open(LEE, 1000)
	var button: Button = tab.shop.basic_button("scrap_plating")
	button.button_down.emit()
	tab.shop._process(0.4)
	tab.shop._process(0.15)
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_equal(3)
	assert_object(tab.shop.basic_button("scrap_plating")).is_same(button)
	button.button_up.emit()
	tab.shop._process(1.0)
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_equal(3)


func test_shop_short_of_bits_is_refused_with_its_cue() -> void:
	var tab: Crew = await _open(LEE, 5)
	tab.shop.basic_button("scrap_plating").button_down.emit()
	assert_int(Session.profile.bit_pool.bits).is_equal(5)
	assert_array(_cues).contains([&"shop_refuse"])
	assert_str(tab.line_text()).contains("Not enough bits")


func test_shop_lot_sells_out_and_stays_sold_after_a_reload() -> void:
	var tab: Crew = await _open(LEE, 9000)
	assert_bool(tab.buy_lot(0)).is_true()
	assert_bool(tab.buy_lot(0)).is_false()
	var disk: Profile = _disk()
	assert_str(disk.shop_lots[LEE][0]).is_empty()
	assert_bool(
		ShopRules.advance(disk, Session.shops(), Session.catalog(), Session.progression(), NOW)
	).is_false()


func test_shop_new_stock_comes_in_while_you_look() -> void:
	var tab: Crew = await _open(LEE, 0)
	assert_str(tab.shop.clock_text()).contains("20:00")
	var before: Array = Session.profile.shop_lots[LEE].duplicate()
	Session.clock_override = NOW + 1200
	await _frames(3)
	assert_array(Session.profile.shop_lots[LEE]).is_not_equal(before)
	assert_array(_cues).contains([&"shop_restock"])
	assert_str(tab.shop.clock_text()).contains("30:00")


func test_shop_epic_mark_is_on_whoever_has_one() -> void:
	var tab: Crew = await _open(LEE, 9000)
	Session.profile.shop_lots[LEE] = ["boots_rare", "gyro_core", "star_pearl"]
	tab.refresh()
	assert_bool(tab.has_epic(LEE)).is_true()
	assert_str(tab.page_button(Crew.Page.SHOP).text).is_equal("SHOP: EPIC")
	tab.buy_lot(2)
	assert_bool(tab.has_epic(LEE)).is_false()


## Draft 67: the only marks on a room are its words and the teal count.
func test_ship_count_covers_no_words_on_any_room() -> void:
	var tab: Crew = await _open(LEE, 0)
	tab.screen.show_place(MothershipScreen.Place.SHIP)
	for npc: String in Session.profile.shop_lots:
		var row: ShipRoom = tab.screen.hub().room(npc)
		row.show_status("Blueprint to learn", UiStyle.PAPER, 9)
		await _frames(2)
		var labels: Array[Node] = row.find_children("*", "Label", false, false)
		var chip: Label = labels.filter(
			func(l: Label) -> bool:
				return l.text == "9",
		)[0]
		assert_bool(Rect2(Vector2.ZERO, row.size).encloses(chip.get_rect())).is_true()
		for label: Label in labels:
			if label != chip:
				(
					assert_bool(label.get_rect().intersects(chip.get_rect()))
					.override_failure_message("The count covers '%s'" % label.text)
					.is_false()
				)


func test_umbra_shop_is_shut_until_her_first_quest() -> void:
	var tab: Crew = await _open(UMBRA, 0)
	assert_bool(tab.shop.is_open()).is_false()
	assert_object(tab.shop.basic_button("tissue_sample")).is_null()
	Session.profile.quests[Session.progression().line_of(UMBRA)[0].id] = QuestRules.DONE
	tab.refresh()
	assert_object(tab.shop.basic_button("tissue_sample")).is_not_null()


func test_gideon_has_no_shop() -> void:
	var tab: Crew = await _open(LEE, 0)
	tab.show_npc(CrewNews.GIDEON)
	assert_bool(tab.page_button(Crew.Page.SHOP).visible).is_false()
	assert_int(tab.page).is_equal(Crew.Page.WORK)
