extends GdUnitTestSuite

const STIM := Quartermaster.Supply.STIM
const GRENADE := Quartermaster.Supply.GRENADE

var _def: MothershipDef
var _player: PlayerDef


func before_test() -> void:
	_def = MothershipDef.from_dict({ "stim_price": 40, "grenade_price": 40 })
	_player = GameData.player()
	_player.stim_cap = 5
	_player.grenade_cap = 5


func _cart(bits: int) -> Quartermaster:
	return Quartermaster.new(_def, _player, bits)


func test_quartermaster_empty_cart_costs_nothing() -> void:
	assert_int(_cart(0).cost()).is_equal(0)


func test_quartermaster_buy_takes_bits_from_the_cart() -> void:
	var cart: Quartermaster = _cart(100)
	assert_bool(cart.buy(GRENADE)).is_true()
	assert_bool(cart.buy(STIM)).is_true()
	assert_int(cart.cost()).is_equal(80)


func test_quartermaster_cannot_overspend() -> void:
	var cart: Quartermaster = _cart(39)
	assert_bool(cart.buy(STIM)).is_false()
	assert_int(cart.stims).is_equal(0)


func test_quartermaster_exactly_enough_bits_buys() -> void:
	var cart: Quartermaster = _cart(40)
	assert_bool(cart.buy(GRENADE)).is_true()
	assert_bool(cart.buy(GRENADE)).is_false()


func test_quartermaster_stims_and_grenades_stop_at_their_caps() -> void:
	var cart: Quartermaster = _cart(10000)
	for k: int in 9:
		cart.buy(STIM)
		cart.buy(GRENADE)
	assert_int(cart.stims).is_equal(5)
	assert_int(cart.grenades).is_equal(5)


func test_quartermaster_full_kit_costs_400() -> void:
	var cart: Quartermaster = _cart(10000)
	for k: int in 5:
		cart.buy(STIM)
		cart.buy(GRENADE)
	assert_int(cart.cost()).is_equal(400)


func test_quartermaster_sell_back_refunds_in_full() -> void:
	var cart: Quartermaster = _cart(80)
	cart.buy(STIM)
	cart.buy(STIM)
	assert_bool(cart.sell(STIM)).is_true()
	assert_int(cart.cost()).is_equal(40)
	assert_bool(cart.buy(STIM)).is_true()


func test_quartermaster_sell_with_nothing_bought_refused() -> void:
	assert_bool(_cart(100).sell(STIM)).is_false()


func test_quartermaster_free_supplies_cost_nothing_and_cannot_be_sold() -> void:
	_def.own_stims = 1
	var cart: Quartermaster = _cart(100)
	assert_int(cart.total(STIM)).is_equal(1)
	assert_int(cart.cost()).is_equal(0)
	assert_bool(cart.sell(STIM)).is_false()


func test_quartermaster_free_supplies_count_towards_the_cap() -> void:
	_def.own_grenades = 1
	var cart: Quartermaster = _cart(10000)
	for k: int in 9:
		cart.buy(GRENADE)
	assert_int(cart.grenades).is_equal(4)
	assert_int(cart.total(GRENADE)).is_equal(5)


func test_quartermaster_free_supplies_stop_at_a_smaller_cap() -> void:
	_def.own_stims = 9
	assert_int(_cart(0).total(STIM)).is_equal(5)


func test_quartermaster_locked_cart_has_no_free_supplies() -> void:
	_def.own_stims = 1
	var cart: Quartermaster = _cart(0)
	cart.locked = true
	assert_int(cart.total(STIM)).is_equal(0)


func test_quartermaster_locked_cart_refuses_both_ways() -> void:
	var cart: Quartermaster = _cart(1000)
	cart.buy(STIM)
	cart.locked = true
	assert_bool(cart.buy(STIM)).is_false()
	assert_bool(cart.sell(STIM)).is_false()


func test_quartermaster_negative_pool_counts_as_zero() -> void:
	var cart: Quartermaster = _cart(-50)
	assert_int(cart.bits).is_equal(0)
	assert_bool(cart.buy(STIM)).is_false()


func test_refund_only_what_was_bought() -> void:
	# 2 stims bought, 4 left (2 found): 2 come back.
	assert_int(Quartermaster.refund(_def, STIM, 2, 4)).is_equal(80)


func test_refund_only_what_is_left() -> void:
	assert_int(Quartermaster.refund(_def, GRENADE, 3, 1)).is_equal(40)


func test_refund_nothing_bought_or_nothing_left_is_zero() -> void:
	assert_int(Quartermaster.refund(_def, STIM, 0, 300)).is_equal(0)
	assert_int(Quartermaster.refund(_def, STIM, 3, 0)).is_equal(0)
	assert_int(Quartermaster.refund(_def, STIM, 3, -2)).is_equal(0)


func test_quartermaster_most_follows_the_player_caps() -> void:
	var player: PlayerDef = GameData.player()
	var cart := Quartermaster.new(_def, player, 9999)
	assert_int(cart.most(STIM)).is_equal(player.stim_cap)
	assert_int(cart.most(GRENADE)).is_equal(player.grenade_cap)
