extends GdUnitTestSuite


func test_game_data_player_loads_typed_values() -> void:
	var def: PlayerDef = GameData.player()
	assert_float(def.max_health).is_greater(0.0)
	assert_int(typeof(def.starting_ammo)).is_equal(TYPE_INT)


func test_game_data_player_references_resolve() -> void:
	var def: PlayerDef = GameData.player()
	assert_str(GameData.weapon(def.primary_weapon).id).is_equal(def.primary_weapon)
	assert_str(GameData.weapon(def.sidearm).id).is_equal(def.sidearm)
	assert_str(GameData.melee(def.melee).id).is_equal(def.melee)


func test_game_data_sidearm_never_runs_out() -> void:
	assert_int(GameData.weapon(GameData.player().sidearm).ammo_per_shot).is_equal(0)


func test_game_data_swarmer_loads() -> void:
	assert_str(GameData.enemy("swarmer").id).is_equal("swarmer")


func test_game_data_enemy_projectile_rule_player_shots_outpace_swarm() -> void:
	var weapon: WeaponDef = GameData.weapon(GameData.player().primary_weapon)
	assert_float(weapon.projectile_speed).is_greater(GameData.enemy("swarmer").move_speed)


func test_game_data_feel_loads_typed_values() -> void:
	var def: FeelDef = GameData.feel()
	assert_float(def.shake_decay).is_greater(0.0)
	assert_int(typeof(def.gore_droplets)).is_equal(TYPE_INT)


func test_game_data_weapons_load_knockback() -> void:
	assert_float(GameData.weapon("rifle").knockback).is_greater(0.0)
