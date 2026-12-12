extends GdUnitTestSuite
## Enemy and nest drops in the raid level (DESIGN §9, D9 and Draft 19): every
## kill rolls its own creature's table, a destroyed nest bursts as a fountain
## with the jackpot cue and an uncommon or better, bits-only drops are quiet,
## and creatures a nest spits out drop loot too. Kills happen far from the
## player so the magnet leaves the loot on the ground to be counted.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
## Where kills happen: 17 cells from the player, well outside the magnet.
const KILL_CELL := Vector2i(20, 4)
const KILLS_FOR_SPAWNED := 5

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


## A 30x9 open arena with the player at (3,4) and nothing placed.
func _arena() -> Array[String]:
	var rows: Array[String] = []
	for y: int in 9:
		var row: String = ""
		for x: int in 30:
			if x == 0 or y == 0 or x == 29 or y == 8:
				row += "#"
			elif Vector2i(x, y) == Vector2i(3, 4):
				row += "P"
			elif Vector2i(x, y) == Vector2i(27, 7):
				row += "O"
			else:
				row += "."
		rows.append(row)
	return rows


func _start() -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(_arena())
	_level.place_sleepers = false
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _kill_spot() -> Vector2:
	return (Vector2(KILL_CELL) + Vector2(0.5, 0.5)) * RoomGrid.TILE


## Spawns `creature` asleep at the kill spot and kills it at once.
func _kill(creature: String) -> void:
	var i: int = _level.spawn_enemy(_kill_spot(), creature, false)
	_level.swarm.damage(i, 99999.0, Vector2.RIGHT)
	await _ticks(2)


## Bits on the ground: pixels, one per bit (Draft 23), pending waves included.
func _ground_bits() -> int:
	return _level.loot.ground.grains.total_value()


func _ground_items() -> int:
	var ground: GroundLoot = _level.loot.ground
	var total: int = 0
	for i: int in ground.count:
		if ground.item_ids[i] != GroundLoot.BITS:
			total += 1
	return total


func _best_ground_tier() -> int:
	var ground: GroundLoot = _level.loot.ground
	var best: int = -1
	for i: int in ground.count:
		if ground.item_ids[i] != GroundLoot.BITS:
			best = maxi(best, ground.tiers[i])
	return best


func test_drops_each_creature_drops_bits_from_its_own_table() -> void:
	await _start()
	for creature: String in ["swarmer", "drifter", "spitter", "lasso", "howler", "bloater", "brute"]:
		var table: LootTableDef = GameData.catalog().table(GameData.enemy(creature).loot)
		var before: int = _ground_bits()
		await _kill(creature)
		var dropped: int = _ground_bits() - before
		var low: int = table.bits_min if table.bits_chance >= 1.0 else 0
		# A "bits" entry adds to the bits (Draft 40).
		var most: int = table.bits_max
		if table.entry_items.has("bits"):
			most += table.rolls * table.entry_max[table.entry_items.find("bits")]
		assert_int(dropped).override_failure_message(creature).is_between(low, most)


func test_drops_brute_kill_puts_items_on_the_ground() -> void:
	await _start()
	await _kill("brute")
	assert_int(_ground_items()).is_greater(0)
	assert_array(_cues).contains([&"loot_burst"])


func test_drops_bits_only_kill_plays_no_burst_cue() -> void:
	await _start()
	for k: int in 40:
		_cues.clear()
		var bits_before: int = _ground_bits()
		var items_before: int = _ground_items()
		await _kill("swarmer")
		if _ground_bits() > bits_before and _ground_items() == items_before:
			assert_array(_cues).not_contains([&"loot_burst"])
			return
	fail("no swarmer in 40 dropped bits without an item")


func test_drops_nest_bursts_as_a_fountain_with_the_jackpot_cue() -> void:
	await _start()
	await _kill("nest")
	assert_array(_cues).contains([&"nest_destroyed", &"loot_jackpot", &"loot_burst"])
	assert_int(_level.loot.ground.pending_count()).is_greater(0)
	await _ticks(40)
	assert_int(_level.loot.ground.pending_count()).is_equal(0)


func test_drops_nest_leaves_uncommon_or_better_on_the_ground() -> void:
	await _start()
	await _kill("nest")
	await _ticks(40)
	assert_int(_best_ground_tier()).is_greater_equal(Rarity.UNCOMMON)


## N2: creatures a nest spits out drop loot like any other. The 5th creature
## a nest spawns is a spitter, which always drops bits.
func test_drops_creatures_spawned_by_a_nest_drop_loot() -> void:
	await _start()
	_level.spawn_enemy(_kill_spot(), "nest", true)
	var kills: int = 0
	for chunk: int in 60:
		await _ticks(15)
		for i: int in _level.swarm.count:
			if _level.swarm.def_of(i).id != "nest" and _level.swarm.health[i] > 0.0:
				_level.swarm.damage(i, 99999.0, Vector2.RIGHT)
				kills += 1
		if kills >= KILLS_FOR_SPAWNED:
			break
	await _ticks(2)
	assert_int(kills).is_greater_equal(KILLS_FOR_SPAWNED)
	assert_int(_ground_bits() + _level.loot.haul.bits).is_greater(0)
