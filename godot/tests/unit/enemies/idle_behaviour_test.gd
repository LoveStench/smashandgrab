extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const HOME := Vector2(320, 192)
const NEAR := Vector2(400, 192)
const REACH := 600.0

var _grid: RoomGrid
var _swarm: SwarmSim
var _idle: IdleBehaviour


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_swarm = SwarmSim.new(TestDefs.enemy(), 16, _grid.size_pixels())
	_idle = IdleBehaviour.new(7)


func _sleeper(at: Vector2 = HOME) -> int:
	var i: int = _swarm.spawn(at, 0, false)
	_swarm.idles[i] = 1
	return i


func _run(seconds: float, player: Vector2 = NEAR) -> void:
	for k: int in roundi(seconds * 60.0):
		_idle.step(_swarm, _grid, TICK, player, REACH)


func test_idle_sleeper_moves_off_its_spot() -> void:
	_sleeper()
	var moved: bool = false
	for k: int in 20:
		_run(0.5)
		moved = moved or _swarm.positions[0].distance_to(HOME) > 4.0
	assert_bool(moved).is_true()


func test_idle_sleeper_stays_near_home() -> void:
	_sleeper()
	var furthest: float = 0.0
	for k: int in 120:
		_run(0.5)
		furthest = maxf(furthest, _swarm.positions[0].distance_to(HOME))
	assert_float(furthest).is_less_equal(_idle.wander + 1.0)


func test_idle_sleeper_turns_around() -> void:
	_sleeper()
	var facings: Dictionary = { }
	for k: int in 40:
		_run(0.5)
		facings[snappedf(_swarm.facings[0], 0.1)] = true
	assert_int(facings.size()).is_greater(2)


func test_idle_same_seed_same_moves() -> void:
	_sleeper()
	_run(10.0)
	var first: Vector2 = _swarm.positions[0]
	before_test()
	_sleeper()
	_run(10.0)
	assert_vector(_swarm.positions[0]).is_equal(first)


func test_idle_awake_enemy_is_left_alone() -> void:
	var i: int = _sleeper()
	_swarm.awake[i] = 1
	_run(10.0)
	assert_vector(_swarm.positions[i]).is_equal(HOME)


func test_idle_unmarked_sleeper_is_left_alone() -> void:
	var i: int = _sleeper()
	_swarm.idles[i] = 0
	_run(10.0)
	assert_vector(_swarm.positions[i]).is_equal(HOME)


func test_idle_sleeper_beyond_reach_is_left_alone() -> void:
	_sleeper()
	_run(10.0, HOME + Vector2(REACH + 50.0, 0.0))
	assert_vector(_swarm.positions[0]).is_equal(HOME)


func test_idle_sleeper_never_enters_walls() -> void:
	_sleeper(Vector2(48, 48))
	for k: int in 60:
		_run(0.5, Vector2(100, 100))
		assert_bool(_grid.is_solid(RoomGrid.world_to_cell(_swarm.positions[0]))).is_false()


func test_swarm_swap_remove_keeps_home() -> void:
	_sleeper(Vector2(100, 100))
	_sleeper(Vector2(200, 100))
	_swarm.agro_radius = 50.0
	_swarm.damage(0, 999.0)
	_swarm.step(TICK, _grid, FlowField.new(_grid), Vector2(1000, 300), 8.0)
	assert_vector(_swarm.homes[0]).is_equal(Vector2(200, 100))
	assert_int(_swarm.idles[0]).is_equal(1)
