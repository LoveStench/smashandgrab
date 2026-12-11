extends GdUnitTestSuite

var _def: MothershipDef
var _player: PlayerDef


func before_test() -> void:
	_def = GameData.mothership()
	_player = GameData.player()


func test_loadout_default_without_a_gun_is_the_freebie() -> void:
	var loadout: Loadout = Loadout.default_for(Profile.new(), _def, _player)
	assert_bool(loadout.freebie).is_true()
	assert_bool(loadout.cart.locked).is_true()


func test_loadout_default_with_a_gun_is_your_own_with_the_free_ration() -> void:
	var profile := Profile.new()
	profile.loadout_primary = PodSlot.make(1, "rifle", 1)
	profile.bit_pool.bits = 500
	var loadout: Loadout = Loadout.default_for(profile, _def, _player)
	assert_bool(loadout.freebie).is_false()
	assert_int(loadout.cart.cost()).is_equal(0)
	assert_int(loadout.cart.ammo()).is_equal(_def.free_ammo)
	assert_int(loadout.cart.bits).is_equal(500)


func test_freebie_cannot_add() -> void:
	var loadout := Loadout.new(_def, _player, 1000, true)
	assert_bool(loadout.cart.buy(Quartermaster.Supply.STIM)).is_false()
	assert_int(loadout.cart.cost()).is_equal(0)


func test_loadout_switching_to_the_freebie_empties_the_cart() -> void:
	var loadout := Loadout.new(_def, _player, 1000, false)
	loadout.cart.buy(Quartermaster.Supply.GRENADE)
	loadout.set_freebie(true)
	assert_int(loadout.cart.cost()).is_equal(0)
	loadout.set_freebie(false)
	assert_bool(loadout.cart.buy(Quartermaster.Supply.GRENADE)).is_true()
