extends GdUnitTestSuite
## The kit you last launched with, and putting it back on (Draft 64).

var _catalog: ItemCatalog = GameData.catalog()
var _profile: Profile
var _def: MothershipDef = GameData.mothership()


func before_test() -> void:
	_profile = TestProgress.profile(
		900,
		{ "shotgun": 1, "smg": 1, "helmet_rare": 1, "scorcher": 1 },
	)


func _uid(item_id: String) -> int:
	for slot: PodSlot in _profile.stash.slots:
		if slot.item_id == item_id:
			return slot.uid
	return -1


func _upgrades() -> Upgrades:
	return Upgrades.of(_profile, GameData.progression())


func _arm() -> void:
	Armory.equip(_profile, 0, _uid("shotgun"), _catalog)
	Armory.equip(_profile, 1, _uid("smg"), _catalog)
	Wardrobe.wear(_profile, 0, _uid("helmet_rare"), _catalog)
	ModRules.fit(_profile, _profile.guns[0], 0, _uid("scorcher"), _catalog)


func _launch(stims: int = 1) -> void:
	var loadout := Loadout.new(_def, GameData.player(), _profile.bit_pool.bits, false)
	for k: int in stims:
		loadout.cart.buy(Quartermaster.Supply.STIM)
	LaunchRules.launch(_profile, loadout, _def)


func test_last_kit_remembers_guns_mods_gear_and_supplies() -> void:
	_arm()
	_launch()
	var kit: LastKit = _profile.last_kit
	assert_int(kit.guns.size()).is_equal(2)
	assert_str(kit.guns[0].id).is_equal("shotgun")
	assert_str(kit.guns[0].mods[0]).is_equal("scorcher")
	assert_str(kit.gear[0]).is_equal("helmet_rare")
	assert_array([kit.stims, kit.grenades]).is_equal([1, 0])


func test_last_kit_not_changed_by_a_freebie_launch() -> void:
	_arm()
	_launch()
	var kit: LastKit = _profile.last_kit
	LaunchRules.launch(_profile, Loadout.new(_def, GameData.player(), 0, true), _def)
	assert_object(_profile.last_kit).is_same(kit)


func test_last_kit_rebuild_puts_everything_back_on() -> void:
	_arm()
	_launch()
	for id: String in ["shotgun", "smg", "helmet_rare", "scorcher"]:
		ProfileDebug.add_item(_profile, id, 1, _catalog)
	assert_bool(_profile.last_kit.differs(_profile)).is_true()
	assert_array(Array(_profile.last_kit.rebuild(_profile, _catalog, _upgrades()))).is_empty()
	assert_str(_profile.guns[0].mod_in(0)).is_equal("scorcher")
	assert_str(_profile.guns[1].item_id).is_equal("smg")
	assert_str(_profile.gear[0].item_id).is_equal("helmet_rare")
	assert_int(_profile.stash.used()).is_equal(0)
	assert_bool(_profile.last_kit.differs(_profile)).is_false()


func test_last_kit_rebuild_names_what_is_missing_and_does_the_rest() -> void:
	_arm()
	_launch()
	ProfileDebug.add_item(_profile, "smg", 1, _catalog)
	var missing: PackedStringArray = _profile.last_kit.rebuild(_profile, _catalog, _upgrades())
	assert_array(Array(missing)).contains_exactly(["shotgun", "helmet_rare"])
	assert_str(_profile.guns[0].item_id).is_equal("smg")
	assert_object(_profile.guns[1]).is_null()


func test_last_kit_rebuild_keeps_what_it_replaces() -> void:
	_arm()
	_launch()
	ProfileDebug.add_item(_profile, "rifle", 1, _catalog)
	Armory.equip(_profile, 0, _uid("rifle"), _catalog)
	ProfileDebug.add_item(_profile, "shotgun", 1, _catalog)
	_profile.last_kit.rebuild(_profile, _catalog, _upgrades())
	assert_str(_profile.guns[0].item_id).is_equal("shotgun")
	assert_int(_profile.stash.count_of("rifle")).is_equal(1)


func test_last_kit_survives_the_save() -> void:
	_arm()
	_launch()
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(_profile)))
	var back: Profile = SaveCodec.new(_catalog).decode(data)
	assert_dict(back.last_kit.to_dict()).is_equal(_profile.last_kit.to_dict())


func test_last_kit_save_without_one_or_with_an_unknown_gun_still_loads() -> void:
	assert_object(LastKit.from_dict(null, _catalog)).is_null()
	assert_object(LastKit.from_dict({ "guns": [{ "id": "no_such" }] }, _catalog)).is_null()


func test_quartermaster_refill_stops_at_the_bits() -> void:
	var kit := LastKit.new()
	kit.stims = 2
	kit.grenades = 1
	var cart := Quartermaster.new(_def, GameData.player(), _def.stim_price)
	cart.refill(kit)
	assert_array([cart.stims, cart.grenades]).is_equal([1, 0])


func test_quartermaster_refill_does_nothing_when_locked_or_with_no_kit() -> void:
	var cart := Quartermaster.new(_def, GameData.player(), 900)
	cart.refill(null)
	var kit := LastKit.new()
	kit.stims = 1
	cart.locked = true
	cart.refill(kit)
	assert_int(cart.cost()).is_equal(0)


## Draft 67: what REBUILD AND GO would not find, before it is pressed.
func test_last_kit_missing_counts_pairs_and_mods() -> void:
	var kit: LastKit = LastKit.from_dict(
		{ "guns": [{ "id": "smg", "pair": true, "mods": ["scorcher"] }], "gear": ["boots_rare"] },
		_catalog,
	)
	assert_array(Array(kit.missing(_profile))).is_equal(["smg", "boots_rare"])
	assert_bool(kit.has_gun(_profile)).is_true()


func test_last_kit_with_its_gun_gone_has_none() -> void:
	var kit: LastKit = LastKit.from_dict({ "guns": [{ "id": "rifle" }] }, _catalog)
	assert_bool(kit.has_gun(_profile)).is_false()
