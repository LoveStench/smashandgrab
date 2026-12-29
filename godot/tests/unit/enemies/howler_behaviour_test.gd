extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const VIEW := Rect2(0, 0, 960, 540)

var _swarm: SwarmSim
var _howler: HowlerBehaviour


func before_test() -> void:
	_swarm = SwarmSim.new(TestDefs.enemy(), 4, Vector2(4000, 4000))
	_swarm.add_type(
		TestDefs.enemy(
			{
				"behaviour": "howl",
				"scream_charge": 1.0,
				"scream_radius": 300.0,
				"scream_rest": 2.0,
				"flee_range": 200.0,
			}
		)
	)
	_howler = HowlerBehaviour.new()


func _run(ticks: int, view: Rect2 = VIEW) -> void:
	for k: int in ticks:
		_howler.step(_swarm, TICK, view)


func test_howler_awake_on_screen_screams_at_full_charge() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_run(61)
	assert_int(_howler.screams.size()).is_equal(1)
	assert_int(_howler.scream_types[0]).is_equal(1)


func test_howler_before_full_charge_does_not_scream() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_run(55)
	assert_int(_howler.screams.size()).is_equal(0)


func test_howler_off_screen_does_not_charge() -> void:
	_swarm.spawn(Vector2(2000, 2000), 1)
	_run(120)
	assert_float(_swarm.ability_timer[0]).is_equal(0.0)
	assert_int(_howler.screams.size()).is_equal(0)


func test_howler_asleep_does_not_charge() -> void:
	_swarm.spawn(Vector2(100, 100), 1, false)
	_run(120)
	assert_float(HowlerBehaviour.charge_of(_swarm, 0)).is_equal(0.0)


func test_howler_charge_pauses_off_screen_and_resumes() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_run(30)
	_run(60, Rect2(1000, 1000, 10, 10))
	assert_float(HowlerBehaviour.charge_of(_swarm, 0)).is_equal_approx(0.5, 0.02)


func test_howler_charge_cue_fires_once_past_sixty_percent() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_run(40)
	_run(10)
	assert_int(_howler.charges.size()).is_equal(1)


func test_howler_charge_resets_after_scream() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_run(62)
	assert_float(HowlerBehaviour.charge_of(_swarm, 0)).is_less(0.1)


func test_howler_charge_of_non_howler_is_zero() -> void:
	_swarm.spawn(Vector2(100, 100), 0)
	_run(60)
	assert_float(HowlerBehaviour.charge_of(_swarm, 0)).is_equal(0.0)


func test_howler_rests_after_a_scream() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_run(61 + 119)
	assert_float(HowlerBehaviour.charge_of(_swarm, 0)).is_equal(0.0)
	_run(61)
	assert_int(_howler.screams.size()).is_equal(1)
	_run(2)
	assert_int(_howler.screams.size()).is_equal(2)


func test_howler_runs_from_a_near_player_and_stands_when_far() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_howler.step(_swarm, TICK, VIEW, Vector2(250, 100))
	assert_int(_swarm.fleeing[0]).is_equal(1)
	assert_int(_swarm.holding[0]).is_equal(0)
	_howler.step(_swarm, TICK, VIEW, Vector2(500, 100))
	assert_int(_swarm.fleeing[0]).is_equal(0)
	assert_int(_swarm.holding[0]).is_equal(1)


func test_howler_keeps_running_a_little_past_its_range() -> void:
	_swarm.spawn(Vector2(100, 100), 1)
	_howler.step(_swarm, TICK, VIEW, Vector2(330, 100))
	assert_int(_swarm.fleeing[0]).is_equal(0)
	_howler.step(_swarm, TICK, VIEW, Vector2(290, 100))
	_howler.step(_swarm, TICK, VIEW, Vector2(330, 100))
	assert_int(_swarm.fleeing[0]).is_equal(1)


func test_howler_running_gets_further_from_the_player() -> void:
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	var field := FlowField.new(grid)
	var player := Vector2(480, 480)
	field.build(RoomGrid.world_to_cell(player))
	_swarm.spawn(player + Vector2(60, 0), 1)
	for k: int in 60:
		_howler.step(_swarm, TICK, VIEW, player)
		_swarm.step(TICK, grid, field, player, 9.0)
	assert_float(_swarm.positions[0].distance_to(player)).is_greater(70.0)
