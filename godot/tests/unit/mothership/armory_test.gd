extends GdUnitTestSuite
## Armory (Stage 5 step 5, Draft 32 D2): the stash's guns and the equip swap.

var _catalog: ItemCatalog


func before_test() -> void:
	_catalog = GameData.catalog()


func _profile(primary: String, stash_ids: Array[String]) -> Profile:
	var profile := Profile.new()
	if not primary.is_empty():
		profile.loadout_primary = PodSlot.make(profile.take_uid(), primary, 1)
	for id: String in stash_ids:
		var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), id, 1)]
		profile.stash.store(kept)
	return profile


func test_armory_guns_in_lists_only_weapons() -> void:
	var profile: Profile = _profile("", ["scrap_plating", "shotgun", "flight_recorder", "smg"])
	var guns: Array[PodSlot] = Armory.guns_in(profile.stash, _catalog)
	assert_array(
		guns.map(
			func(s: PodSlot) -> String:
				return s.item_id,
		)
	).contains_exactly(["shotgun", "smg"])


func test_armory_guns_in_empty_stash_is_empty() -> void:
	assert_array(Armory.guns_in(Stash.new(), _catalog)).is_empty()


func test_armory_equip_swaps_the_gun_into_the_freed_slot() -> void:
	var profile: Profile = _profile("rifle", ["scrap_plating", "shotgun", "smg"])
	var shotgun_uid: int = profile.stash.slots[1].uid
	assert_bool(Armory.equip(profile, shotgun_uid, _catalog)).is_true()
	assert_str(profile.loadout_primary.item_id).is_equal("shotgun")
	assert_int(profile.loadout_primary.uid).is_equal(shotgun_uid)
	assert_str(profile.stash.slots[1].item_id).is_equal("rifle")
	assert_int(profile.stash.used()).is_equal(3)


func test_armory_equip_with_an_empty_loadout_leaves_the_stash_one_smaller() -> void:
	var profile: Profile = _profile("", ["shotgun", "scrap_plating"])
	assert_bool(Armory.equip(profile, profile.stash.slots[0].uid, _catalog)).is_true()
	assert_str(profile.loadout_primary.item_id).is_equal("shotgun")
	assert_int(profile.stash.used()).is_equal(1)


func test_armory_equip_with_a_full_stash_still_fits() -> void:
	var ids: Array[String] = []
	for k: int in 60:
		ids.append("smg" if k == 0 else "scrap_plating")
	var profile: Profile = _profile("rifle", ids)
	assert_bool(Armory.equip(profile, profile.stash.slots[0].uid, _catalog)).is_true()
	assert_int(profile.stash.used()).is_equal(60)
	assert_str(profile.stash.slots[0].item_id).is_equal("rifle")


func test_armory_equip_refuses_a_non_gun_without_change() -> void:
	var profile: Profile = _profile("rifle", ["scrap_plating"])
	assert_bool(Armory.equip(profile, profile.stash.slots[0].uid, _catalog)).is_false()
	assert_str(profile.loadout_primary.item_id).is_equal("rifle")
	assert_str(profile.stash.slots[0].item_id).is_equal("scrap_plating")


func test_armory_equip_refuses_an_unknown_uid() -> void:
	var profile: Profile = _profile("rifle", ["smg"])
	assert_bool(Armory.equip(profile, 9999, _catalog)).is_false()
	assert_str(profile.loadout_primary.item_id).is_equal("rifle")
	assert_int(profile.stash.used()).is_equal(1)
