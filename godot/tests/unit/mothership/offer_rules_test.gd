extends GdUnitTestSuite
## OfferRules (Drafts 44-45 and 59): windows only move forwards, and a new
## small window sends the hulks rituals called away. (The paid reroll is cut.)


func _def() -> OfferDef:
	var def := OfferDef.new()
	def.small_window_seconds = 1800
	def.event_window_seconds = 7200
	return def


func _profile() -> Profile:
	return Profile.new()


func _summon() -> HulkSummon:
	return HulkSummon.make(5, "hard", PackedStringArray(["flesh"]), HulkSummon.MINOR)


func test_offer_rules_advance_moves_to_the_windows_of_now() -> void:
	var profile: Profile = _profile()
	assert_bool(OfferRules.advance(profile, _def(), 7300)).is_true()
	assert_array([profile.offer_window, profile.event_window]).is_equal([4, 1])


func test_offer_rules_advance_in_the_same_window_changes_nothing() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	assert_bool(OfferRules.advance(profile, _def(), 7400)).is_false()


func test_offer_rules_new_small_window_sends_the_summoned_hulks_away() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	profile.summons[0] = _summon()
	OfferRules.advance(profile, _def(), 9000)
	assert_array(profile.summons).is_equal([null, null, null])


func test_offer_rules_new_small_window_keeps_a_held_hulk() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	profile.summons[0] = _summon()
	profile.summons[1] = _summon()
	profile.summons[1].held = true
	OfferRules.advance(profile, _def(), 90000)
	assert_object(profile.summons[0]).is_null()
	assert_object(profile.summons[1]).is_not_null()


func test_offer_rules_clock_set_back_keeps_the_offer() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 9000)
	profile.summons[2] = _summon()
	OfferRules.advance(profile, _def(), 100)
	assert_array([profile.offer_window, profile.event_window]).is_equal([5, 1])
	assert_object(profile.summons[2]).is_not_null()


func test_offer_rules_new_event_hulk_takes_the_ritual_level_it_arrives_at() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	profile.ritual_level = 3
	OfferRules.advance(profile, _def(), 9000)
	assert_int(profile.event_level).is_equal(0)
	OfferRules.advance(profile, _def(), 14500)
	assert_int(profile.event_level).is_equal(3)


func test_offer_rules_countdowns_run_to_each_window_end() -> void:
	var profile: Profile = _profile()
	OfferRules.advance(profile, _def(), 7300)
	assert_int(OfferRules.small_seconds_left(profile, _def(), 7300)).is_equal(1700)
	assert_int(OfferRules.event_seconds_left(profile, _def(), 7300)).is_equal(7100)
