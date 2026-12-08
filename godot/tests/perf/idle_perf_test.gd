extends GdUnitTestSuite
## Perf probe (Stage 3, 2b fix F2): 400 idling sleepers, every one inside
## the idle reach, stepped for 600 ticks. Budget 0.3 ms p95 per tick (5% of the 6 ms sim budget) on the
## throttled profile (see docs/performance.md).

const SLEEPERS := 400
const TICKS := 600
const BUDGET_P95_MS := 0.3


func test_idle_400_sleepers_within_budget() -> void:
	var grid: RoomGrid = TestDefs.open_grid(60, 40)
	var swarm := SwarmSim.new(TestDefs.enemy(), SLEEPERS, grid.size_pixels())
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k: int in SLEEPERS:
		var i: int = swarm.spawn(
			Vector2(rng.randf_range(64, 1856), rng.randf_range(64, 1216)),
			0,
			false,
		)
		swarm.idles[i] = 1
	var idle := IdleBehaviour.new(1)
	var times := PackedFloat32Array()
	for t: int in TICKS:
		var start: int = Time.get_ticks_usec()
		idle.step(swarm, grid, 1.0 / 60.0, Vector2(960, 640), 4000.0)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	times.sort()
	var p95: float = times[int(TICKS * 0.95)]
	print("PERF idle_400_sleepers tick_ms_p95=%.3f budget=%.1f" % [p95, BUDGET_P95_MS])
	assert_float(p95).is_less_equal(BUDGET_P95_MS)
