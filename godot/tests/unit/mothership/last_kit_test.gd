extends GdUnitTestSuite
## The supplies bought for the last launch, and the cart filled with them again
## (Draft 64).

var _catalog: ItemCatalog = GameData.catalog()
var _profile: Profile
var _def: MothershipDef = GameData.mothership()


func before_test() -> void:
	_profile = TestProgress.profile(900, { "shotgun": 1 })
	Armory.equip(_profile, 0, _profile.stash.slots[0].uid, _catalog)


func _launch() -> void:
	var loadout := Loadout.new(_def, GameData.player(), _profile.bit_pool.bits, false)
	loadout.cart.buy(Quartermaster.Supply.STIM)
	LaunchRules.launch(_profile, loadout, _def)


func test_last_kit_remembers_the_supplies() -> void:
	_launch()
	var kit: LastKit = _profile.last_kit
	assert_array([kit.stims, kit.grenades]).is_equal([1, 0])


func test_last_kit_not_changed_by_a_freebie_launch() -> void:
	_launch()
	var kit: LastKit = _profile.last_kit
	LaunchRules.launch(_profile, Loadout.new(_def, GameData.player(), 0, true), _def)
	assert_object(_profile.last_kit).is_same(kit)


func test_last_kit_survives_the_save() -> void:
	_launch()
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(_profile)))
	var back: Profile = SaveCodec.new(_catalog).decode(data)
	assert_dict(back.last_kit.to_dict()).is_equal({ "stims": 1, "grenades": 0 })


func test_last_kit_save_without_one_or_with_bad_numbers_still_loads() -> void:
	assert_object(LastKit.from_dict(null)).is_null()
	assert_dict(LastKit.from_dict({ "stims": -3 }).to_dict()).is_equal(
		{ "stims": 0, "grenades": 0 }
	)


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
