extends GdUnitTestSuite


func test_profile_new_game_starts_empty_with_quests_active() -> void:
	var profile: Profile = Profile.new_game(2, PackedStringArray(["q1"]), 77)
	assert_int(profile.slot).is_equal(2)
	assert_int(profile.stash.used()).is_equal(0)
	assert_int(profile.bit_pool.bits).is_equal(0)
	assert_object(profile.guns[0]).is_null()
	assert_str(profile.quests["q1"]).is_equal("available")
	assert_int(profile.offer_seed).is_equal(77)
	assert_bool(profile.run_in_progress).is_false()


func test_profile_take_uid_never_repeats() -> void:
	var profile := Profile.new()
	var first: int = profile.take_uid()
	assert_int(profile.take_uid()).is_equal(first + 1)
	assert_int(profile.next_uid).is_equal(first + 2)


func test_profile_settle_lost_run_counts_a_loss_and_clears_the_flag() -> void:
	var profile := Profile.new()
	profile.run_in_progress = true
	assert_bool(profile.settle_lost_run()).is_true()
	assert_bool(profile.run_in_progress).is_false()
	assert_int(profile.lost_at_close).is_equal(1)
	assert_int(profile.died).is_equal(1)


func test_profile_settle_without_a_run_changes_nothing() -> void:
	var profile := Profile.new()
	assert_bool(profile.settle_lost_run()).is_false()
	assert_int(profile.lost_at_close).is_equal(0)
	assert_int(profile.died).is_equal(0)


func test_profile_settle_lost_run_clears_the_run_section() -> void:
	var profile := Profile.new()
	profile.run_in_progress = true
	profile.run_guns = PackedStringArray(["rifle"])
	profile.run_freebie = true
	profile.settle_lost_run()
	assert_array([Array(profile.run_guns), profile.run_freebie]).is_equal([[], false])
