extends GdUnitTestSuite

const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _field: FlowField
var _swarm: SwarmSim
var _shots: EnemyShotSim
var _ranged: RangedBehaviour


func before_test() -> void:
	_grid = TestDefs.open_grid(30, 10)
	_field = FlowField.new(_grid)
	_swarm = SwarmSim.new(
		TestDefs.enemy(
			{
				"behaviour": "hold_at_range",
				"attack_range": 200.0,
				"shot_speed": 140.0,
				"shot_damage": 6.0,
				"fire_interval": 1.0,
				"windup": 0.5,
				"move_speed": 60.0,
			}
		),
		4,
		_grid.size_pixels(),
	)
	_shots = EnemyShotSim.new(16)
	_ranged = RangedBehaviour.new()


func _run(player: Vector2, ticks: int) -> void:
	_field.build(RoomGrid.world_to_cell(player))
	for i: int in ticks:
		_ranged.step(_swarm, _grid, TICK, player, _shots)
		_swarm.step(TICK, _grid, _field, player, 9.0)


func test_ranged_in_range_with_sight_holds_ground() -> void:
	_swarm.spawn(Vector2(200, 160))
	_run(Vector2(350, 160), 30)
	assert_int(_swarm.holding[0]).is_equal(1)
	assert_float(_swarm.positions[0].x).is_equal_approx(200.0, 1.0)


func test_ranged_winds_up_then_fires_slow_shot() -> void:
	_swarm.spawn(Vector2(200, 160))
	_run(Vector2(350, 160), 20)
	assert_int(_ranged.windups.size()).is_equal(1)
	assert_int(_ranged.shots.size()).is_equal(0)
	_run(Vector2(350, 160), 30)
	assert_int(_ranged.shots.size()).is_equal(1)
	assert_float(_shots.velocities[0].length()).is_equal_approx(140.0, 0.01)


func test_ranged_out_of_range_approaches() -> void:
	_swarm.spawn(Vector2(64, 160))
	_run(Vector2(800, 160), 30)
	assert_int(_swarm.holding[0]).is_equal(0)
	assert_float(_swarm.positions[0].x).is_greater(70.0)
	assert_int(_ranged.windups.size()).is_equal(0)


func test_ranged_without_line_of_sight_does_not_fire() -> void:
	_grid = RoomGrid.from_rows(
		PackedStringArray(["##########", "#........#", "#....#...#", "#........#", "##########"])
	)
	_field = FlowField.new(_grid)
	_swarm.spawn(RoomGrid.cell_center(Vector2i(3, 2)), 0)
	_run(RoomGrid.cell_center(Vector2i(7, 2)), 5)
	assert_int(_ranged.windups.size()).is_equal(0)


func test_ranged_without_windup_fires_at_once_with_its_shot_size() -> void:
	var def: EnemyDef = _swarm.def_of_type(0)
	def.windup = 0.0
	def.shot_radius = 6.0
	_swarm.spawn(Vector2(200, 160))
	_run(Vector2(350, 160), 2)
	assert_int(_ranged.windups.size()).is_equal(0)
	assert_int(_ranged.shots.size()).is_equal(1)
	assert_float(_shots.radii[0]).is_equal(6.0)


func test_ranged_fires_again_after_interval() -> void:
	var def: EnemyDef = _swarm.def_of_type(0)
	def.windup = 0.0
	def.fire_interval = 0.5
	_swarm.spawn(Vector2(200, 160))
	_run(Vector2(350, 160), 32)
	assert_int(_ranged.shots.size()).is_equal(2)
