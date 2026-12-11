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
		var roller := LootRoller.new(GameData.catalog(), 12)
		for k: int in 500:
			var bits: int = roller.roll(table, 50.0).bits
			if bits > 0:
				assert_int(bits).override_failure_message(creature).is_between(
					table.bits_min,
					table.bits_max,
				)


func test_creature_drops_item_chance_matches_data() -> void:
	for creature: String in TABLE_OF:
		var table: LootTableDef = _table_of(creature)
		var roller := LootRoller.new(GameData.catalog(), 13)
		var with_item: int = 0
		for k: int in ROLLS:
			if not roller.roll(table, 50.0).ids.is_empty():
				with_item += 1
		assert_float(float(with_item) / ROLLS).override_failure_message(creature).is_equal_approx(
			_item_chance(table),
			TOLERANCE,
		)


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


## Draft 29 (owner: "ammo should drop more often"): about one swarmer kill in
## 40 drops ammo (was about one in 100).
func test_creature_drops_swarmer_drops_ammo_more_often() -> void:
	var table: LootTableDef = _table_of("swarmer")
	var roller := LootRoller.new(GameData.catalog(), 21)
	var with_ammo: int = 0
	for k: int in 20000:
		if roller.roll(table, 50.0).ids.has("ammo_box"):
			with_ammo += 1
	assert_float(float(with_ammo) / 20000).is_between(0.02, 0.035)


## Tables roll rarity first, so ammo (common) is a smaller share of the
## rarer tables; it is still the item each table drops most.
func test_creature_drops_ammo_is_every_tables_most_common_item() -> void:
	for id: String in ["small_creature", "medium_creature", "brute", "nest", "crate", "locker"]:
		var table: LootTableDef = GameData.catalog().table(id)
		var roller := LootRoller.new(GameData.catalog(), 22)
		var tally: Dictionary[String, int] = { }
		for k: int in 3000:
			for item: String in roller.roll(table, 50.0).ids:
				tally[item] = tally.get(item, 0) + 1
		var top: String = ""
		for item: String in tally:
			if top == "" or tally[item] > tally[top]:
				top = item
		assert_str(top).override_failure_message(id).is_equal("ammo_box")
