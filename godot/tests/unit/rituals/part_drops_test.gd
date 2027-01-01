extends GdUnitTestSuite
## Which kills leave a monster part and which one (Draft 59), and a rough check
## that parts come in at about the pace the design asks for.

const RUNS_AN_HOUR := 14
const SURVIVES := 0.7

var _def: RitualDef = GameData.rituals()
var _catalog: ItemCatalog = GameData.catalog()
var _difficulties: Array[DifficultyDef] = GameData.level_content().difficulties
var _nest: EnemyDef = GameData.enemy("nest")
var _brute: EnemyDef = GameData.enemy("brute")


func _drops(difficulty: String, level: int = 0, misses: int = 0, seed_value: int = 1) -> PartDrops:
	var def: DifficultyDef = DifficultyDef.find(_difficulties, difficulty)
	return PartDrops.new(_def, _catalog, def, level, misses, seed_value)


func _many(drops: PartDrops, amount: int = 3000) -> Dictionary[String, int]:
	var seen: Dictionary[String, int] = { }
	for k: int in amount:
		var id: String = drops.roll(_nest, "flesh")
		if not id.is_empty():
			seen[id] = seen.get(id, 0) + 1
	return seen


func test_parts_same_seed_same_drops() -> void:
	assert_dict(_many(_drops("hard"), 200)).is_equal(_many(_drops("hard"), 200))


func test_parts_sure_every_nest_leaves_one_and_nothing_else_changes() -> void:
	var def: DifficultyDef = DifficultyDef.find(_difficulties, "easy")
	var drops := PartDrops.new(_def, _catalog, def, 0, 0, 1, true)
	for k: int in 40:
		assert_str(drops.roll(_nest, "industrial")).is_not_empty()
	assert_float(drops.chance_for(_brute)).is_equal(_drops("easy").chance_for(_brute))


func test_parts_small_creatures_never_leave_one() -> void:
	assert_float(_drops("good_luck", 4).chance_for(GameData.enemy("swarmer"))).is_equal(0.0)


func test_parts_elites_leave_one_now_and_then() -> void:
	var elite: EnemyDef = EnemyDef.elite_of(GameData.enemy("swarmer"), GameData.raid())
	assert_float(_drops("good_luck").chance_for(elite)).is_greater(0.0)


func test_parts_rarity_capped_by_the_hulk_s_difficulty() -> void:
	var caps: Dictionary = {
		"easy": Rarity.UNCOMMON,
		"medium": Rarity.RARE,
		"hard": Rarity.EPIC,
		"extreme": Rarity.PRISMATIC,
		"good_luck": Rarity.PRISMATIC,
	}
	for id: String in caps:
		var best: int = 0
		for part: String in _many(_drops(id)):
			best = maxi(best, _catalog.item(part).tier)
		assert_int(best).is_equal(caps[id])


func test_parts_are_mostly_of_the_biome_s_strain() -> void:
	var meat: int = 0
	var all: int = 0
	var seen: Dictionary[String, int] = _many(_drops("medium"))
	for id: String in seen:
		all += seen[id]
		meat += seen[id] if _catalog.item(id).strain == "meat" else 0
	assert_float(float(meat) / all).is_between(0.7, 0.9)


func test_parts_misses_raise_only_what_the_next_ritual_needs() -> void:
	var plain: Dictionary = _drops("hard").weights()
	var lucky: Dictionary = _drops("hard", 0, 10).weights()
	assert_float(lucky["uncommon"]).is_greater(plain["uncommon"])
	assert_float(lucky["rare"]).is_equal(plain["rare"])


func test_hearts_on_the_two_hardest_from_the_last_major_on_for_good() -> void:
	assert_bool(_many(_drops("good_luck", 3)).has("black_heart")).is_false()
	assert_bool(_many(_drops("hard", 4)).has("black_heart")).is_false()
	for difficulty: String in ["extreme", "good_luck"]:
		for level: int in [4, _def.max_level()]:
			assert_bool(_many(_drops(difficulty, level)).has("black_heart")).is_true()


func test_hearts_never_come_from_the_scorpion() -> void:
	var drops: PartDrops = _drops("good_luck", _def.max_level(), 9)
	for k: int in 300:
		assert_str(drops.roll(GameData.enemy(Scorpion.ID), "flesh")).is_not_equal("black_heart")


## Runs until `level` + 1 can be paid, on the hulks that level mostly offers.
func _runs_for(level: int, difficulty: String, nests: int, rng: RandomNumberGenerator) -> int:
	var need: String = str(_def.major_at(level + 1)["rarity"])
	var held: int = 0
	var misses: int = 0
	for run: int in range(1, 2000):
		var drops: PartDrops = _drops(difficulty, level, misses, rng.randi())
		var found: int = 0
		for k: int in nests:
			var id: String = drops.roll(_nest, "flesh")
			found += 1 if not id.is_empty() and _catalog.item(id).rarity == need else 0
		for k: int in nests:
			var id: String = drops.roll(_brute, "flesh")
			found += 1 if not id.is_empty() and _catalog.item(id).rarity == need else 0
		if rng.randf() >= SURVIVES:
			continue
		misses = 0 if found > 0 else misses + 1
		held += found
		if held >= _def.cost_at(level + 1):
			return run
	return 2000


func _hours(level: int, difficulty: String, nests: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 59
	var total: int = 0
	for k: int in 60:
		total += _runs_for(level, difficulty, nests, rng)
	return total / 60.0 / RUNS_AN_HOUR


## The design: the first Major within about an hour, the fourth about 12 hours
## in. A model, not a playtest: nests broken a run are a guess.
func test_parts_pace_is_near_the_design() -> void:
	var first: float = _hours(0, "easy", 2)
	var all: float = first + _hours(1, "medium", 3) + _hours(2, "hard", 3)
	all += _hours(3, "extreme", 3)
	print("PACE first major %.1f h, fourth %.1f h" % [first, all])
	assert_float(first).is_between(0.3, 1.5)
	assert_float(all).is_between(7.0, 17.0)
