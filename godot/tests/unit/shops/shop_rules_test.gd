extends GdUnitTestSuite
## Deals with the NPC shops (Draft 60): the clock, prices, buying and selling.

const LEE := "chief_engineer_lee"
const UMBRA := "mother_umbra"
const NOW := 1800 * 1000 + 600

var _catalog: ItemCatalog = GameData.catalog()
var _def: ShopDef = GameData.shops()
var _content: ProgressionContent = GameData.progression()


func _profile(bits: int = 0, items: Dictionary = { }) -> Profile:
	var profile: Profile = TestProgress.profile(bits, items)
	_advance(profile, NOW)
	return profile


func _advance(profile: Profile, now: int) -> bool:
	return ShopRules.advance(profile, _def, _catalog, _content, now)


func _sort_of(profile: Profile) -> PodSort:
	return PodSort.of_stash(profile.stash, _catalog, PodDef.new(), _def.sell_rate)

# --- the clock ---


func test_shops_change_every_half_hour_and_not_before() -> void:
	var profile: Profile = _profile()
	var first: Dictionary = profile.shop_lots.duplicate(true)
	assert_int(ShopRules.seconds_left(profile, _def, NOW)).is_equal(1200)
	assert_bool(_advance(profile, NOW + 1199)).is_false()
	assert_dict(profile.shop_lots).is_equal(first)
	assert_bool(_advance(profile, NOW + 1200)).is_true()
	assert_dict(profile.shop_lots).is_not_equal(first)


func test_shops_keep_their_stock_when_the_clock_goes_back() -> void:
	var profile: Profile = _profile()
	assert_bool(_advance(profile, NOW - 100000)).is_false()


func test_shops_stock_up_at_once_after_a_major_ritual() -> void:
	var profile: Profile = _profile()
	var first: Dictionary = profile.shop_lots.duplicate(true)
	profile.ritual_level += 1
	profile.shop_lots.clear()
	assert_bool(_advance(profile, NOW)).is_true()
	assert_dict(profile.shop_lots).is_not_equal(first)
	assert_int(ShopRules.seconds_left(profile, _def, NOW)).is_equal(1200)


func test_umbra_opens_after_her_first_quest() -> void:
	var profile: Profile = _profile()
	assert_array(Array(ShopRules.open_shops(profile, _def, _content))).not_contains([UMBRA])
	profile.quests[_content.line_of(UMBRA)[0].id] = QuestRules.DONE
	assert_array(Array(ShopRules.open_shops(profile, _def, _content))).contains([UMBRA])
	assert_int(ShopRules.open_shops(profile, _def, _content).size()).is_equal(4)

# --- buying ---


func test_price_rises_with_rarity_and_differs_for_parts_and_complete_items() -> void:
	assert_int(ShopRules.price(_def, _catalog.item("scrap_plating"))).is_equal(10)
	assert_int(ShopRules.price(_def, _catalog.item("star_pearl"))).is_equal(1350)
	assert_int(ShopRules.price(_def, _catalog.item("rifle"))).is_equal(480)
	assert_int(ShopRules.price(_def, _catalog.item("minigun"))).is_equal(2340)


func test_buy_basic_stacks_and_never_sells_out() -> void:
	var profile: Profile = _profile(100)
	for k: int in 10:
		var deal: ShopRules.Deal = ShopRules.buy_basic(
			profile,
			_def,
			_catalog,
			LEE,
			"scrap_plating",
		)
		assert_int(deal).is_equal(ShopRules.Deal.DONE)
	assert_int(profile.stash.count_of("scrap_plating")).is_equal(10)
	assert_int(profile.stash.used()).is_equal(1)
	assert_int(profile.bit_pool.bits).is_equal(0)


func test_buy_basic_short_of_bits_changes_nothing() -> void:
	var profile: Profile = _profile(9)
	var deal: ShopRules.Deal = ShopRules.buy_basic(profile, _def, _catalog, LEE, "scrap_plating")
	assert_int(deal).is_equal(ShopRules.Deal.SHORT)
	assert_int(profile.bit_pool.bits).is_equal(9)
	assert_int(profile.stash.used()).is_equal(0)


func test_buy_basic_not_on_this_shelf_is_refused() -> void:
	var profile: Profile = _profile(9000)
	for id: String in ["tissue_sample", "star_pearl", "rifle"]:
		assert_int(ShopRules.buy_basic(profile, _def, _catalog, LEE, id)).is_equal(
			ShopRules.Deal.GONE
		)


func test_buy_with_a_full_stash_is_refused_unless_it_fits_a_stack() -> void:
	var profile: Profile = _profile(9000, { "scrap_plating": 1 })
	profile.stash.capacity = 1
	assert_int(ShopRules.buy_basic(profile, _def, _catalog, LEE, "servo_motor")).is_equal(
		ShopRules.Deal.FULL
	)
	assert_int(profile.bit_pool.bits).is_equal(9000)
	assert_int(ShopRules.buy_basic(profile, _def, _catalog, LEE, "scrap_plating")).is_equal(
		ShopRules.Deal.DONE
	)


func test_buy_lot_once_then_it_is_gone_until_new_stock() -> void:
	var profile: Profile = _profile(9000)
	var item: ItemDef = ShopRules.lot(profile, LEE, 0, _catalog)
	assert_int(ShopRules.buy_lot(profile, _def, _catalog, LEE, 0)).is_equal(ShopRules.Deal.DONE)
	assert_int(profile.bit_pool.bits).is_equal(9000 - ShopRules.price(_def, item))
	assert_int(profile.stash.count_of(item.id)).is_equal(1)
	assert_int(profile.stash.slots[0].buffs.size()).is_equal(_catalog.gear.buff_count)
	assert_int(ShopRules.buy_lot(profile, _def, _catalog, LEE, 0)).is_equal(ShopRules.Deal.GONE)
	_advance(profile, NOW + 1800)
	assert_object(ShopRules.lot(profile, LEE, 0, _catalog)).is_not_null()


func test_buy_lot_past_the_shelf_is_refused() -> void:
	var profile: Profile = _profile(9000)
	for index: int in [-1, ShopStock.LOTS]:
		assert_int(ShopRules.buy_lot(profile, _def, _catalog, LEE, index)).is_equal(
			ShopRules.Deal.GONE
		)


func test_has_epic_goes_out_once_it_is_sold() -> void:
	var profile: Profile = _profile(9000)
	profile.shop_lots[LEE] = ["boots_rare", "gyro_core", "star_pearl"]
	assert_bool(ShopRules.has_epic(profile, LEE, _catalog)).is_true()
	ShopRules.buy_lot(profile, _def, _catalog, LEE, 2)
	assert_bool(ShopRules.has_epic(profile, LEE, _catalog)).is_false()

# --- selling ---


func test_sell_pays_the_full_value_of_what_is_picked() -> void:
	var profile: Profile = _profile(5, { "gyro_core": 3, "smg": 1 })
	var sort: PodSort = _sort_of(profile)
	sort.toggle(sort.in_place(PodSort.POD)[0].uid)
	assert_int(ShopRules.sell(profile, sort)).is_equal(60)
	assert_int(profile.bit_pool.bits).is_equal(65)
	assert_int(profile.stash.count_of("gyro_core")).is_equal(0)
	assert_int(profile.stash.count_of("smg")).is_equal(1)


func test_sell_leaves_a_story_item_with_you() -> void:
	var profile: Profile = _profile(0, { "flight_recorder": 1 })
	var sort: PodSort = _sort_of(profile)
	sort.select_all(PodSort.POD)
	assert_int(ShopRules.sell(profile, sort)).is_equal(0)
	assert_int(profile.stash.count_of("flight_recorder")).is_equal(1)


func test_sell_a_gun_gives_its_mods_back_first() -> void:
	var profile: Profile = _profile(0, { "rifle": 1 })
	profile.stash.slots[0].set_mod(0, "scorcher")
	var sort: PodSort = _sort_of(profile)
	sort.select_all(PodSort.POD)
	assert_int(ShopRules.sell(profile, sort)).is_equal(_catalog.item("rifle").recycle_bits)
	assert_int(profile.stash.count_of("scorcher")).is_equal(1)


## No way to make bits by buying: not whole, and not in parts for the bench.
func test_nothing_sells_for_what_it_or_its_parts_cost() -> void:
	assert_array(Array(_def.check(_catalog))).is_empty()
	for item: ItemDef in _catalog.items.values():
		if item.recycle_bits > 0:
			assert_int(ShopRules.sale_value(_def, item, 1)).is_less(ShopRules.price(_def, item))
