extends GdUnitTestSuite
## Perf probe: 300 swarm enemies on the shared flow field in the real game
## screen (960x540 viewport, upscaled), player strafing and firing nonstop so
## kills and respawns are included. Run windowed through tools/throttle.ps1.
## Budgets keep half of the 16.6 ms frame for the engine and slower CPUs:
## game CPU (simulation + view sync) p95 <= 8 ms, simulation alone <= 6 ms.
## See docs/performance.md.

const MAIN := preload("res://scenes/main/main.tscn")
const SANDBOX := preload("res://scenes/raid/raid_sandbox.tscn")
const ENEMIES := 300
const WARMUP_TICKS := 180
const MEASURE_FRAMES := 600
const BUDGET_SIM_P95_MS := 6.0
const BUDGET_CPU_P95_MS := 8.0

var _sandbox: RaidSandbox


func test_swarm_300_enemies_within_frame_budget() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_make_game())
	await _warm_up(runner)
	var sim_ms := PackedFloat32Array()
	var cpu_ms := PackedFloat32Array()
	var frame_ms := PackedFloat32Array()
	var enemies: int = 0
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		await get_tree().process_frame
		sim_ms.append(_sandbox.frame_sim_usec / 1000.0)
		cpu_ms.append((_sandbox.frame_sim_usec + _sandbox.view_usec) / 1000.0)
		frame_ms.append(get_process_delta_time() * 1000.0)
		enemies += _sandbox.swarm.count
	_release_inputs()
	print("PERF swarm_300 machine=%s" % SectionProfiler.machine())
	var sim_p95: float = _percentile(sim_ms, 0.95)
	var cpu_p95: float = _percentile(cpu_ms, 0.95)
	print(
		"PERF swarm_300 enemies_avg=%d sim_ms_avg=%.2f sim_ms_p95=%.2f budget=%.1f"
		% [enemies / MEASURE_FRAMES, _mean(sim_ms), sim_p95, BUDGET_SIM_P95_MS]
	)
	print(
		"PERF swarm_300 game_cpu_ms_avg=%.2f game_cpu_ms_p95=%.2f budget=%.1f"
		% [_mean(cpu_ms), cpu_p95, BUDGET_CPU_P95_MS]
	)
	print(
		"PERF swarm_300 frame_ms_avg=%.2f frame_ms_p95=%.2f (vsync-bound)"
		% [_mean(frame_ms), _percentile(frame_ms, 0.95)]
	)
	assert_int(enemies / MEASURE_FRAMES).is_greater_equal(ENEMIES - 30)
	assert_float(sim_p95).is_less_equal(BUDGET_SIM_P95_MS)
	assert_float(cpu_p95).is_less_equal(BUDGET_CPU_P95_MS)


func _make_game() -> Node:
	var game: Node = auto_free(MAIN.instantiate())
	game.start_scene = null
	_sandbox = SANDBOX.instantiate()
	_sandbox.target_population = ENEMIES
	_sandbox.invulnerable = true
	game.ready.connect(
		func() -> void:
			game.get_node("GameScreen").show_content(_sandbox),
	)
	return game


func _warm_up(runner: GdUnitSceneRunner) -> void:
	for i: int in WARMUP_TICKS:
		await get_tree().physics_frame
	var screen: Vector2 = _sandbox.player.get_global_transform_with_canvas().origin
	_sandbox.player._mouse_screen = screen + Vector2(120, 0)
	Input.action_press("fire")
	await runner.simulate_frames(2)


func _steer(frame: int) -> void:
	var moves: Array[String] = ["move_right", "move_down", "move_left", "move_up"]
	for action: String in moves:
		Input.action_release(action)
	Input.action_press(moves[(frame / 90) % moves.size()])


func _release_inputs() -> void:
	for action: String in ["fire", "move_right", "move_down", "move_left", "move_up"]:
		Input.action_release(action)


static func _mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(values.size(), 1)


static func _percentile(values: PackedFloat32Array, p: float) -> float:
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(int(p * sorted.size()), 0, sorted.size() - 1)]
