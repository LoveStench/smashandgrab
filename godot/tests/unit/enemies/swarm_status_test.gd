extends GdUnitTestSuite
## Draft 53: burning, plague, slow and nails on the swarm.

const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _swarm: SwarmSim
var _field: FlowField


func before_test() -> void:
	_grid = TestDefs.open_grid(20, 12)
	_swarm = SwarmSim.new(TestDefs.enemy(), 8, _grid.size_pixels())
	_field = FlowField.new(_grid)


func _plague(jumps: int = 1) -> WeaponDef:
	return TestDefs.weapon(
		{ "plague_dps": 8.0, "plague_seconds": 3.0, "plague_jumps": jumps, "plague_reach": 85.0 }
	)


func _step(ticks: int) -> void:
	for i: int in ticks:
		_swarm.status.step(TICK, _swarm, _grid)
		TestDefs.run_swarm(_swarm, _grid, _field, Vector2(600, 350), 1)


func test_plague_death_passes_to_the_nearest_healthy() -> void:
	for x: int in [100, 140, 300]:
		_swarm.spawn(Vector2(x, 100), 0, false)
	_swarm.reindex()
	var near: int = _swarm.ids[1]
	_swarm.status.afflict(0, _plague(2), 0)
	_swarm.damage(0, 999.0)
	_step(1)
	assert_float(_swarm.status.plague[_swarm.index_of_id(near)]).is_greater(0.0)
	assert_int(_swarm.status.jumps.size()).is_equal(2)


func test_plague_kill_goes_down_to_its_gun() -> void:
	_swarm.spawn(Vector2(100, 100), 0, false)
	_swarm.reindex()
	_swarm.health[0] = 1.0
	_swarm.status.afflict(0, _plague(), 3)
	_step(20)
	assert_int(_swarm.count).is_equal(0)
	assert_int(_swarm.death_sources[0]).is_equal(3)


func test_status_follows_a_creature_when_another_dies() -> void:
	_swarm.spawn(Vector2(100, 100), 0, false)
	_swarm.spawn(Vector2(400, 200), 0, false)
	_swarm.reindex()
	var id: int = _swarm.ids[1]
	_swarm.status.slow(1, 0.5, 9.0)
	_swarm.damage(0, 999.0)
	_step(1)
	assert_int(_swarm.count).is_equal(1)
	assert_float(_swarm.status.speed_scale(_swarm.index_of_id(id))).is_equal(0.5)


func test_new_spawn_in_a_used_slot_starts_clean() -> void:
	_swarm.spawn(Vector2(100, 100), 0, false)
	_swarm.reindex()
	_swarm.status.afflict(0, _plague(), 0)
	_swarm.status.slow(0, 0.2, 9.0)
	_swarm.damage(0, 999.0)
	_step(1)
	_swarm.spawn(Vector2(500, 100), 0, false)
	assert_int(_swarm.status.on[0]).is_equal(0)
	assert_float(_swarm.status.speed_scale(0)).is_equal(1.0)


func test_slowed_creature_walks_slower() -> void:
	var gone := PackedFloat32Array()
	for scale: float in [1.0, 0.25]:
		before_test()
		_field.build(RoomGrid.world_to_cell(Vector2(500, 100)))
		_swarm.spawn(Vector2(100, 100), 0, true)
		_swarm.reindex()
		_swarm.status.slow(0, scale, 9.0)
		for i: int in 60:
			_swarm.status.step(TICK, _swarm, _grid)
			TestDefs.run_swarm(_swarm, _grid, _field, Vector2(500, 100), 1)
		gone.append(_swarm.positions[0].distance_to(Vector2(100, 100)))
	assert_float(gone[1]).is_less(gone[0] * 0.5)


func test_nailed_creature_does_not_bite() -> void:
	_swarm.spawn(Vector2(300, 200), 0, true)
	_swarm.reindex()
	_swarm.status.nailed[0] = SwarmStatus.PINNED
	_swarm.status.on[0] = 1
	assert_float(TestDefs.run_swarm(_swarm, _grid, _field, Vector2(302, 200), 5)).is_equal(0.0)


func test_wear_down_hurts_without_the_hit_flash() -> void:
	_swarm.spawn(Vector2(100, 100))
	assert_bool(_swarm.wear_down(0, 5.0)).is_false()
	assert_float(_swarm.health[0]).is_equal(15.0)
	assert_float(_swarm.flash[0]).is_equal(0.0)
	assert_bool(_swarm.wear_down(0, 50.0)).is_true()
	assert_bool(_swarm.wear_down(9, 5.0)).is_false()
