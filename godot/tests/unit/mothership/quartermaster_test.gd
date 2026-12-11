extends GdUnitTestSuite

const AMMO := Quartermaster.Supply.AMMO
const STIM := Quartermaster.Supply.STIM
const GRENADE := Quartermaster.Supply.GRENADE

var _def: MothershipDef
var _player: PlayerDef


func before_test() -> void:
	_def = MothershipDef.from_dict(
		{
			"free_ammo": 100,
			"ammo_lot": 50,
			"ammo_lot_price": 15,
			"stim_price": 40,
			"grenade_price": 40,
		}
	)
	_player = GameData.player()
	_player.ammo_cap = 350
	_player.stim_cap = 5
	_player.grenade_cap = 5


func _cart(bits: int) -> Quartermaster:
	return Quartermaster.new(_def, _player, bits)


func test_quartermaster_free_ration_at_zero_bits() -> void:
	var cart: Quartermaster = _cart(0)
	assert_int(cart.ammo()).is_equal(100)
	assert_int(cart.cost()).is_equal(0)
	assert_int(cart.ammo_bought()).is_equal(0)


func test_quartermaster_buy_takes_bits_from_the_cart() -> void:
	var cart: Quartermaster = _cart(100)
	assert_bool(cart.buy(AMMO)).is_true()
	assert_bool(cart.buy(STIM)).is_true()
	assert_int(cart.cost()).is_equal(55)
	assert_int(cart.ammo()).is_equal(150)
	assert_int(cart.ammo_bought()).is_equal(50)


func test_quartermaster_cannot_overspend() -> void:
	var cart: Quartermaster = _cart(39)
	assert_bool(cart.buy(STIM)).is_false()
	assert_int(cart.stims).is_equal(0)


func test_quartermaster_exactly_enough_bits_buys() -> void:
	var cart: Quartermaster = _cart(40)
	assert_bool(cart.buy(GRENADE)).is_true()
	assert_bool(cart.buy(GRENADE)).is_false()


func test_quartermaster_ammo_stops_at_the_cap() -> void:
	var cart: Quartermaster = _cart(10000)
	for k: int in 10:
		cart.buy(AMMO)
	assert_int(cart.ammo_lots).is_equal(5)
	assert_int(cart.ammo()).is_equal(350)
	assert_int(cart.cost()).is_equal(75)


func test_quartermaster_stims_and_grenades_stop_at_their_caps() -> void:
	var cart: Quartermaster = _cart(10000)
	for k: int in 9:
		cart.buy(STIM)
		cart.buy(GRENADE)
	assert_int(cart.stims).is_equal(5)
	assert_int(cart.grenades).is_equal(5)


func test_quartermaster_full_kit_costs_475() -> void:
	var cart: Quartermaster = _cart(10000)
	for k: int in 5:
		cart.buy(AMMO)
		cart.buy(STIM)
		cart.buy(GRENADE)
	assert_int(cart.cost()).is_equal(475)


func test_quartermaster_last_lot_is_cut_at_the_cap() -> void:
	_def.ammo_lot = 60
	var cart: Quartermaster = _cart(10000)
	for k: int in 10:
		cart.buy(AMMO)
	assert_int(cart.ammo()).is_equal(350)
	assert_int(cart.ammo_bought()).is_equal(250)


func test_quartermaster_sell_back_refunds_in_full() -> void:
	var cart: Quartermaster = _cart(80)
	cart.buy(STIM)
	cart.buy(STIM)
	assert_bool(cart.sell(STIM)).is_true()
	assert_int(cart.cost()).is_equal(40)
	assert_bool(cart.buy(STIM)).is_true()


func test_quartermaster_sell_with_nothing_bought_refused() -> void:
	assert_bool(_cart(100).sell(AMMO)).is_false()


func test_quartermaster_locked_cart_refuses_both_ways() -> void:
	var cart: Quartermaster = _cart(1000)
	cart.buy(STIM)
	cart.locked = true
	assert_bool(cart.buy(STIM)).is_false()
	assert_bool(cart.sell(STIM)).is_false()


func test_quartermaster_negative_pool_counts_as_zero() -> void:
	var cart: Quartermaster = _cart(-50)
	assert_int(cart.bits).is_equal(0)
	assert_bool(cart.buy(AMMO)).is_false()


func test_refund_only_what_was_bought() -> void:
	# 2 stims bought, 4 left (2 found): 2 come back.
	assert_int(Quartermaster.refund(_def, STIM, 2, 4)).is_equal(80)


func test_refund_only_what_is_left() -> void:
	assert_int(Quartermaster.refund(_def, GRENADE, 3, 1)).is_equal(40)


func test_refund_ammo_at_the_lot_price_rounded_down() -> void:
	# 37 rounds at 15 bits per 50 = 11.1.
	assert_int(Quartermaster.refund(_def, AMMO, 100, 37)).is_equal(11)
	assert_int(Quartermaster.refund(_def, AMMO, 250, 350)).is_equal(75)


func test_refund_nothing_bought_or_nothing_left_is_zero() -> void:
	assert_int(Quartermaster.refund(_def, AMMO, 0, 300)).is_equal(0)
	assert_int(Quartermaster.refund(_def, STIM, 3, 0)).is_equal(0)
	assert_int(Quartermaster.refund(_def, STIM, 3, -2)).is_equal(0)
