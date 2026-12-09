extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const PLAYER_RADIUS := 9.0

var _grid: RoomGrid
var _swarm: SwarmSim
var _lasso: LassoBehaviour


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_swarm = SwarmSim.new(
		TestDefs.enemy(
			{
				"behaviour": "lasso",
				"attack_range": 200.0,
				"shot_speed": 600.0,
				"fire_interval": 2.0,
				"lasso_pull": 120.0,
				"lasso_break_damage": 25.0,
				"max_health": 100.0,
			}
		),
		4,
		_grid.size_pixels(),
	)
	_lasso = LassoBehaviour.new()


## Steps the lasso n ticks; returns the summed pull, moving the player by it.
func _run(player: Vector2, ticks: int, dashing: bool = false) -> Vector2:
	var at: Vector2 = player
	for k: int in ticks:
		at += _lasso.step(_swarm, _grid, TICK, at, PLAYER_RADIUS, dashing)
	return at - player


func test_lasso_in_range_with_sight_throws_at_once() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 1)
	assert_int(_lasso.throws.size()).is_equal(1)
	assert_int(_lasso.tendril_owners.size()).is_equal(1)


func test_lasso_out_of_range_does_not_throw() -> void:
	_swarm.spawn(Vector2(100, 192))
	_run(Vector2(500, 192), 10)
	assert_int(_lasso.throws.size()).is_equal(0)


func test_lasso_behind_a_wall_does_not_throw() -> void:
	var rows := PackedStringArray()
	for y: int in 12:
		var row: String = ""
		for x: int in 40:
			row += "#" if x == 0 or y == 0 or x == 39 or y == 11 or x == 9 else "."
		rows.append(row)
	_grid = RoomGrid.from_rows(rows)
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(380, 192), 10)
	assert_int(_lasso.throws.size()).is_equal(0)


func test_lasso_tendril_reaching_player_grabs() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	assert_bool(_lasso.is_holding()).is_true()
	assert_int(_lasso.grabs.size()).is_equal(1)


func test_lasso_holding_pulls_player_toward_it() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	var moved: Vector2 = _run(Vector2(350, 192), 30)
	assert_float(moved.x).is_less(-40.0)


func test_lasso_pull_stops_short_of_the_lasso() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	var moved: Vector2 = _run(Vector2(350, 192), 400)
	assert_float(350.0 + moved.x - 200.0).is_greater_equal(
		8.0 + PLAYER_RADIUS + LassoBehaviour.STOP_GAP - 0.5
	)


func test_lasso_dash_dodges_tendril() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20, true)
	assert_bool(_lasso.is_holding()).is_false()


func test_lasso_dash_breaks_grab() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	_run(Vector2(340, 192), 1, true)
	assert_bool(_lasso.is_holding()).is_false()
	assert_int(_lasso.breaks.size()).is_equal(1)


func test_lasso_damage_at_break_threshold_breaks_grab() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	_swarm.damage(0, 25.0)
	_run(Vector2(340, 192), 1)
	assert_bool(_lasso.is_holding()).is_false()


func test_lasso_damage_below_break_threshold_keeps_grab() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	_swarm.damage(0, 24.0)
	_run(Vector2(340, 192), 1)
	assert_bool(_lasso.is_holding()).is_true()


func test_lasso_death_breaks_grab() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	_swarm.count = 0
	_run(Vector2(340, 192), 1)
	assert_bool(_lasso.is_holding()).is_false()


func test_lasso_second_lasso_cannot_grab_while_held() -> void:
	_swarm.spawn(Vector2(200, 192))
	_swarm.spawn(Vector2(200, 260))
	_run(Vector2(350, 192), 60)
	assert_int(_lasso.grabs.size()).is_equal(1)


func test_lasso_after_break_waits_for_cooldown() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 20)
	_run(Vector2(340, 192), 1, true)
	_lasso.clear_events()
	_run(Vector2(340, 192), 60)
	assert_int(_lasso.throws.size()).is_equal(0)
	_run(Vector2(340, 192), 70)
	assert_int(_lasso.throws.size()).is_equal(1)


func test_lasso_tendril_into_wall_is_dropped_and_rests() -> void:
	_swarm.spawn(Vector2(200, 192))
	_run(Vector2(350, 192), 1)
	_lasso.tendril_tips[0] = Vector2(5, 192)
	_run(Vector2(600, 192), 1)
	assert_int(_lasso.tendril_owners.size()).is_equal(0)
	assert_float(_swarm.ability_timer[0]).is_greater(1.9)
