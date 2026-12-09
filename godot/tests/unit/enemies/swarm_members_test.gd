extends GdUnitTestSuite

var _swarm: SwarmSim
var _ranged: int
var _nest: int


func before_test() -> void:
	_swarm = SwarmSim.new(TestDefs.enemy(), 16, Vector2(640, 640))
	_ranged = _swarm.add_type(TestDefs.enemy({ "id": "shooter", "behaviour": "hold_at_range" }))
	_nest = _swarm.add_type(
		TestDefs.enemy({ "id": "nest", "behaviour": "nest", "move_speed": 0.0 })
	)


func _spawn(type: int) -> int:
	return _swarm.spawn(Vector2(100, 100), type)


func test_swarm_members_lists_only_that_behaviour() -> void:
	_spawn(0)
	_spawn(_ranged)
	_spawn(0)
	_spawn(_nest)
	_spawn(_ranged)
	assert_array(Array(_swarm.members("hold_at_range"))).is_equal([1, 4])
	assert_array(Array(_swarm.members("nest"))).is_equal([3])


func test_swarm_members_chasers_are_not_grouped() -> void:
	_spawn(0)
	assert_int(_swarm.members("chase").size()).is_equal(0)


func test_swarm_members_unknown_behaviour_is_empty() -> void:
	_spawn(_ranged)
	assert_int(_swarm.members("lasso").size()).is_equal(0)


func test_swarm_members_empty_swarm_is_empty() -> void:
	assert_int(_swarm.members("hold_at_range").size()).is_equal(0)


func test_swarm_members_follow_new_spawns() -> void:
	_spawn(_ranged)
	assert_int(_swarm.members("hold_at_range").size()).is_equal(1)
	_spawn(_ranged)
	assert_array(Array(_swarm.members("hold_at_range"))).is_equal([0, 1])


func test_swarm_members_follow_swap_remove() -> void:
	_spawn(_ranged)
	_spawn(0)
	_spawn(_ranged)
	_swarm.damage(0, 999.0)
	TestDefs.run_swarm(
		_swarm,
		TestDefs.open_grid(20, 20),
		FlowField.new(TestDefs.open_grid(20, 20)),
		Vector2(500, 500),
		1,
	)
	var shooters: PackedInt32Array = _swarm.members("hold_at_range")
	assert_int(shooters.size()).is_equal(1)
	assert_int(_swarm.types[shooters[0]]).is_equal(_ranged)


func test_swarm_members_list_held_while_spawning_stays_valid() -> void:
	_spawn(_nest)
	var nests: PackedInt32Array = _swarm.members("nest")
	_spawn(_nest)
	assert_array(Array(nests)).is_equal([0])
	assert_array(Array(_swarm.members("nest"))).is_equal([0, 1])


func test_swarm_members_clear_empties_lists() -> void:
	_spawn(_ranged)
	_swarm.members("hold_at_range")
	_swarm.clear()
	assert_int(_swarm.members("hold_at_range").size()).is_equal(0)
