extends GdUnitTestSuite

const TICK := 1.0 / 60.0

var _grid: RoomGrid


func before_test() -> void:
	_grid = RoomGrid.from_rows(PackedStringArray(["##########", "#...~~...#", "##########"]))


func _run(shots: EnemyShotSim, player: Vector2, ticks: int) -> float:
	var dealt: float = 0.0
	for i: int in ticks:
		dealt += shots.step(TICK, _grid, player, 9.0)
	return dealt


func test_shot_hits_player_and_deals_damage() -> void:
	var shots := EnemyShotSim.new(8)
	shots.fire(Vector2(48, 48), Vector2.RIGHT, 300.0, 7.0)
	assert_float(_run(shots, Vector2(240, 48), 60)).is_equal(7.0)
	assert_int(shots.count).is_equal(0)
	assert_int(shots.player_hits.size()).is_equal(1)


func test_shot_flies_over_gap() -> void:
	var shots := EnemyShotSim.new(8)
	shots.fire(Vector2(48, 48), Vector2.RIGHT, 300.0, 7.0)
	assert_float(_run(shots, Vector2(240, 48), 60)).is_greater(0.0)
	assert_int(shots.wall_hits.size()).is_equal(0)


func test_shot_stops_at_wall() -> void:
	var shots := EnemyShotSim.new(8)
	shots.fire(Vector2(48, 48), Vector2.RIGHT, 300.0, 7.0)
	_run(shots, Vector2(-500, -500), 120)
	assert_int(shots.count).is_equal(0)
	assert_int(shots.wall_hits.size()).is_equal(1)


func test_fire_pool_full_is_refused() -> void:
	var shots := EnemyShotSim.new(1)
	assert_bool(shots.fire(Vector2(48, 48), Vector2.RIGHT, 100.0, 1.0)).is_true()
	assert_bool(shots.fire(Vector2(48, 48), Vector2.RIGHT, 100.0, 1.0)).is_false()


func test_fire_zero_direction_is_refused() -> void:
	assert_bool(EnemyShotSim.new(4).fire(Vector2(48, 48), Vector2.ZERO, 100.0, 1.0)).is_false()


func test_bigger_shot_hits_player_from_further_away() -> void:
	var small := EnemyShotSim.new(4)
	var big := EnemyShotSim.new(4)
	var player := Vector2(48, 48 + 9.0 + 5.0)
	small.fire(Vector2(36, 48), Vector2.RIGHT, 300.0, 5.0, 4.0)
	big.fire(Vector2(36, 48), Vector2.RIGHT, 300.0, 5.0, 6.0)
	assert_float(_run(small, player, 20)).is_equal(0.0)
	assert_float(_run(big, player, 20)).is_equal(5.0)


func test_enemy_shot_sim_cut_arc_takes_the_nearest_in_the_arc() -> void:
	var sim := EnemyShotSim.new(8)
	sim.fire(Vector2(240, 200), Vector2.LEFT, 100.0, 5.0, 4.0)
	sim.fire(Vector2(215, 200), Vector2.LEFT, 100.0, 5.0, 4.0)
	sim.fire(Vector2(170, 200), Vector2.RIGHT, 100.0, 5.0, 4.0)
	var gone: PackedVector2Array = sim.cut_arc(Vector2(200, 200), Vector2.RIGHT, 48.0, 0.9, 1)
	assert_array(Array(gone)).is_equal([Vector2(215, 200)])
	assert_int(sim.count).is_equal(2)


func test_enemy_shot_sim_reach_ends_the_shot() -> void:
	var sim := EnemyShotSim.new(8)
	var grid: RoomGrid = TestDefs.open_grid(40, 12)
	sim.fire(Vector2(100, 200), Vector2.RIGHT, 100.0, 5.0, 4.0, 50.0)
	for k: int in 6:
		sim.step(0.1, grid, Vector2(1000, 200), 9.0)
	assert_int(sim.count).is_equal(0)


func test_enemy_shot_sim_take_all_empties_the_air() -> void:
	var sim := EnemyShotSim.new(8)
	sim.fire(Vector2(10, 20), Vector2.RIGHT, 100.0, 5.0)
	sim.fire(Vector2(30, 40), Vector2.RIGHT, 100.0, 5.0)
	var gone: PackedVector2Array = sim.take_all()
	assert_array(gone).is_equal(PackedVector2Array([Vector2(10, 20), Vector2(30, 40)]))
	assert_int(sim.count).is_equal(0)
