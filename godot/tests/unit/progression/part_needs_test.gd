extends GdUnitTestSuite
## How many parts to hold on to, and which are spare (Drafts 64 and 70).

var _catalog: ItemCatalog = GameData.catalog()


## A content whose two open upgrades want 2 scrap each; real recipes.
func _needs(profile: Profile) -> PartNeeds:
	return PartNeeds.of(profile, _catalog, TestProgress.content())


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


## Draft 88: SELL SPARES never sells what the next copy takes.
func test_part_needs_keeps_the_parts_of_a_racked_piece() -> void:
	var recipe: Dictionary = _catalog.item("helmet_epic").recipe
	var part: String = recipe.keys()[0]
	var before: int = _needs(TestProgress.profile()).keep(part)
	var profile: Profile = TestProgress.profile()
	for bay: int in 8:
		profile.rack[bay] = TestGear.piece(bay + 1, "helmet_epic")
	var wanted: int = int(recipe[part]) * 8
	assert_int(_needs(profile).keep(part)).is_greater_equal(wanted)
	assert_int(_needs(profile).keep(part)).is_greater_equal(before)


func test_part_needs_keeps_enough_for_the_largest_recipe_not_known_yet() -> void:
	var needs: PartNeeds = _needs(TestProgress.profile())
	var largest: int = 0
	for item: ItemDef in _catalog.items.values():
		largest = maxi(largest, int(item.recipe.get("star_pearl", 0)))
	assert_int(largest).is_greater(0)
	assert_int(needs.keep("star_pearl")).is_greater_equal(largest)


## Draft 70: what you track is never sold as a spare, even in a shut tier.
func test_part_needs_keeps_the_parts_of_a_tracked_upgrade() -> void:
	var profile: Profile = TestProgress.profile()
	var before: PartNeeds = _needs(profile)
	profile.tracked = ["c"]
	assert_int(_needs(profile)._now["scrap_plating"]).is_equal(before._now["scrap_plating"] + 2)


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
