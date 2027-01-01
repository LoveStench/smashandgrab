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


func test_known_recipe_crafts_with_nothing_learned() -> void:
	var gun: ItemDef = _catalog.item("nailgun")
	var profile: Profile = TestProgress.profile(0, gun.recipe)
	assert_bool(BenchRules.craft(profile, gun, _catalog)).is_true()
	assert_int(profile.stash.count_of("nailgun")).is_equal(1)
	assert_dict(profile.unlocks).is_empty()


func test_known_blueprint_is_not_offered_to_learn() -> void:
	var profile: Profile = TestProgress.profile(0, { "nailgun_blueprint": 1, BLUEPRINT: 1 })
	assert_array(Array(BenchRules.learnable(profile, _catalog))).is_equal([BLUEPRINT])
	assert_bool(BenchRules.learn(profile, "nailgun_blueprint", _catalog)).is_false()


## They are what the raid keeps out of the loot, each once.
func test_known_ids_are_the_starting_recipes_and_the_learned_ones() -> void:
	var profile: Profile = TestProgress.profile()
	profile.unlocks[BenchRules.PREFIX + BLUEPRINT] = 1
	profile.unlocks[BenchRules.PREFIX + "smg_blueprint"] = 1
	var ids: PackedStringArray = BenchRules.known_ids(profile, _catalog)
	assert_int(ids.size()).is_equal(_catalog.known.size() + 1)
	assert_bool(ids.has(BLUEPRINT)).is_true()


## Draft 60: the first bought kit is a nailgun and worn gear, up to uncommon.
func test_known_recipes_are_plain_guns_and_worn_gear() -> void:
	assert_int(_catalog.known.size()).is_equal(10)
	for id: String in _catalog.known:
		var made: ItemDef = _catalog.item(_catalog.item(id).unlocks)
		assert_int(made.tier).is_less_equal(Rarity.UNCOMMON)
		assert_bool(made.kind == "weapon" or made.gear_slot != GearRules.IMPLANT).is_true()


func test_a_part_of_the_scorpion_teaches_what_takes_it() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var profile: Profile = TestProgress.profile()
	var other: Array[PodSlot] = [PodSlot.make(1, "servo_motor", 9)]
	assert_array(Array(BenchRules.learn_from(profile, other, catalog))).is_empty()
	var plate: Array[PodSlot] = [PodSlot.make(2, "club_plate", 1)]
	assert_int(BenchRules.learn_from(profile, plate, catalog).size()).is_equal(2)
	var core: Array[PodSlot] = [PodSlot.make(3, "merc_core", 1)]
	assert_int(BenchRules.learn_from(profile, core, catalog).size()).is_equal(2)
	assert_array(Array(BenchRules.learn_from(profile, core, catalog))).is_empty()
