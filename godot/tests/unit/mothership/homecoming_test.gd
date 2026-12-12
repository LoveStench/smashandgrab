extends GdUnitTestSuite

var _def: MothershipDef


func before_test() -> void:
	_def = GameData.mothership()
	# Fixed numbers: these tests check the rules, not the balance in data/.
	_def.free_ammo = 100
	_def.ammo_lot = 50
	_def.freebie_ammo = 150


func _kit(freebie: bool) -> RunKit:
	var kit := RunKit.new()
	kit.freebie = freebie
	kit.weapon_id = "smg" if freebie else "rifle"
	kit.ammo_bought = 150
	kit.stims_bought = 2
	return kit


func test_homecoming_own_gun_returns_to_the_loadout() -> void:
	var line: String = Homecoming.gun_line(_kit(false), Profile.new(), GameData.catalog())
	assert_str(line).is_equal("RIFLE returns to your loadout")


func test_homecoming_freebie_gun_names_where_it_lands() -> void:
	var profile := Profile.new()
	assert_str(Homecoming.gun_line(_kit(true), profile, GameData.catalog())).is_equal(
		"SMG becomes yours (loadout)"
	)
	profile.loadout_primary = PodSlot.make(1, "rifle", 1)
	assert_str(Homecoming.gun_line(_kit(true), profile, GameData.catalog())).is_equal(
		"SMG becomes yours (stash)"
	)
	profile.stash.capacity = 0
	assert_str(Homecoming.gun_line(_kit(true), profile, GameData.catalog())).is_equal(
		"SMG becomes yours (claim queue)"
	)


func test_homecoming_no_kit_says_nothing() -> void:
	assert_str(Homecoming.gun_line(null, Profile.new(), GameData.catalog())).is_empty()
	assert_str(Homecoming.refund_line(null, PackedInt32Array([1, 1, 1]), _def)).is_empty()


func test_homecoming_refund_line_lists_what_comes_back() -> void:
	var line: String = Homecoming.refund_line(_kit(false), PackedInt32Array([150, 1, 4]), _def)
	assert_str(line).is_equal("Unused supplies: 150 ammo, 1 stim  +85 bits refund")


func test_homecoming_refund_line_plural_stims() -> void:
	var line: String = Homecoming.refund_line(_kit(false), PackedInt32Array([0, 2, 0]), _def)
	assert_str(line).is_equal("Unused supplies: 2 stims  +80 bits refund")


func test_homecoming_nothing_to_refund_says_nothing() -> void:
	assert_str(Homecoming.refund_line(_kit(false), PackedInt32Array([0, 0, 0]), _def)).is_empty()
	assert_str(Homecoming.refund_line(_kit(true), PackedInt32Array([150, 1, 1]), _def)).is_empty()
