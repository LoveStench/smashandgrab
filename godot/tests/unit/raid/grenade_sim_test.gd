extends GdUnitTestSuite
## Frag grenades in flight: landing point, flight, fuse and one burst.

const TICK := 1.0 / 60.0
const FROM := Vector2(160, 160)

var _grid: RoomGrid
var _def: KitDef
var _sim: GrenadeSim


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_def = KitDef.new()
	_sim = GrenadeSim.new(_def)


func _run(seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		_sim.step(TICK)


func test_grenade_lands_at_the_cursor_within_range() -> void:
	var landing: Vector2 = GrenadeSim.landing_point(_grid, FROM, FROM + Vector2(100, 0), 224.0)
	assert_vector(landing).is_equal_approx(FROM + Vector2(100, 0), Vector2(0.01, 0.01))


func test_grenade_past_range_lands_at_the_range() -> void:
	var landing: Vector2 = GrenadeSim.landing_point(_grid, FROM, FROM + Vector2(600, 0), 224.0)
	assert_float(landing.distance_to(FROM)).is_equal_approx(224.0, 0.01)


func test_grenade_stops_before_a_wall() -> void:
	_grid.set_solid(Vector2i(8, 5), true)
	var landing: Vector2 = GrenadeSim.landing_point(_grid, FROM, FROM + Vector2(200, 0), 224.0)
	assert_float(landing.x).is_less(8 * RoomGrid.TILE)
	assert_float(landing.x).is_greater(8 * RoomGrid.TILE - GrenadeSim.TRACE_STEP - 0.01)


func test_grenade_flies_over_a_gap() -> void:
	_grid.set_gap(Vector2i(8, 5), true)
	var landing: Vector2 = GrenadeSim.landing_point(_grid, FROM, FROM + Vector2(200, 0), 224.0)
	assert_float(landing.x).is_equal_approx(FROM.x + 200.0, 0.01)


func test_grenade_at_own_feet_lands_there() -> void:
	assert_vector(GrenadeSim.landing_point(_grid, FROM, FROM, 224.0)).is_equal(FROM)


func test_grenade_reaches_landing_after_the_flight() -> void:
	_sim.throw(FROM, FROM + Vector2(100, 0), _grid)
	_run(_def.grenade_flight_seconds / 2.0)
	assert_float(_sim.positions[0].x).is_between(FROM.x + 30.0, FROM.x + 70.0)
	_run(_def.grenade_flight_seconds)
	assert_vector(_sim.positions[0]).is_equal_approx(FROM + Vector2(100, 0), Vector2(0.01, 0.01))


func test_grenade_bursts_once_after_the_fuse() -> void:
	_sim.throw(FROM, FROM + Vector2(100, 0), _grid)
	_run(_def.grenade_fuse_seconds - 0.05)
	assert_int(_sim.blasts.size()).is_equal(0)
	_run(0.1)
	assert_int(_sim.blasts.size()).is_equal(1)
	assert_int(_sim.count()).is_equal(0)
	_run(1.0)
	assert_int(_sim.blasts.size()).is_equal(1)


func test_grenade_burst_is_at_the_landing_point() -> void:
	_sim.throw(FROM, FROM + Vector2(100, 0), _grid)
	_run(_def.grenade_fuse_seconds + 0.05)
	assert_vector(_sim.blasts[0]).is_equal_approx(FROM + Vector2(100, 0), Vector2(0.01, 0.01))


func test_grenade_refused_when_too_many_in_the_air() -> void:
	for k: int in _def.grenade_max_in_air:
		assert_bool(_sim.throw(FROM, FROM + Vector2(50, 0), _grid)).is_true()
	assert_bool(_sim.throw(FROM, FROM + Vector2(50, 0), _grid)).is_false()
	assert_int(_sim.count()).is_equal(_def.grenade_max_in_air)


func test_grenade_height_peaks_mid_flight_and_lands_at_zero() -> void:
	_sim.throw(FROM, FROM + Vector2(100, 0), _grid)
	_run(_def.grenade_flight_seconds / 2.0)
	assert_float(_sim.height(0, 18.0)).is_greater(17.0)
	_run(_def.grenade_flight_seconds)
	assert_float(_sim.height(0, 18.0)).is_equal_approx(0.0, 0.001)


func test_grenade_view_fuse_blinks_faster_near_the_burst() -> void:
	var slow: int = 0
	var fast: int = 0
	var lit_slow: bool = GrenadeView.fuse_lit(0.0, 0.0)
	var lit_fast: bool = GrenadeView.fuse_lit(1.0, 0.0)
	for k: int in 100:
		var clock: float = k / 100.0
		if GrenadeView.fuse_lit(0.0, clock) != lit_slow:
			slow += 1
			lit_slow = not lit_slow
		if GrenadeView.fuse_lit(1.0, clock) != lit_fast:
			fast += 1
			lit_fast = not lit_fast
	assert_int(fast).is_greater(slow * 2)
