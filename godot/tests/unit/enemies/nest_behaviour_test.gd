extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const RANGE := 200.0

var _swarm: SwarmSim
var _nests: NestBehaviour
var _type_of: Dictionary[String, int] = { "test_enemy": 0 }


func before_test() -> void:
	_type_of = { "test_enemy": 0 }
	_swarm = SwarmSim.new(TestDefs.enemy(), 64, Vector2(4000, 4000))
	_swarm.add_type(
		TestDefs.enemy(
			{
				"id": "nest",
				"behaviour": "nest",
				"move_speed": 0.0,
				"radius": 20.0,
				"nest_spawn": "test_enemy",
				"nest_spawn_interval": 1.0,
				"nest_spawn_budget": 5,
			}
		)
	)
	_nests = NestBehaviour.new(1)


func _run(player: Vector2, seconds: float, threat: float = 0.0) -> void:
	for k: int in roundi(seconds * 60.0):
		_nests.step(_swarm, TICK, player, RANGE, threat, _type_of)


func _spawned() -> int:
	return _swarm.count - 1


func test_nest_player_in_range_activates_and_spawns() -> void:
	_swarm.spawn(Vector2(500, 500), 1, false)
	_run(Vector2(600, 500), 0.6)
	assert_int(_nests.activations.size()).is_equal(1)
	assert_int(_spawned()).is_equal(1)


func test_nest_player_out_of_range_stays_quiet() -> void:
	_swarm.spawn(Vector2(500, 500), 1, false)
	_run(Vector2(900, 500), 5.0)
	assert_int(_spawned()).is_equal(0)


func test_nest_player_leaving_range_pauses_spawning() -> void:
	_swarm.spawn(Vector2(500, 500), 1, false)
	_run(Vector2(600, 500), 0.6)
	_run(Vector2(900, 500), 5.0)
	assert_int(_spawned()).is_equal(1)


func test_nest_woken_keeps_spawning_out_of_range() -> void:
	_swarm.spawn(Vector2(500, 500), 1, false)
	_swarm.damage(0, 1.0)
	_run(Vector2(2000, 500), 2.6)
	assert_int(_spawned()).is_equal(3)


func test_nest_stops_at_budget() -> void:
	_swarm.spawn(Vector2(500, 500), 1, true)
	_run(Vector2(600, 500), 20.0, 100.0)
	assert_int(_spawned()).is_equal(5)


func test_nest_round_size_grows_with_threat() -> void:
	assert_int(NestBehaviour.round_size(0.0)).is_equal(1)
	assert_int(NestBehaviour.round_size(34.0)).is_equal(2)
	assert_int(NestBehaviour.round_size(100.0)).is_equal(3)


func test_nest_round_size_negative_threat_is_one() -> void:
	assert_int(NestBehaviour.round_size(-10.0)).is_equal(1)


func test_nest_spawned_creatures_are_awake() -> void:
	_swarm.spawn(Vector2(500, 500), 1, false)
	_run(Vector2(600, 500), 0.6)
	assert_int(_swarm.awake[1]).is_equal(1)


func test_nest_unknown_spawn_id_spawns_nothing() -> void:
	_type_of = { }
	_swarm.spawn(Vector2(500, 500), 1, true)
	_run(Vector2(600, 500), 3.0)
	assert_int(_spawned()).is_equal(0)


func test_nest_wake_within_wakes_only_nests_in_radius() -> void:
	_swarm.spawn(Vector2(500, 500), 1, false)
	_swarm.spawn(Vector2(1500, 500), 1, false)
	_swarm.spawn(Vector2(520, 500), 0, false)
	assert_int(NestBehaviour.wake_within(_swarm, Vector2(400, 500), 300.0)).is_equal(1)
	assert_int(_swarm.awake[0]).is_equal(1)
	assert_int(_swarm.awake[1]).is_equal(0)
	assert_int(_swarm.awake[2]).is_equal(0)


func test_nest_is_not_moved_by_the_swarm() -> void:
	_swarm.spawn(Vector2(500, 500), 1, true)
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	var field := FlowField.new(grid)
	field.build(RoomGrid.world_to_cell(Vector2(600, 500)))
	TestDefs.run_swarm(_swarm, grid, field, Vector2(600, 500), 30)
	assert_vector(_swarm.positions[0]).is_equal(Vector2(500, 500))


func test_nest_alt_spawn_every_fifth_is_alt() -> void:
	var alt_type: int = _swarm.add_type(TestDefs.enemy({ "id": "alt" }))
	var nest: int = _swarm.add_type(
		TestDefs.enemy(
			{
				"id": "nest",
				"behaviour": "nest",
				"move_speed": 0.0,
				"radius": 20.0,
				"nest_spawn": "test_enemy",
				"nest_spawn_interval": 0.1,
				"nest_spawn_budget": 10,
				"nest_spawn_alt": "alt",
				"nest_spawn_alt_every": 5,
			}
		)
	)
	var types: Dictionary[String, int] = { "test_enemy": 0, "alt": alt_type }
	_swarm.spawn(Vector2(500, 500), nest, true)
	for k: int in 120:
		_nests.step(_swarm, TICK, Vector2(600, 500), RANGE, 0.0, types)
	var alts: int = 0
	for i: int in _swarm.count:
		alts += 1 if _swarm.types[i] == alt_type else 0
	assert_int(_swarm.count - 1).is_equal(10)
	assert_int(alts).is_equal(2)


func test_nest_alt_spawn_unknown_type_falls_back_to_main() -> void:
	var nest: int = _swarm.add_type(
		TestDefs.enemy(
			{
				"id": "nest",
				"behaviour": "nest",
				"move_speed": 0.0,
				"radius": 20.0,
				"nest_spawn": "test_enemy",
				"nest_spawn_interval": 0.1,
				"nest_spawn_budget": 5,
				"nest_spawn_alt": "missing",
				"nest_spawn_alt_every": 1,
			}
		)
	)
	_swarm.spawn(Vector2(500, 500), nest, true)
	_run(Vector2(600, 500), 2.0)
	assert_int(_swarm.count - 1).is_equal(5)
