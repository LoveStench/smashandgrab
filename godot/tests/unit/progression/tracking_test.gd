extends GdUnitTestSuite
## What the player saves up for (Draft 67), and where its parts come from.

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func _knowing(items: Dictionary = { }) -> Profile:
	var profile: Profile = TestProgress.profile(0, items)
	profile.unlocks["learned:shotgun_blueprint"] = 1
	return profile


func _of(profile: Profile) -> Tracking:
	return Tracking.of(profile, _catalog, _content)


func test_tracking_nothing_or_an_unknown_recipe_is_null() -> void:
	var profile: Profile = TestProgress.profile()
	assert_object(_of(profile)).is_null()
	profile.tracked = "shotgun"
	assert_object(_of(profile)).is_null()
	profile.tracked = "no_such_thing"
	assert_object(_of(profile)).is_null()


func test_tracking_recipe_lists_what_is_missing() -> void:
	var recipe: Dictionary = _catalog.item("shotgun").recipe
	var part: String = recipe.keys()[0]
	var profile: Profile = _knowing({ part: int(recipe[part]) })
	profile.tracked = "shotgun"
	var found: Tracking = _of(profile)
	assert_bool(found.is_recipe()).is_true()
	assert_bool(found.missing(profile.stash).has(part)).is_false()
	assert_int(found.missing(profile.stash).size()).is_equal(recipe.size() - 1)
	assert_bool(found.has_parts(profile.stash)).is_false()


func test_tracking_recipe_is_ready_only_with_the_bench() -> void:
	var profile: Profile = _knowing(_catalog.item("shotgun").recipe)
	profile.tracked = "shotgun"
	assert_bool(_of(profile).is_ready(profile, _catalog, _content)).is_false()
	profile.unlocks["gun_bench"] = 1
	assert_bool(_of(profile).is_ready(profile, _catalog, _content)).is_true()


func test_tracking_upgrade_ends_once_owned() -> void:
	var node: UpgradeNode = _content.trees[0].nodes[0]
	var profile: Profile = TestProgress.profile()
	profile.tracked = node.id
	assert_int(_of(profile).bits).is_equal(node.bits)
	profile.unlocks[node.id] = 1
	assert_object(_of(profile)).is_null()


func test_tracking_toggle_is_one_thing_at_a_time() -> void:
	var profile: Profile = TestProgress.profile()
	assert_bool(Tracking.toggle(profile, "a")).is_true()
	assert_bool(Tracking.toggle(profile, "b")).is_true()
	assert_str(profile.tracked).is_equal("b")
	assert_bool(Tracking.toggle(profile, "b")).is_false()
	assert_str(profile.tracked).is_empty()


func test_tracking_done_forgets_only_what_was_made() -> void:
	var profile: Profile = TestProgress.profile()
	profile.tracked = "shotgun"
	assert_bool(Tracking.done(profile, "smg")).is_false()
	assert_bool(Tracking.done(profile, "shotgun")).is_true()
	assert_str(profile.tracked).is_empty()


func test_tracking_pickup_words_stop_at_what_it_needs() -> void:
	var profile: Profile = _knowing()
	profile.tracked = "shotgun"
	var found: Tracking = _of(profile)
	var part: String = found.parts.keys()[0]
	var wanted: int = int(found.parts[part])
	assert_str(found.pickup_words(part, 1)).is_equal("1 of %d for Shotgun" % wanted)
	assert_str(found.pickup_words(part, 99)).is_equal("%d of %d for Shotgun" % [wanted, wanted])
	assert_str(found.pickup_words("smg", 1)).is_empty()


func test_part_sources_only_name_tables_that_drop_it() -> void:
	for id: String in _catalog.item("shotgun").recipe:
		var tables: PackedStringArray = PartSources.tables_for(id, _catalog)
		assert_bool(tables.is_empty()).override_failure_message(id).is_false()
		for table: String in tables:
			assert_bool(_catalog.tables[table].entry_items.has(id)).is_true()
	assert_str(PartSources.line("no_such_part", _catalog)).is_empty()


## A common part still short gets a ticket in the raid; once there is enough it
## goes quiet again.
func test_raid_loot_toasts_a_tracked_part_until_there_is_enough() -> void:
	var profile: Profile = _knowing()
	profile.tracked = "shotgun"
	var found: Tracking = _of(profile)
	var part: String = found.parts.keys()[0]
	var loot := RaidLoot.new(_catalog, GameData.loot_rules(), 1)
	loot.track(found, profile.stash)
	loot._apply(part, int(found.parts[part]), Vector2.ZERO)
	assert_int(loot.toasts.size()).is_equal(1)
	assert_str(loot.tracked_words(part)).contains("for Shotgun")
	loot.toasts.clear()
	if _catalog.item(part).tier < Rarity.RARE:
		loot._apply(part, 1, Vector2.ZERO)
		assert_array(loot.toasts).is_empty()
