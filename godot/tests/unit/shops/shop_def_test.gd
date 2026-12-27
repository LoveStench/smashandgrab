extends GdUnitTestSuite
## The lint's rules for data/shops.json.

var _catalog: ItemCatalog = GameData.catalog()
var _npcs := PackedStringArray(["mabel_brasswell"])


func _shop(changes: Dictionary = { }) -> Dictionary:
	var shop: Dictionary = {
		"npc": "mabel_brasswell",
		"basics": ["scrap_plating"],
		"sells": ["metal_gun"],
		"parts": ["gyro_core", "star_pearl"],
	}
	shop.merge(changes, true)
	return { "shops": [shop] }


func test_shop_def_good_shop_is_clean() -> void:
	assert_array(Array(ShopDef.cross_check(_shop(), _npcs))).is_empty()
	assert_array(Array(ShopDef.from_dict(_shop()).check(_catalog))).is_empty()


func test_shop_def_unknown_npc_and_kind_are_reported() -> void:
	var problems: PackedStringArray = ShopDef.cross_check(
		_shop({ "npc": "nobody", "sells": ["hats"] }),
		_npcs,
	)
	assert_int(problems.size()).is_equal(2)


func test_shop_def_rare_basic_and_wrong_parts_are_reported() -> void:
	var bad: Dictionary = _shop(
		{ "basics": ["gyro_core"], "parts": ["scrap_plating", "rifle", "gyro_core", "star_pearl"] }
	)
	var text: String = "\n".join(ShopDef.from_dict(bad).check(_catalog))
	assert_str(text).contains("'gyro_core' is too rare")
	assert_str(text).contains("'scrap_plating' must be rare or epic")
	assert_str(text).contains("'rifle' is not a part")


func test_shop_def_cheap_parts_that_make_bits_are_reported() -> void:
	var cheap: Dictionary = _shop()
	cheap["part_rates"] = { "common": 1.0 }
	assert_str("\n".join(ShopDef.from_dict(cheap).check(_catalog))).contains(
		"sells for more than its parts cost"
	)


func test_shop_def_wrong_rarity_and_rate_below_one_are_reported() -> void:
	var bad: Dictionary = _shop()
	bad["part_rates"] = { "shiny": 5.0, "rare": 0.5 }
	bad["item_rates"] = { }
	var text: String = "\n".join(ShopDef.cross_check(bad, _npcs))
	assert_str(text).contains("'shiny' is not a rarity")
	assert_str(text).contains("the rate for rare must be at least 1")
	assert_str(text).contains("'item_rates' needs a rate for each rarity")


func test_shop_def_rarity_without_a_rate_costs_the_dearest() -> void:
	var def := ShopDef.new()
	def.item_rates = { "common": 2.0, "rare": 9.0 }
	assert_float(def.rate_of(_catalog.item("minigun"))).is_equal(9.0)
