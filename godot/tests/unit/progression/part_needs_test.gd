extends GdUnitTestSuite
## What parts are for, and which are spare (Draft 64).

var _catalog: ItemCatalog = GameData.catalog()


## A content whose next upgrade wants 2 scrap; real recipes.
func _needs(profile: Profile) -> PartNeeds:
	return PartNeeds.of(profile, _catalog, TestProgress.content())


func test_part_needs_line_names_the_next_upgrade_and_counts_the_rest() -> void:
	var line: String = _needs(TestProgress.profile()).line("scrap_plating", 1)
	assert_str(line).starts_with("For a x2")


func test_part_needs_line_is_empty_for_a_gun() -> void:
	assert_str(_needs(TestProgress.profile()).line("rifle")).is_empty()


func test_part_needs_spares_leave_what_is_kept() -> void:
	var needs: PartNeeds = _needs(TestProgress.profile())
	var keep: int = needs.keep("scrap_plating")
	assert_int(keep).is_greater_equal(2)
	var profile: Profile = TestProgress.profile(0, { "scrap_plating": keep + 3, "rifle": 2 })
	assert_dict(needs.spares(profile.stash)).is_equal({ "scrap_plating": 3 })


func test_part_needs_spares_none_at_the_kept_count() -> void:
	var needs: PartNeeds = _needs(TestProgress.profile())
	var profile: Profile = TestProgress.profile(0, { "scrap_plating": needs.keep("scrap_plating") })
	assert_dict(needs.spares(profile.stash)).is_empty()


func test_part_needs_keeps_enough_for_the_largest_recipe_not_known_yet() -> void:
	var needs: PartNeeds = _needs(TestProgress.profile())
	var largest: int = 0
	for item: ItemDef in _catalog.items.values():
		largest = maxi(largest, int(item.recipe.get("star_pearl", 0)))
	assert_int(largest).is_greater(0)
	assert_int(needs.keep("star_pearl")).is_greater_equal(largest)


func test_part_needs_quest_line_only_while_the_quest_is_open() -> void:
	var profile: Profile = TestProgress.profile()
	assert_str(_needs(profile).quest_line("scrap_plating")).is_empty()


func test_sell_items_pays_and_leaves_the_rest() -> void:
	var def: ShopDef = GameData.shops()
	var profile: Profile = TestProgress.profile(0, { "scrap_plating": 10 })
	var items: Dictionary[String, int] = { "scrap_plating": 4 }
	var paid: int = ShopRules.sell_items(profile, def, _catalog, items)
	assert_int(paid).is_equal(ShopRules.sale_value(def, _catalog.item("scrap_plating"), 4))
	assert_int(profile.bit_pool.bits).is_equal(paid)
	assert_int(profile.stash.count_of("scrap_plating")).is_equal(6)


func test_sell_items_short_changes_nothing() -> void:
	var profile: Profile = TestProgress.profile(0, { "scrap_plating": 1 })
	var items: Dictionary[String, int] = { "scrap_plating": 4 }
	assert_int(ShopRules.sell_items(profile, GameData.shops(), _catalog, items)).is_equal(0)
	assert_int(profile.stash.count_of("scrap_plating")).is_equal(1)
