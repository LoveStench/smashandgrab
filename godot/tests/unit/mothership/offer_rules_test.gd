extends GdUnitTestSuite
## OfferRules (Drafts 44-45): windows only move forwards, a new small window
## clears the rerolls, and a reroll costs a flat price.


func _def() -> OfferDef:
	var def := OfferDef.new()
	def.small_window_seconds = 1800
	def.event_window_seconds = 7200
	def.reroll_bits = 100
	return def


func _profile(bits: int = 0) -> Profile:
	var profile := Profile.new()
	profile.bit_pool.bits = bits
	return profile


func test_offer_rules_advance_moves_to_the_windows_of_now() -> void:
	var profile: Profile = _profile()
	assert_bool(OfferRules.advance(profile, _def(), 7300)).is_true()
	assert_array([profile.offer_window, profile.event_window]).is_equal([4, 1])


func test_offer_rules_advance_in_the_same_window_changes_nothing() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	assert_bool(OfferRules.advance(profile, _def(), 7400)).is_false()


func test_offer_rules_new_small_window_clears_the_rerolls() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	profile.offer_rerolls = 3
	OfferRules.advance(profile, _def(), 9000)
	assert_int(profile.offer_rerolls).is_equal(0)


func test_offer_rules_clock_set_back_keeps_the_offer() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 9000)
	profile.offer_rerolls = 2
	OfferRules.advance(profile, _def(), 100)
	assert_array([profile.offer_window, profile.offer_rerolls, profile.event_window]).is_equal(
		[5, 2, 1]
	)


func test_offer_rules_reroll_pays_the_price_and_counts() -> void:
	var profile: Profile = _profile(250)
	assert_bool(OfferRules.reroll(profile, _def())).is_true()
	assert_array([profile.bit_pool.bits, profile.offer_rerolls]).is_equal([150, 1])


func test_offer_rules_reroll_with_exactly_the_price_is_allowed() -> void:
	var profile: Profile = _profile(100)
	assert_bool(OfferRules.reroll(profile, _def())).is_true()
	assert_int(profile.bit_pool.bits).is_equal(0)


func test_offer_rules_reroll_short_of_bits_is_refused_with_no_change() -> void:
	var profile: Profile = _profile(99)
	assert_bool(OfferRules.reroll(profile, _def())).is_false()
	assert_array([profile.bit_pool.bits, profile.offer_rerolls]).is_equal([99, 0])


func test_offer_rules_free_reroll_needs_no_bits() -> void:
	var def: OfferDef = _def()
	def.reroll_bits = 0
	assert_bool(OfferRules.reroll(_profile(0), def)).is_true()


func test_offer_rules_countdowns_run_to_each_window_end() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	assert_int(OfferRules.small_seconds_left(profile, _def(), 7300)).is_equal(1700)
	assert_int(OfferRules.event_seconds_left(profile, _def(), 7300)).is_equal(7100)
