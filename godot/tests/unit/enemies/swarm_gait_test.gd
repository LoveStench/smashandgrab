extends GdUnitTestSuite


func _gait(count: int, overrides: Dictionary = { }) -> SwarmGait:
	var gait := SwarmGait.new(count, 7)
	for i: int in count:
		gait.reset(i, TestDefs.enemy(overrides))
	return gait


func test_swarm_gait_no_two_small_bodies_are_alike() -> void:
	var gait: SwarmGait = _gait(20)
	for i: int in 20:
		assert_float(gait.size[i]).is_between(0.84, 1.2)
		assert_float(gait.pace[i]).is_between(0.8, 1.22)
	assert_float(gait.size[0]).is_not_equal(gait.size[1])


func test_swarm_gait_big_creatures_barely_vary() -> void:
	var gait: SwarmGait = _gait(20, { "radius": 20.0 })
	for i: int in 20:
		assert_float(gait.size[i]).is_between(0.94, 1.08)


func test_swarm_gait_steering_never_turns_back() -> void:
	var gait: SwarmGait = _gait(50)
	for k: int in 120:
		gait.begin(1.0 / 60.0, Vector2(500, k * 3.0))
		for i: int in 50:
			var bent: Vector2 = gait.steer(i, Vector2.RIGHT, Vector2(0, 0), true)
			assert_float(bent.dot(Vector2.RIGHT)).is_greater(0.5)


func test_swarm_gait_close_body_crouches_then_leaps_at_the_player() -> void:
	var gait: SwarmGait = _gait(1)
	var paces: Array[float] = []
	for k: int in 180:
		gait.begin(1.0 / 60.0, Vector2(60, 0))
		gait.steer(0, Vector2.RIGHT, Vector2.ZERO, true)
		paces.append(gait.pace[0])
	assert_float(paces.min()).is_equal_approx(SwarmGait.CROUCH_SPEED, 0.001)
	assert_float(paces.max()).is_equal_approx(SwarmGait.LEAP_SPEED, 0.001)
	assert_int(paces.find(paces.min())).is_less(paces.find(paces.max()))


func test_swarm_gait_rushing_body_runs_on_past_the_player() -> void:
	var gait: SwarmGait = _gait(1)
	gait.enlist(0, WaveShape.from_dict("charge", { "rush": 1.6 }))
	gait.begin(0.1, Vector2(80, 0))
	assert_vector(gait.steer(0, Vector2.RIGHT, Vector2.ZERO, true)).is_equal(Vector2.RIGHT)
	gait.begin(0.1, Vector2(80, 0))
	assert_vector(gait.steer(0, Vector2.LEFT, Vector2(120, 0), true)).is_equal(Vector2.RIGHT)


func test_swarm_gait_swap_carries_the_enlisted_mark() -> void:
	var gait: SwarmGait = _gait(3)
	gait.enlist(2, WaveShape.new())
	gait.swap(0, 2)
	assert_int(gait.enlisted_count(2)).is_equal(1)


func test_swarm_gait_neighbours_flinch_when_one_dies() -> void:
	var grid: RoomGrid = TestDefs.open_grid(40, 20)
	var swarm := SwarmSim.new(TestDefs.enemy({ "move_speed": 0.001 }), 8, grid.size_pixels())
	swarm.gait = SwarmGait.new(8, 1)
	var victim: int = swarm.spawn(Vector2(300, 300))
	swarm.spawn(Vector2(330, 300))
	swarm.damage(victim, 1000.0)
	var field := FlowField.new(grid)
	field.build(Vector2i(2, 2))
	for k: int in 5:
		swarm.step(1.0 / 60.0, grid, field, Vector2(80, 80), 10.0)
	assert_int(swarm.count).is_equal(1)
	assert_float(swarm.positions[0].x).is_greater(331.0)
