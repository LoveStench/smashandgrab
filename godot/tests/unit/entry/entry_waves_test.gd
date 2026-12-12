extends GdUnitTestSuite
## EntryWaves (Stage 6): the timeline, threat scaling, carriers and seeds.


func _waves() -> EntryWaves:
	return EntryWaves.from_dict(
		{
			"waves": [
				{ "at": 5.0, "foe": "b", "count": 1, "x": 0.5, "path": "hover", "carriers": 1 },
				{
					"at": 1.0,
					"foe": "a",
					"count": 4,
					"x": 0.2,
					"path": "dive",
					"spacing": 0.5,
					"spread": 0.1,
					"carriers": 1,
				},
			],
		},
	)


func test_entry_waves_spawns_are_in_time_order() -> void:
	var spawns: Array[EntrySpawn] = _waves().spawns(0.0, 1)
	var times: Array[float] = []
	for spawn: EntrySpawn in spawns:
		times.append(spawn.at)
	assert_array(times).is_equal([1.0, 1.5, 2.0, 2.5, 5.0])


func test_entry_waves_spacing_and_spread_step_each_foe() -> void:
	var spawns: Array[EntrySpawn] = _waves().spawns(0.0, 1)
	assert_float(spawns[1].x - spawns[0].x).is_equal_approx(0.1, 0.05)


func test_entry_waves_last_carriers_always_drop() -> void:
	var spawns: Array[EntrySpawn] = _waves().spawns(0.0, 1)
	var carried: Array[bool] = []
	for spawn: EntrySpawn in spawns:
		carried.append(spawn.carrier)
	assert_array(carried).is_equal([false, false, false, true, true])


func test_entry_waves_boost_adds_foes() -> void:
	assert_int(_waves().spawns(0.5, 1).size()).is_equal(8)


func test_entry_waves_zero_boost_keeps_the_count() -> void:
	assert_int(_waves().spawns(0.0, 1).size()).is_equal(5)


func test_entry_waves_same_seed_same_lanes() -> void:
	var a: Array[EntrySpawn] = _waves().spawns(0.0, 42)
	var b: Array[EntrySpawn] = _waves().spawns(0.0, 42)
	for k: int in a.size():
		assert_float(a[k].x).is_equal(b[k].x)


func test_entry_waves_lanes_stay_inside_the_field() -> void:
	var waves: EntryWaves = EntryWaves.from_dict(
		{
			"waves": [
				{ "at": 0.0, "foe": "a", "count": 5, "x": 1.0, "path": "dive", "spread": 0.5 }
			]
		},
	)
	for spawn: EntrySpawn in waves.spawns(0.0, 3):
		assert_float(spawn.x).is_between(0.04, 0.96)


func test_entry_waves_cross_check_unknown_foe() -> void:
	var data := { "waves": [{ "at": 0.0, "foe": "ghost", "count": 1, "x": 0.5, "path": "dive" }] }
	var problems: PackedStringArray = EntryWaves.cross_check(data, PackedStringArray(["a"]))
	assert_int(problems.size()).is_equal(1)
	assert_str(problems[0]).contains("ghost")


func test_entry_waves_cross_check_bad_path() -> void:
	var data := { "waves": [{ "at": 0.0, "foe": "a", "count": 1, "x": 0.5, "path": "loop" }] }
	assert_int(EntryWaves.cross_check(data, PackedStringArray(["a"])).size()).is_equal(1)


func test_entry_waves_cross_check_wave_not_an_object() -> void:
	assert_int(EntryWaves.cross_check({ "waves": [3] }, PackedStringArray()).size()).is_equal(1)


func test_entry_waves_negative_boost_thins_waves_but_keeps_one() -> void:
	# 4 foes at half is 2; the single foe stays.
	assert_int(_waves().spawns(-0.5, 1).size()).is_equal(3)


func test_entry_waves_fixed_wave_ignores_the_boost() -> void:
	var waves: EntryWaves = EntryWaves.from_dict(
		{
			"waves": [
				{ "at": 0.0, "foe": "a", "count": 1, "x": 0.5, "path": "dive", "fixed": true }
			]
		}
	)
	assert_int(waves.spawns(1.2, 1).size()).is_equal(1)


func test_entry_waves_min_threat_wave_comes_only_at_that_threat() -> void:
	var waves: EntryWaves = EntryWaves.from_dict(
		{
			"waves": [
				{ "at": 0.0, "foe": "a", "count": 2, "x": 0.5, "path": "dive", "min_threat": 55 }
			]
		}
	)
	assert_int(waves.spawns(0.0, 1, 54).size()).is_equal(0)
	assert_int(waves.spawns(0.0, 1, 55).size()).is_equal(2)
