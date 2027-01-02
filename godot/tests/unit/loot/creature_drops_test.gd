extends GdUnitTestSuite
## Enemy and nest drops from the real data (DESIGN §9, D9): each creature
## names its table, and the tables roll at the rates they state.

const ROLLS := 4000
## Allowed gap between a measured rate and the rate in data.
const TOLERANCE := 0.03
const TABLE_OF := {
	"swarmer": "small_creature",
	"drifter": "small_creature",
	"spitter": "medium_creature",
	"lasso": "medium_creature",
	"howler": "medium_creature",
	"bloater": "medium_creature",
	"brute": "brute",
	"nest": "nest",
}


func _table_of(creature: String) -> LootTableDef:
	return GameData.catalog().table(GameData.enemy(creature).loot)


## Chance that a drop from `table` carries at least one item.
func _item_chance(table: LootTableDef) -> float:
	if table.guaranteed >= 0:
		return 1.0
	return 1.0 - pow(1.0 - table.roll_chance, table.rolls)


func test_creature_drops_each_creature_names_its_table() -> void:
	for creature: String in TABLE_OF:
		assert_str(GameData.enemy(creature).loot).override_failure_message(creature).is_equal(
			TABLE_OF[creature]
		)


func test_creature_drops_every_creature_table_exists() -> void:
	for creature: String in TABLE_OF:
		assert_object(_table_of(creature)).override_failure_message(creature).is_not_null()


func test_creature_drops_bits_chance_matches_data() -> void:
	for creature: String in TABLE_OF:
		var table: LootTableDef = _table_of(creature)
		var roller := LootRoller.new(GameData.catalog(), 11)
		var with_bits: int = 0
		for k: int in ROLLS:
			if roller.roll(table, 50.0).bits > 0:
				with_bits += 1
		assert_float(float(with_bits) / ROLLS).override_failure_message(creature).is_equal_approx(
			table.bits_chance,
			TOLERANCE,
		)


func test_creature_drops_bits_stay_in_range() -> void:
	for creature: String in TABLE_OF:
		var table: LootTableDef = _table_of(creature)
		# A "bits" entry adds to the bits (Draft 40).
		var most: int = table.bits_max
		if table.entry_items.has("bits"):
			most += table.rolls * table.entry_max[table.entry_items.find("bits")]
		var roller := LootRoller.new(GameData.catalog(), 12)
		for k: int in 500:
			var bits: int = roller.roll(table, 50.0).bits
			if bits > 0:
				assert_int(bits).override_failure_message(creature).is_between(
					mini(table.bits_min, most),
					most,
				)


func test_creature_drops_item_chance_matches_data() -> void:
	for creature: String in TABLE_OF:
		var table: LootTableDef = _table_of(creature)
		# A roll can land on bits (Draft 40), which is not an item in the drop:
		# a same-rarity item stands in so every roll is counted.
		var bits_at: int = table.entry_items.find("bits")
		if bits_at >= 0:
			table.entry_items[bits_at] = "scrap_plating"
		var roller := LootRoller.new(GameData.catalog(), 13)
		var with_item: int = 0
		for k: int in ROLLS:
			if not roller.roll(table, 50.0).ids.is_empty():
				with_item += 1
		assert_float(float(with_item) / ROLLS).override_failure_message(creature).is_equal_approx(
			_item_chance(table),
			TOLERANCE,
		)
		if bits_at >= 0:
			table.entry_items[bits_at] = "bits"


func test_creature_drops_nest_always_gives_uncommon_or_better() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for threat: float in [0.0, 100.0]:
		for s: int in 300:
			var drop: LootDrop = LootRoller.new(catalog, s).roll(_table_of("nest"), threat)
			var best: int = -1
			for item_id: String in drop.ids:
				best = maxi(best, catalog.item(item_id).tier)
			assert_int(best).override_failure_message("seed %d at %s" % [s, threat]).is_greater_equal(
				Rarity.UNCOMMON
			)


func test_creature_drops_nest_bursts_as_a_fountain() -> void:
	var table: LootTableDef = _table_of("nest")
	assert_int(table.burst_waves).is_equal(3)
	assert_float(table.burst_speed_scale).is_equal_approx(1.6, 0.0001)
	assert_str(String(table.burst_cue)).is_equal("loot_jackpot")


## Draft 40: no ammo; stims and grenades are the resources, so a swarmer has to
## drop one now and then without burying you in them.
func test_creature_drops_swarmer_drops_a_stim_or_grenade_now_and_then() -> void:
	var table: LootTableDef = _table_of("swarmer")
	var roller := LootRoller.new(GameData.catalog(), 21)
	var found: int = 0
	for k: int in 20000:
		var drop: LootDrop = roller.roll(table, 50.0)
		if drop.ids.has("stim") or drop.ids.has("grenade"):
			found += 1
	assert_float(float(found) / 20000).is_between(0.004, 0.02)


func test_creature_drops_no_table_drops_ammo() -> void:
	for table: LootTableDef in GameData.catalog().tables.values():
		assert_bool(table.entry_items.has("ammo_box")).override_failure_message(table.id).is_false()


## Draft 40: Last Resort is a common find, worth next to nothing. Draft 56: guns
## are rarer, so it is measured against the other guns: none is likelier.
func test_creature_drops_last_resort_is_found_and_recycles_for_little() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var found: Dictionary[String, int] = { }
	var roller := LootRoller.new(catalog, 22)
	for k: int in 20000:
		for id: String in roller.roll(catalog.table("crate"), 0.0).ids:
			if catalog.item(id).kind == "weapon":
				found[id] = found.get(id, 0) + 1
	assert_int(found.get("revolver", 0)).is_greater(40)
	assert_int(found.get("revolver", 0)).is_equal(found.values().max())
	assert_bool(catalog.item("revolver").is_found_only()).is_true()
	assert_int(catalog.item("revolver").recycle_bits).is_less(catalog.item("smg").recycle_bits)


## Draft 109: the better flesh parts come from special creatures, elites, nests and Flesh.
func test_creature_drops_better_organics_only_from_special_creatures_elites_and_nests() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for part: String in ["glandular_sac", "neural_cluster"]:
		for id: String in ["elite_creature", "medium_creature", "brute", "nest"]:
			assert_bool(catalog.table(id).entry_items.has(part)) \
					.override_failure_message(id) \
					.is_true()
		assert_bool(catalog.table("small_creature").entry_items.has(part)).is_false()
	assert_bool(catalog.table("small_creature").entry_items.has("tissue_sample")).is_true()
