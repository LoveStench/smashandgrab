extends GdUnitTestSuite

const VIEW := Rect2(0, 0, 960, 540)


func _swarm() -> SwarmSim:
	var swarm := SwarmSim.new(TestDefs.enemy(), 8, Vector2(2000, 2000))
	swarm.add_type(TestDefs.enemy({ "id": "brute" }))
	return swarm


func test_footfall_awake_heavy_on_screen_steps() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100), 1)
	assert_int(Footfalls.new().tick(Footfalls.STEP_SECONDS, swarm, 1, VIEW).size()).is_equal(1)


func test_footfall_waits_for_step_time() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100), 1)
	assert_int(Footfalls.new().tick(0.1, swarm, 1, VIEW).size()).is_equal(0)


func test_footfall_ignores_sleepers_off_screen_and_other_types() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100), 1, false)
	swarm.spawn(Vector2(1500, 100), 1)
	swarm.spawn(Vector2(100, 100), 0)
	assert_int(Footfalls.new().tick(Footfalls.STEP_SECONDS, swarm, 1, VIEW).size()).is_equal(0)
