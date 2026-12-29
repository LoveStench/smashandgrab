extends GdUnitTestSuite
## The shop through Main (Stage 12, Drafts 60 and 70): buying a basic part (press
## and hold) and a lot, the stock changing on its clock, Umbra's lots shut until her
## first quest, and selling the spare parts.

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


func _open(bits: int, items: Dictionary = { }) -> ShopRoom:
	Session.use_profile(TestProgress.profile(bits, items))
	_main = auto_free(MAIN.instantiate())
	_main.start_at_title = false
	_main.play_entry = false
	_main.write_run_log = false
	_main.store = _store
	_runner = scene_runner(_main)
	await _frames(2)
	var screen: MothershipScreen = _main.mothership_screen()
	screen.show_room("shop")
	await _frames(1)
	return screen.shop()


func _disk() -> Profile:
	return _store.load_profile(1)


func test_shop_press_buys_one_part_plays_its_cue_and_saves() -> void:
	var shop: ShopRoom = await _open(100)
	shop.basic_button("scrap_plating").button_down.emit()
	assert_int(_disk().bit_pool.bits).is_equal(90)
	assert_int(_disk().stash.count_of("scrap_plating")).is_equal(1)
	assert_array(_cues).contains([&"shop_buy"])


func test_shop_hold_buys_more_until_let_go() -> void:
	var shop: ShopRoom = await _open(1000)
	var button: Button = shop.basic_button("scrap_plating")
	button.button_down.emit()
	shop._process(0.4)
	shop._process(0.15)
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_equal(3)
	assert_object(shop.basic_button("scrap_plating")).is_same(button)
	button.button_up.emit()
	shop._process(1.0)
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_equal(3)


func test_shop_short_of_bits_is_refused_with_its_cue() -> void:
	var shop: ShopRoom = await _open(5)
	shop.basic_button("scrap_plating").button_down.emit()
	assert_int(Session.profile.bit_pool.bits).is_equal(5)
	assert_array(_cues).contains([&"shop_refuse"])
	assert_str(shop.screen.header().news_text()).contains("Not enough bits")


func test_shop_lot_sells_out_and_stays_sold_after_a_reload() -> void:
	var shop: ShopRoom = await _open(9000)
	shop.lot_button(LEE, 0).pressed.emit()
	assert_array(_cues).contains([&"shop_buy"])
	assert_bool(shop.lot_button(LEE, 0).disabled).is_true()
	assert_bool(shop.screen.deeds.buy_lot(LEE, 0)).is_false()
	var disk: Profile = _disk()
	assert_str(disk.shop_lots[LEE][0]).is_empty()
	assert_bool(
		ShopRules.advance(disk, Session.shops(), Session.catalog(), Session.progression(), NOW)
	).is_false()


func test_shop_new_stock_comes_in_while_you_look() -> void:
	var shop: ShopRoom = await _open(0)
	assert_int(shop.seconds_left()).is_equal(1200)
	var before: Array = Session.profile.shop_lots[LEE].duplicate()
	Session.clock_override = NOW + 1200
	await _frames(3)
	assert_array(Session.profile.shop_lots[LEE]).is_not_equal(before)
	assert_array(_cues).contains([&"shop_restock"])
	assert_int(shop.seconds_left()).is_equal(1800)


## Draft 70: one shop, so a part that two keepers sell stands on it once.
func test_shop_shows_each_basic_part_once() -> void:
	var shop: ShopRoom = await _open(0)
	var ids: Array[String] = []
	for tile: ShopRoom.Tile in shop.tiles():
		if tile.index < 0:
			assert_array(ids).not_contains([tile.item.id])
			ids.append(tile.item.id)
	assert_array(ids).is_not_empty()


func test_shop_pointing_at_a_lot_shows_its_ticket() -> void:
	var shop: ShopRoom = await _open(0)
	shop.lot_button(LEE, 0).mouse_entered.emit()
	assert_bool(shop.card().visible).is_true()
	assert_str(shop.card().text()).contains(
		ShopRules.lot(Session.profile, LEE, 0, Session.catalog()).name,
	)
	shop.lot_button(LEE, 0).mouse_exited.emit()
	assert_bool(shop.card().visible).is_false()


func test_shop_umbra_lots_are_shut_until_her_first_quest() -> void:
	var shop: ShopRoom = await _open(0)
	assert_bool(shop.lot_button(UMBRA, 0).disabled).is_true()
	Session.profile.quests[Session.progression().line_of(UMBRA)[0].id] = QuestRules.DONE
	shop.screen.changed()
	assert_bool(shop.lot_button(UMBRA, 0).disabled).is_false()


## Draft 64: it asks first, and Esc sells nothing.
func test_shop_spares_ask_first_and_esc_sells_nothing() -> void:
	var shop: ShopRoom = await _open(0, { "scrap_plating": 500 })
	shop.show_side(ShopRoom.Tab.SELL)
	shop.sell_button().pressed.emit()
	assert_bool(shop.screen.is_modal_open()).is_true()
	_runner.simulate_action_pressed("ui_cancel")
	await _frames(2)
	assert_bool(shop.screen.is_modal_open()).is_false()
	assert_str(shop.screen.room).is_equal("shop")
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_equal(500)
	shop.sell_button().pressed.emit()
	_runner.simulate_action_pressed("ui_accept")
	await _frames(2)
	assert_int(Session.profile.stash.count_of("scrap_plating")).is_less(500)
	assert_int(Session.profile.bit_pool.bits).is_greater(0)
	assert_array(_cues).contains([&"shop_sell"])


## Draft 70: what you track is never a spare.
## No upgrade past tier 1 takes scrap, so this looks at servo motors.
func test_shop_spares_leave_what_is_tracked() -> void:
	var shop: ShopRoom = await _open(0, { "servo_motor": 500 })
	var node: UpgradeNode
	for tree: TreeDef in Session.progression().trees:
		for each: UpgradeNode in tree.nodes:
			if each.tier > 1 and each.parts.has("servo_motor"):
				node = each
	var before: int = int(shop.screen.deeds.spares()["servo_motor"])
	shop.screen.deeds.track(node.id)
	assert_int(int(shop.screen.deeds.spares()["servo_motor"])).is_less(before)


func test_shop_with_nothing_spare_has_no_sell_button() -> void:
	var shop: ShopRoom = await _open(0)
	shop.show_side(ShopRoom.Tab.SELL)
	assert_bool(shop.sell_button().visible).is_false()


func test_shop_opens_on_buy_and_sell_has_its_own_tab() -> void:
	var shop: ShopRoom = await _open(0, { "scrap_plating": 500 })
	assert_bool(shop.selling().visible).is_false()
	assert_bool(shop.sell_button().visible).is_false()
	shop.tab(ShopRoom.Tab.SELL).pressed.emit()
	assert_bool(shop.selling().visible).is_true()
	assert_bool(shop.sell_button().visible).is_true()
	assert_bool(shop.lot_button(LEE, 0).visible).is_false()
