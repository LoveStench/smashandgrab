extends GdUnitTestSuite
## What the four shops stock (Draft 60), over many seeds of the real data.

const SEEDS := 400
const LEE := "chief_engineer_lee"
const MABEL := "mabel_brasswell"
const DOCTOR := "the_good_doctor"
const UMBRA := "mother_umbra"
const FLESH: Array[String] = ["flesh_blueprints"]

var _catalog: ItemCatalog = GameData.catalog()
var _def: ShopDef = GameData.shops()
var _all := PackedStringArray([LEE, MABEL, DOCTOR, UMBRA])


func _roll(
	stock_seed: int,
	open: PackedStringArray = _all,
	effects: Array[String] = FLESH,
) -> Dictionary[String, Array]:
	return ShopStock.roll(_def, _catalog, open, effects, stock_seed)


func test_stock_same_seed_gives_the_same_lots() -> void:
	assert_dict(_roll(77)).is_equal(_roll(77))
	assert_dict(_roll(77)).is_not_equal(_roll(78))


func test_stock_every_shop_has_three_different_lots() -> void:
	for k: int in SEEDS:
		var stock: Dictionary[String, Array] = _roll(k, _all, [] as Array[String])
		for npc: String in _all:
			var seen: Dictionary = { }
			for id: String in stock[npc]:
				assert_object(_catalog.item(id)).is_not_null()
				seen[id] = true
			assert_int(seen.size()).is_equal(ShopStock.LOTS)


## Never monster parts, hearts, story items, blueprints, ritual items or
## anything prismatic; and only rares and epics.
func test_stock_never_holds_a_banned_item() -> void:
	for k: int in SEEDS:
		for ids: Array in _roll(k).values():
			for id: String in ids:
				var item: ItemDef = _catalog.item(id)
				assert_array(["component", "weapon", "gear", "mod"]).contains([item.kind])
				assert_bool(item.ritual_only).is_false()
				assert_bool(item.trophy).is_false()
				assert_array(ShopStock.TIERS).contains([item.tier])


func test_stock_each_shop_keeps_to_its_own_goods() -> void:
	for k: int in SEEDS:
		var stock: Dictionary[String, Array] = _roll(k)
		for keeper: ShopKeeper in _def.shops:
			for id: String in stock[keeper.npc]:
				var category: String = ShopStock.category_of(_catalog.item(id), _catalog)
				assert_bool(keeper.sells.has(category) or keeper.parts.has(id)).is_true()


func test_stock_first_lot_is_always_a_complete_item() -> void:
	for k: int in SEEDS:
		for ids: Array in _roll(k).values():
			assert_str(_catalog.item(ids[0]).kind).is_not_equal("component")


## The last lot is an epic in exactly one shop, and a rare in the others.
func test_stock_one_shop_of_the_four_has_the_sure_epic() -> void:
	var found: Dictionary = { }
	for k: int in SEEDS:
		var stock: Dictionary[String, Array] = _roll(k)
		var sure: Array = _all_with_epic_last(stock)
		assert_int(sure.size()).is_equal(1)
		found[sure[0]] = true
	assert_int(found.size()).is_equal(_all.size())


func _all_with_epic_last(stock: Dictionary[String, Array]) -> Array:
	return stock.keys().filter(
		func(npc: String) -> bool:
			return _catalog.item(stock[npc][ShopStock.LOTS - 1]).tier == Rarity.EPIC,
	)


func test_stock_sure_epic_is_never_in_a_shut_shop() -> void:
	for k: int in SEEDS:
		var stock: Dictionary[String, Array] = _roll(k, PackedStringArray([LEE, MABEL, DOCTOR]))
		assert_array(_all_with_epic_last(stock)).not_contains([UMBRA])


func test_stock_other_lots_are_epic_about_one_time_in_ten() -> void:
	var epics: int = 0
	for k: int in SEEDS:
		for ids: Array in _roll(k).values():
			epics += 1 if _catalog.item(ids[0]).tier == Rarity.EPIC else 0
	assert_float(epics / float(SEEDS * 4)).is_equal_approx(_def.epic_chance, 0.03)


func test_stock_flesh_guns_wait_for_the_doctors_upgrade() -> void:
	var with: int = 0
	for k: int in SEEDS:
		for id: String in _roll(k, _all, [] as Array[String])[UMBRA]:
			assert_str(_catalog.item(id).kind).is_not_equal("weapon")
		for id: String in _roll(k)[UMBRA]:
			with += 1 if _catalog.item(id).kind == "weapon" else 0
	assert_int(with).is_greater(0)


func test_category_of_things_no_shop_sells_is_empty() -> void:
	for id: String in [
		"black_heart",
		"rust_finger",
		"flight_recorder",
		"rpg_blueprint",
		"quiet_heart",
	]:
		assert_str(ShopStock.category_of(_catalog.item(id), _catalog)).is_empty()


func test_category_of_a_signature_mod_follows_its_gun() -> void:
	assert_str(ShopStock.category_of(_catalog.item("barbed_tongue"), _catalog)).is_equal(
		"flesh_mod"
	)
	assert_str(ShopStock.category_of(_catalog.item("winch"), _catalog)).is_equal("metal_mod")
