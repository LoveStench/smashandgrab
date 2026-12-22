extends GdUnitTestSuite
## Fitting mods and pairing guns (Draft 58): nothing is ever lost or doubled.

var _catalog: ItemCatalog
var _profile: Profile


func before_test() -> void:
	_catalog = GameData.catalog()
	_profile = Profile.new()


func _add(id: String) -> int:
	var kept: Array[PodSlot] = [PodSlot.make(_profile.take_uid(), id, 1)]
	_profile.stash.store(kept)
	return _profile.stash.slots.back().uid


func _gun(id: String) -> PodSlot:
	_profile.guns[0] = PodSlot.make(_profile.take_uid(), id, 1)
	return _profile.guns[0]


func test_fit_moves_the_mod_from_the_stash_to_the_gun() -> void:
	var gun: PodSlot = _gun("rifle")
	assert_bool(ModRules.fit(_profile, gun, 0, _add("scorcher"), _catalog)).is_true()
	assert_str(gun.mod_in(0)).is_equal("scorcher")
	assert_int(_profile.stash.used()).is_equal(0)


func test_fit_over_another_puts_the_old_one_back() -> void:
	var gun: PodSlot = _gun("rifle")
	gun.set_mod(0, "wide_bore")
	assert_bool(ModRules.fit(_profile, gun, 0, _add("scorcher"), _catalog)).is_true()
	assert_int(_profile.stash.count_of("wide_bore")).is_equal(1)
	assert_int(_profile.stash.used()).is_equal(1)


func test_fit_wrong_slot_or_wrong_gun_changes_nothing() -> void:
	var uid: int = _add("scorcher")
	assert_bool(ModRules.fit(_profile, _gun("rifle"), 1, uid, _catalog)).is_false()
	assert_bool(ModRules.fit(_profile, _gun("maw"), 0, uid, _catalog)).is_false()
	assert_int(_profile.stash.count_of("scorcher")).is_equal(1)


func test_remove_from_an_empty_slot_is_refused() -> void:
	assert_bool(ModRules.remove(_profile, _gun("rifle"), 0)).is_false()


func test_swap_moves_a_mod_between_guns() -> void:
	var from: PodSlot = _gun("rifle")
	from.set_mod(0, "scorcher")
	var to := PodSlot.make(99, "smg", 1)
	to.set_mod(0, "wide_bore")
	assert_bool(ModRules.swap(from, to, 0, _catalog)).is_true()
	assert_str(to.mod_in(0)).is_equal("scorcher")
	assert_str(from.mod_in(0)).is_equal("wide_bore")


func test_pair_takes_only_the_same_one_handed_gun() -> void:
	var gun: PodSlot = _gun("smg")
	assert_bool(ModRules.pair(_profile, gun, _add("revolver"), _catalog)).is_false()
	assert_bool(ModRules.pair(_profile, gun, _add("smg"), _catalog)).is_true()
	assert_str(gun.off_hand.item_id).is_equal("smg")
	assert_bool(ModRules.can_pair(_gun("rifle"), _catalog)).is_false()


func test_unpair_puts_the_second_gun_back_with_its_mods() -> void:
	var gun: PodSlot = _gun("smg")
	gun.off_hand = PodSlot.make(_profile.take_uid(), "smg", 1)
	gun.off_hand.set_mod(0, "scorcher")
	assert_bool(ModRules.unpair(_profile, gun)).is_true()
	assert_object(gun.off_hand).is_null()
	assert_str(_profile.stash.slots[0].mod_in(0)).is_equal("scorcher")


func test_strip_before_recycling_keeps_the_mods() -> void:
	var uid: int = _add("smg")
	_profile.stash.slots[0].set_mod(0, "scorcher")
	assert_bool(ModRules.strip(_profile, [uid] as Array[int], 1)).is_true()
	assert_int(_profile.stash.count_of("scorcher")).is_equal(1)
	assert_array(_profile.stash.slots[0].fitted()).is_empty()
