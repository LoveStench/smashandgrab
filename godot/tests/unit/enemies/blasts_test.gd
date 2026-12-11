extends GdUnitTestSuite

var _swarm: SwarmSim
var _bloater: EnemyDef


func before_test() -> void:
	_bloater = TestDefs.enemy(
		{
			"behaviour": "burst",
			"burst_radius": 60.0,
			"burst_damage": 30.0,
			"burst_enemy_damage": 50.0,
		}
	)
	_swarm = SwarmSim.new(TestDefs.enemy({ "max_health": 100.0 }), 8, Vector2(800, 800))
	_swarm.add_type(_bloater)


func _explode(at: Vector2, player: Vector2) -> float:
	_swarm.reindex()
	return Blasts.explode(_swarm, at, _bloater, player, 9.0)


func test_blasts_player_in_radius_takes_burst_damage() -> void:
	assert_float(_explode(Vector2(200, 200), Vector2(240, 200))).is_equal(30.0)


func test_blasts_player_outside_radius_takes_nothing() -> void:
	assert_float(_explode(Vector2(200, 200), Vector2(300, 200))).is_equal(0.0)


func test_blasts_player_exactly_at_edge_is_hit() -> void:
	assert_float(_explode(Vector2(200, 200), Vector2(269, 200))).is_equal(30.0)


func test_blasts_enemy_in_radius_takes_enemy_damage() -> void:
	_swarm.spawn(Vector2(230, 200))
	_explode(Vector2(200, 200), Vector2(600, 600))
	assert_float(_swarm.health[0]).is_equal(50.0)


func test_blasts_enemy_outside_radius_is_untouched() -> void:
	_swarm.spawn(Vector2(400, 200))
	_explode(Vector2(200, 200), Vector2(600, 600))
	assert_float(_swarm.health[0]).is_equal(100.0)


func test_blasts_hit_bloater_in_radius_dies_so_blasts_chain() -> void:
	_swarm.spawn(Vector2(230, 200), 1)
	_explode(Vector2(200, 200), Vector2(600, 600))
	assert_float(_swarm.health[0]).is_less_equal(0.0)


func test_blasts_wake_sleeping_enemies_in_radius() -> void:
	_swarm.spawn(Vector2(230, 200), 0, false)
	_explode(Vector2(200, 200), Vector2(600, 600))
	assert_int(_swarm.awake[0]).is_equal(1)


func test_blasts_enemy_on_the_centre_still_takes_damage() -> void:
	_swarm.spawn(Vector2(200, 200))
	_explode(Vector2(200, 200), Vector2(600, 600))
	assert_float(_swarm.health[0]).is_equal(50.0)


func test_swarm_bloater_in_reach_bursts_itself() -> void:
	_swarm.spawn(Vector2(200, 200), 1)
	var grid: RoomGrid = TestDefs.open_grid(20, 20)
	var field := FlowField.new(grid)
	field.build(RoomGrid.world_to_cell(Vector2(210, 200)))
	var dealt: float = _swarm.step(1.0 / 60.0, grid, field, Vector2(210, 200), 9.0)
	assert_float(dealt).is_equal(0.0)
	assert_int(_swarm.count).is_equal(0)
	assert_int(_swarm.deaths.size()).is_equal(1)


func test_blasts_explode_at_uses_the_given_radius_and_damages() -> void:
	_swarm.spawn(Vector2(280, 200))
	_swarm.spawn(Vector2(320, 200))
	_swarm.reindex()
	var hurt: float = Blasts.explode_at(
		_swarm,
		Vector2(200, 200),
		90.0,
		70.0,
		15.0,
		Vector2(250, 200),
		9.0,
	)
	assert_float(hurt).is_equal(15.0)
	assert_float(_swarm.health[0]).is_equal(30.0)
	assert_float(_swarm.health[1]).is_equal(100.0)


func test_blasts_explode_at_zero_player_damage_spares_the_player() -> void:
	_swarm.reindex()
	var hurt: float = Blasts.explode_at(
		_swarm,
		Vector2(200, 200),
		90.0,
		70.0,
		0.0,
		Vector2(200, 200),
		9.0,
	)
	assert_float(hurt).is_equal(0.0)
