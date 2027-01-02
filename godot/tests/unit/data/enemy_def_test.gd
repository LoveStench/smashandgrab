extends GdUnitTestSuite


func test_enemy_def_burst_without_radius_reports_it() -> void:
	var problems: PackedStringArray = EnemyDef.cross_check({ "behaviour": "burst" })
	assert_array(Array(problems)).contains(["behaviour 'burst' needs 'burst_radius' above 0"])


func test_enemy_def_lasso_missing_pull_reports_it() -> void:
	var problems: PackedStringArray = EnemyDef.cross_check(
		{
			"behaviour": "lasso",
			"attack_range": 200.0,
			"shot_speed": 500.0,
			"fire_interval": 2.0,
			"lasso_break_damage": 20.0,
		}
	)
	assert_array(Array(problems)).is_equal(["behaviour 'lasso' needs 'lasso_pull' above 0"])


func test_enemy_def_howl_zero_charge_reports_it() -> void:
	var problems: PackedStringArray = EnemyDef.cross_check(
		{ "behaviour": "howl", "scream_charge": 0.0, "scream_radius": 300.0 }
	)
	assert_array(Array(problems)).is_equal(["behaviour 'howl' needs 'scream_charge' above 0"])


func test_enemy_def_nest_without_spawn_id_reports_it() -> void:
	var problems: PackedStringArray = EnemyDef.cross_check(
		{ "behaviour": "nest", "nest_spawn_interval": 1.0, "nest_spawn_budget": 5 }
	)
	assert_array(Array(problems)).is_equal(["behaviour 'nest' needs 'nest_spawn' (an enemy id)"])


func test_enemy_def_chase_needs_nothing_extra() -> void:
	assert_array(Array(EnemyDef.cross_check({ "behaviour": "chase" }))).is_empty()


func test_enemy_def_bursts_and_anchored_flags() -> void:
	assert_bool(TestDefs.enemy({ "behaviour": "burst" }).bursts()).is_true()
	assert_bool(TestDefs.enemy({ "behaviour": "nest" }).is_anchored()).is_true()
	assert_bool(TestDefs.enemy().bursts()).is_false()
	assert_bool(TestDefs.enemy().is_anchored()).is_false()


func test_game_data_full_roster_loads() -> void:
	for id: String in RaidLevel.CREATURES:
		assert_object(GameData.enemy(id)).is_not_null()


func test_enemy_def_nest_spawn_for_no_alt_is_main() -> void:
	var def := TestDefs.enemy({ "nest_spawn": "a" })
	assert_str(def.nest_spawn_for(5)).is_equal("a")


func test_enemy_def_nest_spawn_for_every_nth_is_alt() -> void:
	var def := TestDefs.enemy(
		{ "nest_spawn": "a", "nest_spawn_alt": "b", "nest_spawn_alt_every": 3 }
	)
	assert_array(
		[def.nest_spawn_for(1), def.nest_spawn_for(2), def.nest_spawn_for(3), def.nest_spawn_for(6)]
	).is_equal(["a", "a", "b", "b"])


func test_enemy_def_nest_spawn_for_zero_every_is_main() -> void:
	var def := TestDefs.enemy(
		{ "nest_spawn": "a", "nest_spawn_alt": "b", "nest_spawn_alt_every": 0 }
	)
	assert_str(def.nest_spawn_for(5)).is_equal("a")


func test_enemy_def_elite_is_the_base_times_the_raid_numbers() -> void:
	var raid := RaidDef.new()
	raid.elite_health = 3.0
	raid.elite_damage = 2.0
	raid.elite_size = 1.5
	raid.elite_threat = 4.0
	var base: EnemyDef = TestDefs.enemy({ "loot": "small_creature" })
	var elite: EnemyDef = EnemyDef.elite_of(base, raid)
	assert_str(elite.id).is_equal("elite_test_enemy")
	assert_bool(elite.elite).is_true()
	assert_array([elite.max_health, elite.contact_damage, elite.radius, elite.threat]).is_equal(
		[60.0, 10.0, 12.0, 4.0]
	)
	assert_str(elite.loot).is_equal("small_creature")
	assert_float(base.max_health).is_equal(20.0)


func test_grown_stops_at_a_door_and_never_shrinks_a_nest() -> void:
	assert_float(EnemyDef.grown(10.0, 1.5)).is_equal(15.0)
	assert_float(EnemyDef.grown(20.0, 1.5)).is_equal(EnemyDef.GROWN_MOST)
	assert_float(EnemyDef.grown(30.0, 1.5)).is_equal(30.0)


func test_elite_with_its_own_table_rolls_that_one() -> void:
	var base: EnemyDef = TestDefs.enemy(
		{ "loot": "small_creature", "elite_loot": "elite_creature" }
	)
	assert_str(EnemyDef.elite_of(base, RaidDef.new()).loot).is_equal("elite_creature")
	assert_str(base.loot).is_equal("small_creature")
