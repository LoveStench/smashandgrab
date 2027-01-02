extends GdUnitTestSuite
## Containers lean towards their biome's family of parts (BiomeParts, Draft 109).

const ROLLS := 20000

var _catalog: ItemCatalog = GameData.catalog()


## Parts rolled from `table_id` in a `family` biome: family -> how many rolls gave one.
func _families(table_id: String, family: String, share: float) -> Dictionary[String, int]:
	var roller := LootRoller.new(_catalog, 7)
	roller.biome_parts.share = share
	var counts: Dictionary[String, int] = { }
	for k: int in ROLLS:
		var drop: LootDrop = roller.roll(_catalog.table(table_id), 50.0, 1.0, family)
		for id: String in drop.ids:
			var item: ItemDef = _catalog.item(id)
			if item.kind == "component":
				counts[item.family] = int(counts.get(item.family, 0)) + 1
	return counts


func test_biome_parts_crate_gives_its_biome_the_share() -> void:
	for family: String in ["mechanical", "chemical", "organic"]:
		var counts: Dictionary[String, int] = _families("crate", family, 0.7)
		var plain: int = 0
		for name: String in ["mechanical", "chemical", "organic"]:
			plain += int(counts.get(name, 0))
		assert_float(float(counts[family]) / plain).override_failure_message(family) \
				.is_equal_approx(0.7, 0.03)


func test_biome_parts_flesh_parts_stay_out_of_other_biomes_containers() -> void:
	assert_int(int(_families("crate", "mechanical", 0.7).get("organic", 0))).is_equal(0)


func test_biome_parts_total_and_precious_stay_about_the_same() -> void:
	var before: Dictionary[String, int] = _families("crate", "", 0.7)
	var after: Dictionary[String, int] = _families("crate", "organic", 0.7)
	var totals := Vector2i.ZERO
	for name: String in ItemDef.FAMILIES:
		totals += Vector2i(int(before.get(name, 0)), int(after.get(name, 0)))
	assert_float(float(totals.y) / totals.x).is_equal_approx(1.0, 0.05)
	assert_float(float(after["precious"]) / before["precious"]).is_equal_approx(1.0, 0.2)


func test_biome_parts_swap_keeps_the_rarity() -> void:
	var parts := BiomeParts.new(_catalog)
	parts.share = 1.0
	var rng := RandomNumberGenerator.new()
	var crate: LootTableDef = _catalog.table("crate")
	assert_str(parts.swap("scrap_plating", crate, "organic", rng)).is_equal("tissue_sample")
	assert_str(parts.swap("servo_motor", crate, "organic", rng)).is_equal("glandular_sac")
	assert_str(parts.swap("gyro_core", crate, "organic", rng)).is_equal("neural_cluster")


func test_biome_parts_swap_leaves_other_items_and_precious_alone() -> void:
	var parts := BiomeParts.new(_catalog)
	parts.share = 1.0
	var rng := RandomNumberGenerator.new()
	var crate: LootTableDef = _catalog.table("crate")
	for id: String in ["bits", "stim", "gold_filament", "star_pearl", "no_such_item"]:
		assert_str(parts.swap(id, crate, "organic", rng)).is_equal(id)


func test_biome_parts_no_family_never_swaps() -> void:
	var parts := BiomeParts.new(_catalog)
	parts.share = 1.0
	assert_str(parts.swap("servo_motor", _catalog.table("crate"), "", RandomNumberGenerator.new())).is_equal(
		"servo_motor"
	)


## A terminal only holds machine parts, so it has nothing else to give.
func test_biome_parts_table_with_one_family_keeps_what_it_rolled() -> void:
	var parts := BiomeParts.new(_catalog)
	assert_str(
		parts.swap(
			"servo_motor",
			_catalog.table("terminal"),
			"mechanical",
			RandomNumberGenerator.new(),
		)
	).is_equal("servo_motor")
