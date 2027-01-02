extends GdUnitTestSuite
## Draft 56: loot rolls its type first, and a blueprint is an event that never
## repeats.

var _catalog: ItemCatalog = GameData.catalog()


func _only_blueprints(ids: Array[String]) -> LootTableDef:
	var entries: Array = []
	for id: String in ids:
		entries.append({ "item": id, "weight": 1.0, "min": 1.0, "max": 1.0 })
	return LootTableDef.from_dict(
		{
			"id": "t",
			"bits_chance": 0.0,
			"rolls": 1.0,
			"roll_chance": 1.0,
			"rarity_low": { "common": 1.0, "epic": 1.0 },
			"rarity_high": { "common": 1.0, "epic": 1.0 },
			"types": { "blueprint": 1.0 },
			"entries": entries,
		}
	)


func test_types_every_real_table_rolls_type_first() -> void:
	for table: LootTableDef in _catalog.tables.values():
		assert_bool(table.types.is_empty()).override_failure_message(table.id).is_false()


func test_types_guns_drop_at_their_weight_whatever_the_quality() -> void:
	var table: LootTableDef = _catalog.table("crate")
	var total: float = 0.0
	for weight: float in table.types.values():
		total += weight
	for quality: float in [0.0, 100.0]:
		var roller := LootRoller.new(_catalog, 5)
		var guns: int = 0
		for k: int in 8000:
			for id: String in roller.roll(table, quality).ids:
				guns += 1 if _catalog.item(id).kind == "weapon" else 0
		assert_float(guns / 8000.0).is_equal_approx(table.types["weapon"] / total, 0.006)


func test_types_easy_hulk_gives_a_common_blueprint_but_not_an_epic_one() -> void:
	var table: LootTableDef = _only_blueprints(["tar_gun_blueprint", "rpg_blueprint"])
	var found: Dictionary[String, bool] = { }
	for s: int in 100:
		var roller := LootRoller.new(_catalog, s)
		roller.top_tier = Rarity.RARE
		for id: String in roller.roll(table, 50.0).ids:
			found[id] = true
	assert_array(found.keys()).contains_exactly(["tar_gun_blueprint"])


func test_types_blueprint_never_repeats_then_becomes_the_best_parts() -> void:
	var table: LootTableDef = _only_blueprints(["tar_gun_blueprint"])
	var roller := LootRoller.new(_catalog, 3)
	roller.top_tier = Rarity.RARE
	assert_int(roller.roll(table, 0.0).count_of("tar_gun_blueprint")).is_equal(1)
	for k: int in 20:
		var drop: LootDrop = roller.roll(table, 0.0)
		assert_int(drop.ids.size()).is_equal(1)
		assert_str(_catalog.item(drop.ids[0]).kind).is_equal("component")
		assert_int(_catalog.item(drop.ids[0]).tier).is_equal(Rarity.RARE)
		assert_int(drop.counts[0]).is_equal(LootRoller.PARTS_FOR_BLUEPRINT)


func test_types_best_parts_respects_the_limit() -> void:
	for id: String in LootTypes.best_parts(_catalog, Rarity.PRISMATIC):
		assert_int(_catalog.item(id).tier).is_equal(Rarity.EPIC)
	assert_array(Array(LootTypes.best_parts(_catalog, -1))).is_empty()


func test_types_freebie_gun_is_in_no_table() -> void:
	var gun: String = GameData.mothership().freebie_weapon
	for table: LootTableDef in _catalog.tables.values():
		assert_bool(table.entry_items.has(gun)).override_failure_message(table.id).is_false()


func test_cross_check_reports_a_bad_type() -> void:
	var data := {
		"bits_chance": 1.0,
		"bits_max": 1.0,
		"rarity_low": { "common": 1.0 },
		"rarity_high": { "common": 1.0 },
		"types": { "hats": 1.0, "weapon": 0.0 },
		"entries": [{ "item": "a", "weight": 1.0 }],
	}
	var problems: String = "\n".join(LootTableDef.cross_check(data))
	assert_str(problems).contains("'hats' must be one of")
	assert_str(problems).contains("weight for 'weapon' must be a number above 0")


func test_ground_view_common_blueprint_still_has_a_beam() -> void:
	var loot := GroundLoot.new(_catalog, GameData.loot_rules(), 1)
	loot.add_piece(Vector2(20, 0), "tar_gun_blueprint", 1)
	loot.add_piece(Vector2(0, 90), "scrap_plating", 1)
	var view: GroundLootView = auto_free(GroundLootView.new())
	assert_int(view.beams_drawn(loot)).is_equal(1)


func test_raid_loot_blueprint_raises_its_event_and_clears() -> void:
	var loot := RaidLoot.new(_catalog, GameData.loot_rules(), 1)
	while loot.blueprints_at.is_empty():
		loot.drop_from("terminal", Vector2(50, 50), 50.0)
	assert_int(loot.blueprint_names.size()).is_equal(loot.blueprints_at.size())
	loot.clear_events()
	assert_int(loot.blueprints_at.size()).is_equal(0)
	assert_int(loot.blueprint_names.size()).is_equal(0)


func test_best_parts_never_give_what_only_the_scorpion_does() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for limit: int in Rarity.NAMES.size():
		for id: String in LootTypes.best_parts(catalog, limit):
			assert_bool(catalog.item(id).trophy).override_failure_message(id).is_false()
