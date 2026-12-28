extends GdUnitTestSuite
## Where the bullets of a pattern go (Draft 68).

const PLAYER := Vector2(960, 640)

var _grid: RoomGrid
var _def: PatternDef


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_def = GameData.patterns()


func _shots(rng_seed: int = 1) -> PatternShots:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return PatternShots.new(rng)


func test_pattern_shots_fan_first_volley_has_one_at_the_player() -> void:
	var sim := EnemyShotSim.new(64)
	var fan: ShotPattern = _def.pattern("fan")
	_shots().fan(fan, Vector2(760, 640), PLAYER, 0, sim)
	assert_int(sim.count).is_equal(fan.shots)
	assert_bool(_hits_standing_player(sim)).is_true()


func test_pattern_shots_fan_second_volley_leaves_the_middle_open() -> void:
	var sim := EnemyShotSim.new(64)
	_shots().fan(_def.pattern("fan"), Vector2(760, 640), PLAYER, 1, sim)
	assert_bool(_hits_standing_player(sim)).is_false()


func test_pattern_shots_ring_is_even() -> void:
	var sim := EnemyShotSim.new(64)
	var ring: ShotPattern = _def.pattern("death_ring")
	_shots().ring(ring, PLAYER, sim)
	assert_int(sim.count).is_equal(ring.shots)


func test_pattern_shots_wall_always_has_a_hole_in_reach() -> void:
	var wall: ShotPattern = _def.pattern("slow_wall")
	for rng_seed: int in 60:
		var from := PackedVector2Array([PLAYER + Vector2.from_angle(rng_seed) * 230.0])
		var line: PackedVector2Array = _shots(rng_seed).plan_wall(wall, from, PLAYER, _grid)
		assert_int(line.size()).is_greater(0)
		assert_float(_widest_gap(line)).is_greater_equal(wall.hole * 2.0)
		assert_float(_hole_distance(line)).is_less_equal(PatternShots.HOLE_FAR)


func test_pattern_shots_wall_too_narrow_is_not_planned() -> void:
	var corridor: RoomGrid = TestDefs.open_grid(60, 5)
	var player := Vector2(960, 80)
	var from := PackedVector2Array([Vector2(760, 80)])
	assert_int(_shots().plan_wall(_def.pattern("slow_wall"), from, player, corridor).size()).is_equal(
		0
	)


func _hits_standing_player(sim: EnemyShotSim) -> bool:
	for k: int in 240:
		if sim.step(1.0 / 60.0, _grid, PLAYER, 10.0) > 0.0:
			return true
	return false


func _widest_gap(line: PackedVector2Array) -> float:
	var spots: Array[float] = _along(line)
	var widest: float = 0.0
	for k: int in range(1, spots.size()):
		widest = maxf(widest, spots[k] - spots[k - 1])
	return widest


## How far the middle of the hole is from the player's own lane.
func _hole_distance(line: PackedVector2Array) -> float:
	var spots: Array[float] = _along(line)
	var best: float = INF
	for k: int in range(1, spots.size()):
		if spots[k] - spots[k - 1] >= 90.0:
			best = minf(best, absf((spots[k] + spots[k - 1]) * 0.5))
	return best


func _along(line: PackedVector2Array) -> Array[float]:
	var upright: bool = absf(line[0].x - line[line.size() - 1].x) < 1.0
	var spots: Array[float] = []
	for at: Vector2 in line:
		spots.append(at.y - PLAYER.y if upright else at.x - PLAYER.x)
	spots.sort()
	return spots
