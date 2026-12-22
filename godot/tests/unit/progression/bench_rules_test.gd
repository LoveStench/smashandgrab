extends GdUnitTestSuite

const BLUEPRINT := "shotgun_blueprint"

var _catalog: ItemCatalog = GameData.catalog()


func test_learn_uses_the_blueprint_up_and_keeps_the_unlock() -> void:
	var profile: Profile = TestProgress.profile(0, { BLUEPRINT: 1 })
	assert_bool(BenchRules.learn(profile, BLUEPRINT, _catalog)).is_true()
	assert_int(profile.stash.count_of(BLUEPRINT)).is_equal(0)
	assert_array(Array(BenchRules.learned_ids(profile))).is_equal([BLUEPRINT])


func test_learn_without_the_blueprint_or_twice_is_refused() -> void:
	var profile: Profile = TestProgress.profile()
	assert_bool(BenchRules.learn(profile, BLUEPRINT, _catalog)).is_false()
	ProfileDebug.add_item(profile, BLUEPRINT, 2, _catalog)
	BenchRules.learn(profile, BLUEPRINT, _catalog)
	assert_bool(BenchRules.learn(profile, BLUEPRINT, _catalog)).is_false()
	assert_int(profile.stash.count_of(BLUEPRINT)).is_equal(1)


func test_craft_costs_the_whole_recipe_each_time() -> void:
	var gun: ItemDef = _catalog.item(_catalog.item(BLUEPRINT).unlocks)
	var profile: Profile = TestProgress.profile(0, { BLUEPRINT: 1 })
	BenchRules.learn(profile, BLUEPRINT, _catalog)
	for part: String in gun.recipe:
		ProfileDebug.add_item(profile, part, int(gun.recipe[part]), _catalog)
	assert_bool(BenchRules.craft(profile, gun, _catalog)).is_true()
	assert_int(profile.stash.count_of(gun.id)).is_equal(1)
	assert_int(profile.stash.used()).is_equal(1)
	assert_bool(BenchRules.craft(profile, gun, _catalog)).is_false()


func test_craft_not_learned_is_refused() -> void:
	var gun: ItemDef = _catalog.item(_catalog.item(BLUEPRINT).unlocks)
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	assert_bool(BenchRules.craft(profile, gun, _catalog)).is_false()
	assert_bool(profile.stash.has_all(gun.recipe)).is_true()


func test_craft_with_a_full_stash_goes_to_the_claim_queue() -> void:
	var gun: ItemDef = _catalog.item(_catalog.item(BLUEPRINT).unlocks)
	var profile: Profile = TestProgress.profile()
	profile.unlocks[BenchRules.PREFIX + BLUEPRINT] = 1
	for part: String in gun.recipe:
		# One more than needed, so no slot frees up.
		ProfileDebug.add_item(profile, part, int(gun.recipe[part]) + 1, _catalog)
	profile.stash.capacity = profile.stash.used()
	assert_bool(BenchRules.craft(profile, gun, _catalog)).is_true()
	assert_int(profile.claims.size()).is_equal(1)
	assert_str(profile.claims[0].item_id).is_equal(gun.id)
