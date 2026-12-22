extends GdUnitTestSuite

var _catalog: ItemCatalog


func before_test() -> void:
	_catalog = ItemCatalog.new()
	for spec: Array in [["c", "common"], ["u", "uncommon"], ["r", "rare"], ["e", "epic"]]:
		_catalog.items[spec[0]] = ItemDef.from_dict(
			{ "id": spec[0], "kind": "component", "rarity": spec[1], "uses": ["craft"] }
		)


func _table(overrides: Dictionary = { }) -> LootTableDef:
	var data := {
		"id": "t",
		"bits_chance": 1.0,
		"bits_min": 2.0,
		"bits_max": 5.0,
		"rolls": 1.0,
		"roll_chance": 1.0,
		"rarity_low": { "common": 9.0, "rare": 1.0 },
		"rarity_high": { "common": 1.0, "rare": 9.0 },
		"entries": [
			{ "item": "c", "weight": 1.0, "min": 1.0, "max": 3.0 },
			{ "item": "r", "weight": 1.0, "min": 1.0, "max": 1.0 },
		],
	}
	data.merge(overrides, true)
	return LootTableDef.from_dict(data)


func _rare_rolls(table: LootTableDef, threat: float, seeds: int = 400) -> int:
	var rare: int = 0
	for s: int in seeds:
		rare += LootRoller.new(_catalog, s).roll(table, threat).count_of("r")
	return rare


func test_roller_same_seed_same_drop() -> void:
	var a: LootDrop = LootRoller.new(_catalog, 42).roll(_table(), 50.0)
	var b: LootDrop = LootRoller.new(_catalog, 42).roll(_table(), 50.0)
	assert_int(a.bits).is_equal(b.bits)
	assert_array(Array(a.ids)).is_equal(Array(b.ids))
	assert_array(Array(a.counts)).is_equal(Array(b.counts))


func test_roller_bits_within_range() -> void:
	for s: int in 100:
		var bits: int = LootRoller.new(_catalog, s).roll(_table(), 0.0).bits
		assert_int(bits).is_between(2, 5)


func test_roller_rarer_drops_at_high_threat() -> void:
	assert_int(_rare_rolls(_table(), 100.0)).is_greater(_rare_rolls(_table(), 0.0) * 3)


func test_roller_threat_beyond_range_is_clamped() -> void:
	assert_array(Array(LootRoller.blend(_table(), 250.0))).is_equal(
		Array(LootRoller.blend(_table(), 100.0))
	)
	assert_array(Array(LootRoller.blend(_table(), -40.0))).is_equal(
		Array(LootRoller.blend(_table(), 0.0))
	)


func test_roller_zero_roll_chance_drops_only_bits() -> void:
	var drop: LootDrop = LootRoller.new(_catalog, 1).roll(_table({ "roll_chance": 0.0 }), 50.0)
	assert_int(drop.bits).is_greater(0)
	assert_array(Array(drop.ids)).is_empty()


func test_roller_zero_rolls_drops_only_bits() -> void:
	var drop: LootDrop = LootRoller.new(_catalog, 1).roll(_table({ "rolls": 0.0 }), 50.0)
	assert_array(Array(drop.ids)).is_empty()


func test_roller_null_table_gives_empty_drop() -> void:
	assert_bool(LootRoller.new(_catalog, 1).roll(null, 50.0).is_empty()).is_true()


func test_roller_missing_tier_falls_back_to_lower() -> void:
	var table := _table({ "rarity_low": { "epic": 1.0 }, "rarity_high": { "epic": 1.0 } })
	var drop: LootDrop = LootRoller.new(_catalog, 3).roll(table, 0.0)
	assert_int(drop.count_of("r")).is_equal(1)


func test_roller_guaranteed_roll_is_at_least_its_tier() -> void:
	var table := _table(
		{
			"roll_chance": 0.0,
			"guaranteed": "uncommon",
			"rarity_low": { "common": 1.0 },
			"rarity_high": { "common": 1.0 },
		}
	)
	for s: int in 50:
		var drop: LootDrop = LootRoller.new(_catalog, s).roll(table, 0.0)
		assert_int(drop.count_of("r")).is_equal(1)
		assert_int(drop.count_of("c")).is_equal(0)


func test_roller_unknown_items_are_never_dropped() -> void:
	var table := _table({ "entries": [{ "item": "ghost", "weight": 1.0, "min": 1.0, "max": 1.0 }] })
	assert_array(Array(LootRoller.new(_catalog, 1).roll(table, 50.0).ids)).is_empty()


func test_roller_share_at_least_rises_with_threat() -> void:
	var low: float = LootRoller.share_at_least(_table(), 0.0, Rarity.RARE)
	var high: float = LootRoller.share_at_least(_table(), 100.0, Rarity.RARE)
	assert_float(low).is_equal_approx(0.1, 0.001)
	assert_float(high).is_equal_approx(0.9, 0.001)


func test_loot_drop_add_merges_same_id() -> void:
	var drop := LootDrop.new()
	drop.add("c", 2)
	drop.add("c", 3)
	drop.add("c", 0)
	assert_int(drop.count_of("c")).is_equal(5)
	assert_int(drop.ids.size()).is_equal(1)


## CLAUDE.md loot test: bits drop from every source. Every real table, and
## every creature's table, gives bits over a seed sweep at low and high threat.
func test_roller_bits_drop_from_every_source() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var sources: Array[String] = catalog.tables.keys()
	for creature: String in RaidLevel.CREATURES:
		sources.append(GameData.enemy(creature).loot)
	for source: String in sources:
		for threat: float in [0.0, 100.0]:
			var bits: int = 0
			for s: int in 200:
				bits += LootRoller.new(catalog, s).roll(catalog.table(source), threat).bits
			assert_int(bits).override_failure_message("%s gave no bits" % source).is_greater(0)


func test_roller_real_nest_always_gives_uncommon_or_better() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for s: int in 100:
		var drop: LootDrop = LootRoller.new(catalog, s).roll(catalog.table("nest"), 0.0)
		var best: int = -1
		for id: String in drop.ids:
			best = maxi(best, catalog.item(id).tier)
		assert_int(best).is_greater_equal(Rarity.UNCOMMON)

# Draft 29: an excluded item (an owned blueprint) never rolls; its tier
# falls to the next one down.


func test_roller_excluded_item_never_rolls() -> void:
	var roller := LootRoller.new(_catalog, 3)
	roller.excluded["r"] = true
	var table: LootTableDef = _table(
		{ "rarity_low": { "rare": 1.0 }, "rarity_high": { "rare": 1.0 } }
	)
	for k: int in 200:
		assert_int(roller.roll(table, 50.0).count_of("r")).is_equal(0)


func test_roller_excluded_tier_falls_to_the_next_down() -> void:
	var roller := LootRoller.new(_catalog, 4)
	roller.excluded["r"] = true
	var table: LootTableDef = _table(
		{ "rarity_low": { "rare": 1.0 }, "rarity_high": { "rare": 1.0 } }
	)
	assert_int(roller.roll(table, 50.0).count_of("c")).is_greater(0)


## Draft 40: the threat rank multiplies a kill's bits and item chance.
func test_roller_amount_multiplies_bits_and_item_chance() -> void:
	var table: LootTableDef = GameData.catalog().table("medium_creature")
	var plain := LootRoller.new(GameData.catalog(), 5)
	var ranked := LootRoller.new(GameData.catalog(), 5)
	var bits := Vector2i.ZERO
	var items := Vector2i.ZERO
	for k: int in 20000:
		var low: LootDrop = plain.roll(table, 50.0)
		var high: LootDrop = ranked.roll(table, 50.0, 3.0)
		bits += Vector2i(low.bits, high.bits)
		items += Vector2i(low.ids.size(), high.ids.size())
	assert_float(float(bits.y) / bits.x).is_between(2.8, 3.2)
	assert_float(float(items.y) / items.x).is_between(2.7, 3.3)


## Past a sure thing the rest of the amount is the chance of a second item.
func test_roller_amount_can_give_a_second_item_but_never_a_third() -> void:
	var table: LootTableDef = _table(
		{ "rarity_low": { "rare": 1.0 }, "rarity_high": { "rare": 1.0 } }
	)
	var one := 0
	var two := 0
	for s: int in 400:
		var count: int = LootRoller.new(_catalog, s).roll(table, 0.0, 1.5).count_of("r")
		one += 1 if count == 1 else 0
		two += 1 if count == 2 else 0
	assert_int(one + two).is_equal(400)
	assert_int(two).is_between(150, 250)
	for s: int in 50:
		assert_int(LootRoller.new(_catalog, s).roll(table, 0.0, 9.0).count_of("r")).is_equal(2)


func test_roller_bits_entry_adds_to_the_bits() -> void:
	_catalog.items["bits"] = ItemDef.from_dict(
		{ "id": "bits", "kind": "bits", "rarity": "common", "uses": ["consume"] }
	)
	var table: LootTableDef = _table(
		{
			"bits_chance": 0.0,
			"rarity_low": { "common": 1.0 },
			"entries": [{ "item": "bits", "weight": 1.0, "min": 4.0, "max": 4.0 }],
		}
	)
	var drop: LootDrop = LootRoller.new(_catalog, 1).roll(table, 0.0)
	assert_int(drop.bits).is_equal(4)
	assert_array(Array(drop.ids)).is_empty()


## Draft 41: the hulk's difficulty caps how rare a drop can be.
func _capped_rares(lucky_chance: float, overrides: Dictionary = { }) -> Vector2i:
	var found := Vector2i.ZERO
	for s: int in 2000:
		var roller := LootRoller.new(_catalog, s)
		roller.top_tier = Rarity.UNCOMMON
		roller.lucky_chance = lucky_chance
		var drop: LootDrop = roller.roll(_table(overrides), 100.0)
		found += Vector2i(drop.count_of("r"), 1 if drop.lucky else 0)
	return found


func test_roller_never_passes_the_top_rarity_without_luck() -> void:
	assert_that(_capped_rares(0.0)).is_equal(Vector2i.ZERO)


func test_roller_lucky_chance_lets_a_few_through_and_marks_them() -> void:
	var found: Vector2i = _capped_rares(0.1)
	assert_int(found.x).is_between(130, 230)
	assert_int(found.y).is_equal(found.x)


func test_roller_a_capped_roll_still_gives_an_item() -> void:
	var roller := LootRoller.new(_catalog, 3)
	roller.top_tier = Rarity.UNCOMMON
	for k: int in 200:
		assert_int(roller.roll(_table(), 100.0).count_of("c")).is_greater(0)


func test_roller_a_guarantee_does_not_pass_the_top_rarity() -> void:
	assert_that(_capped_rares(0.0, { "guaranteed": "uncommon" })).is_equal(Vector2i.ZERO)


func test_roller_without_a_cap_is_never_lucky() -> void:
	var roller := LootRoller.new(_catalog, 1)
	for k: int in 200:
		assert_bool(roller.roll(_table(), 100.0).lucky).is_false()
