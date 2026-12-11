extends GdUnitTestSuite

const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _swarm: SwarmSim
var _packs: PackSet


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_swarm = SwarmSim.new(TestDefs.enemy(), 16, _grid.size_pixels())
	_packs = PackSet.new()


## A sleeping two-member pack at (100,192) patrolling to (500,192).
func _add_pack() -> int:
	var a: int = _swarm.spawn(Vector2(100, 192), 0, false)
	var b: int = _swarm.spawn(Vector2(122, 192), 0, false)
	return _packs.add(
		PackedInt32Array([_swarm.ids[a], _swarm.ids[b]]),
		PackedVector2Array([Vector2.ZERO, Vector2(22, 0)]),
		Vector2(100, 192),
		Vector2(500, 192),
	)


func _run(seconds: float, speed: float = 60.0) -> void:
	for k: int in roundi(seconds * 60.0):
		_packs.step(_swarm, _grid, TICK, speed)


func test_pack_sleeping_walks_toward_waypoint() -> void:
	_add_pack()
	_run(1.0)
	assert_float(_swarm.positions[0].x).is_equal_approx(160.0, 1.0)


func test_pack_keeps_formation_while_patrolling() -> void:
	_add_pack()
	_run(2.0)
	assert_float(_swarm.positions[1].x - _swarm.positions[0].x).is_equal_approx(22.0, 0.5)


func test_pack_turns_back_at_waypoint() -> void:
	_add_pack()
	_run(9.0)
	_run(1.0)
	assert_float(_swarm.positions[0].x).is_less(480.0)


func test_pack_zero_speed_stays_put() -> void:
	_add_pack()
	_run(1.0, 0.0)
	assert_vector(_swarm.positions[0]).is_equal(Vector2(100, 192))


func test_pack_one_member_waking_alerts_all() -> void:
	var pack: int = _add_pack()
	_swarm.damage(0, 1.0)
	_run(TICK)
	assert_bool(_packs.is_alerted(pack)).is_true()
	assert_int(_swarm.awake[1]).is_equal(1)
	assert_int(_packs.alerts.size()).is_equal(1)


func test_pack_alerts_once() -> void:
	_add_pack()
	_swarm.damage(0, 1.0)
	_run(1.0)
	assert_int(_packs.alerts.size()).is_equal(1)


func test_pack_alerted_stops_patrolling() -> void:
	_add_pack()
	_swarm.damage(0, 1.0)
	_run(TICK)
	var before: Vector2 = _swarm.positions[1]
	_run(1.0)
	assert_vector(_swarm.positions[1]).is_equal(before)


func test_pack_dead_member_is_skipped() -> void:
	_add_pack()
	_swarm.positions[0] = _swarm.positions[1]
	_swarm.ids[0] = _swarm.ids[1]
	_swarm.count = 1
	_run(1.0)
	assert_float(_swarm.positions[0].x).is_greater(150.0)


func test_pack_all_dead_does_not_crash_or_alert() -> void:
	var pack: int = _add_pack()
	_swarm.count = 0
	_run(1.0)
	assert_bool(_packs.is_alerted(pack)).is_false()


## Playtest bug 2026-12-11: a pack whose turn point is behind a wall walked
## into the wall and stayed there. It follows its route round now.
func test_pack_route_round_a_wall_reaches_the_waypoint() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(
			[
				"############",
				"#....#.....#",
				"#....#.....#",
				"#..........#",
				"#..........#",
				"############",
			]
		)
	)
	var start := Vector2(64, 64)
	var goal := Vector2(288, 64)
	var a: int = _swarm.spawn(start, 0, false)
	_packs.add_route(
		PackedInt32Array([_swarm.ids[a]]),
		PackedVector2Array([Vector2.ZERO]),
		PatrolRoute.find(grid, start, goal, 10.0),
	)
	var nearest: float = INF
	for k: int in 60 * 12:
		_packs.step(_swarm, grid, TICK, 60.0)
		nearest = minf(nearest, _swarm.positions[a].distance_to(goal))
	assert_float(nearest).is_less_equal(PackSet.ARRIVE)


func test_pack_route_of_one_point_stays_put() -> void:
	var a: int = _swarm.spawn(Vector2(100, 192), 0, false)
	_packs.add_route(
		PackedInt32Array([_swarm.ids[a]]),
		PackedVector2Array([Vector2.ZERO]),
		PackedVector2Array([Vector2(100, 192)]),
	)
	_run(2.0)
	assert_vector(_swarm.positions[a]).is_equal(Vector2(100, 192))
