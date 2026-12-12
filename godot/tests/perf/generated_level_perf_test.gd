extends GdUnitTestSuite
## Perf probes (Stage 4): generating the biggest hulks (8x6 slots, 128x96
## tiles) on the throttled profile, and the raid probe's load (300 awake
## mixed enemies, player strafing and firing) on such a level, where the
## gore canvas, grid caches and floor layers are largest. Flow fields stay
## bounded to 60x40 tiles, so the swarm cost should not grow with level size.
## Run windowed through tools/throttle.ps1 (see docs/performance.md).

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const GENERATIONS := 20
const BUDGET_GEN_P95_MS := 100.0
const ENEMIES := 300
const WARMUP_TICKS := 240
const MEASURE_FRAMES := 600
const BUDGET_SIM_P95_MS := 6.0
const BUDGET_CPU_P95_MS := 8.0

var _level: RaidLevel


func _big_hulk(seed_value: int) -> HulkDef:
	return HulkDef.make(
		"Probe",
		PackedStringArray(["industrial", "science", "flesh"]),
		Vector2i(8, 6),
		DifficultyDef.of_danger(30),
		seed_value,
	)


func test_generation_of_the_biggest_hulks_within_budget() -> void:
	var content: LevelContent = GameData.level_content()
	var times := PackedFloat32Array()
	for k: int in GENERATIONS:
		var start: int = Time.get_ticks_usec()
		LevelGenerator.generate(content, _big_hulk(500 + k))
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	var p95: float = _percentile(times, 0.95)
	print(
		"PERF level_generation size=8x6 avg_ms=%.1f p95_ms=%.1f budget=%.0f"
		% [_mean(times), p95, BUDGET_GEN_P95_MS]
	)
	assert_float(p95).is_less_equal(BUDGET_GEN_P95_MS)


func test_raid_on_the_biggest_generated_level_within_frame_budget() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_make_game())
	await _warm_up(runner)
	_level.profiler.enabled = true
	var sim_ms := PackedFloat32Array()
	var cpu_ms := PackedFloat32Array()
	var enemies: int = 0
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		await get_tree().process_frame
		sim_ms.append(_level.frame_sim_usec / 1000.0)
		cpu_ms.append((_level.frame_sim_usec + _level.view_usec) / 1000.0)
		enemies += _level.swarm.count
	_release_inputs()
	print(
		"PERF generated_level_300_mixed machine=%s level=%dx%d"
		% [SectionProfiler.machine(), _level.grid.width, _level.grid.height]
	)
	for line: String in _level.profiler.report_lines():
		print(line)
	var sim_p95: float = _percentile(sim_ms, 0.95)
	var cpu_p95: float = _percentile(cpu_ms, 0.95)
	print(
		"PERF generated_level_300_mixed enemies_avg=%d sim_ms_p95=%.2f budget=%.1f game_cpu_ms_p95=%.2f budget=%.1f"
		% [enemies / MEASURE_FRAMES, sim_p95, BUDGET_SIM_P95_MS, cpu_p95, BUDGET_CPU_P95_MS]
	)
	assert_int(enemies / MEASURE_FRAMES).is_greater_equal(ENEMIES - 40)
	assert_float(sim_p95).is_less_equal(BUDGET_SIM_P95_MS)
	assert_float(cpu_p95).is_less_equal(BUDGET_CPU_P95_MS)


func _make_game() -> Node:
	Session.reset()
	Session.hulk = _big_hulk(777)
	var game: Node = auto_free(MAIN.instantiate())
	game.raid_scene = null
	_level = LEVEL.instantiate()
	_level.generated = true
	_level.place_sleepers = false
	_level.debug_population = ENEMIES
	_level.invulnerable = true
	_level.write_run_log = false
	game.ready.connect(
		func() -> void:
			game.get_node("GameScreen").show_content(_level),
	)
	return game


func _warm_up(runner: GdUnitSceneRunner) -> void:
	await get_tree().physics_frame
	_level.run.oxygen.seconds_left = 9999.0
	for i: int in WARMUP_TICKS:
		await get_tree().physics_frame
	var screen: Vector2 = _level.player.get_global_transform_with_canvas().origin
	_level.player._mouse_screen = screen + Vector2(120, 0)
	Input.action_press("fire")
	await runner.simulate_frames(2)


func _steer(frame: int) -> void:
	var moves: Array[String] = ["move_right", "move_down", "move_left", "move_up"]
	for action: String in moves:
		Input.action_release(action)
	Input.action_press(moves[floori(frame / 60.0) % moves.size()])


func _release_inputs() -> void:
	for action: String in ["fire", "move_right", "move_down", "move_left", "move_up"]:
		Input.action_release(action)
	Session.reset()


static func _mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(values.size(), 1)


static func _percentile(values: PackedFloat32Array, p: float) -> float:
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(int(p * sorted.size()), 0, sorted.size() - 1)]
