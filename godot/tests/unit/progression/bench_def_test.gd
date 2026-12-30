extends GdUnitTestSuite
## What the bench charges (Draft 88).


func test_bench_def_prices_rise_with_rarity() -> void:
	var def: BenchDef = GameData.progression().bench
	for tier: int in range(1, GearRules.TIERS):
		assert_int(def.reroll_price(tier)).is_greater(def.reroll_price(tier - 1))
		assert_int(def.inherit_price(tier)).is_greater(def.inherit_price(tier - 1))
		assert_int(def.copy_price(tier)).is_greater(def.copy_price(tier - 1))


func test_bench_def_tier_past_the_ends_is_clamped() -> void:
	var def := BenchDef.new()
	def.copy_bits = [1, 2, 3, 4]
	assert_int(def.copy_price(-1)).is_equal(1)
	assert_int(def.copy_price(9)).is_equal(4)


func test_bench_def_cross_check_reports_a_price_below_zero() -> void:
	var data: Dictionary = { "reroll_bits": [1, 2, 3, -4], "inherit_bits": [1], "copy_bits": [1] }
	assert_str("\n".join(BenchDef.cross_check(data))).contains("reroll_bits: '-4' is not a price")


func test_bench_def_cross_check_reports_a_price_that_is_a_word() -> void:
	assert_int(BenchDef.cross_check({ "copy_bits": ["free"] }).size()).is_equal(1)


func test_bench_def_cross_check_free_is_a_price() -> void:
	assert_int(BenchDef.cross_check({ "copy_bits": [0, 1, 2, 3] }).size()).is_equal(0)
