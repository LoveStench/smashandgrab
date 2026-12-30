extends GdUnitTestSuite
## BEST GEAR (Draft 101): the rarest loose things go on, and nothing else changes.

var _catalog: ItemCatalog = GameData.catalog()
var _none := Upgrades.new()


func _profile(items: Array) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 7)
	for id: String in items:
		ProfileDebug.add_item(profile, id, 1, _catalog)
	return profile


func test_best_gear_fills_empty_places() -> void:
	var profile: Profile = _profile(["smg", "helmet_common", "boots_common"])
	assert_int(BestGear.put_on(profile, _catalog, _none)).is_equal(3)
	assert_str(profile.guns[0].item_id).is_equal("smg")
	assert_int(Wardrobe.worn_count(profile.gear)).is_equal(2)


func test_best_gear_swaps_in_the_rarer_piece() -> void:
	var profile: Profile = _profile(["helmet_common"])
	BestGear.put_on(profile, _catalog, _none)
	ProfileDebug.add_item(profile, "helmet_epic", 1, _catalog)
	assert_int(BestGear.put_on(profile, _catalog, _none)).is_equal(1)
	assert_str(profile.gear[0].item_id).is_equal("helmet_epic")
	assert_int(profile.stash.count_of("helmet_common")).is_equal(1)


func test_best_gear_keeps_what_is_worn_when_as_rare() -> void:
	var profile: Profile = _profile(["helmet_common"])
	BestGear.put_on(profile, _catalog, _none)
	var worn: int = profile.gear[0].uid
	ProfileDebug.add_item(profile, "helmet_common", 1, _catalog)
	assert_object(BestGear.next(profile, _catalog, _none)).is_null()
	assert_int(BestGear.put_on(profile, _catalog, _none)).is_equal(0)
	assert_int(profile.gear[0].uid).is_equal(worn)


func test_best_gear_empty_stash_does_nothing() -> void:
	assert_int(BestGear.put_on(_profile([]), _catalog, _none)).is_equal(0)


func test_best_gear_three_guns_leaves_one() -> void:
	var profile: Profile = _profile(["smg", "smg", "smg"])
	assert_int(BestGear.put_on(profile, _catalog, _none)).is_equal(2)
	assert_int(profile.stash.count_of("smg")).is_equal(1)
