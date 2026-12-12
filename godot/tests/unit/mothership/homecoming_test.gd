extends GdUnitTestSuite

var _def: MothershipDef


func before_test() -> void:
	_def = GameData.mothership()


func _kit(freebie: bool) -> RunKit:
	var kit := RunKit.new()
	kit.freebie = freebie
	kit.weapon_ids[0] = "smg" if freebie else "rifle"
	kit.grenades_bought = 1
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
	profile.guns[0] = PodSlot.make(1, "rifle", 1)
	assert_str(Homecoming.gun_line(_kit(true), profile, GameData.catalog())).is_equal(
		"SMG becomes yours (stash)"
	)
	profile.stash.capacity = 0
	assert_str(Homecoming.gun_line(_kit(true), profile, GameData.catalog())).is_equal(
		"SMG becomes yours (claim queue)"
	)


func test_homecoming_no_kit_says_nothing() -> void:
	assert_str(Homecoming.gun_line(null, Profile.new(), GameData.catalog())).is_empty()
	assert_str(Homecoming.refund_line(null, PackedInt32Array([1, 1]), _def)).is_empty()


func test_homecoming_refund_line_lists_what_comes_back() -> void:
	var line: String = Homecoming.refund_line(_kit(false), PackedInt32Array([1, 4]), _def)
	assert_str(line).is_equal("Unused supplies: 1 stim, 1 grenade  +80 bits refund")


func test_homecoming_refund_line_plural_stims() -> void:
	var line: String = Homecoming.refund_line(_kit(false), PackedInt32Array([2, 0]), _def)
	assert_str(line).is_equal("Unused supplies: 2 stims  +80 bits refund")


func test_homecoming_nothing_to_refund_says_nothing() -> void:
	assert_str(Homecoming.refund_line(_kit(false), PackedInt32Array([0, 0]), _def)).is_empty()
	assert_str(Homecoming.refund_line(_kit(true), PackedInt32Array([1, 1]), _def)).is_empty()


func test_homecoming_two_guns_return_together() -> void:
	var kit: RunKit = _kit(false)
	kit.weapon_ids[1] = "shotgun"
	var line: String = Homecoming.gun_line(kit, Profile.new(), GameData.catalog())
	assert_str(line).is_equal("RIFLE and SHOTGUN return to your loadout")
