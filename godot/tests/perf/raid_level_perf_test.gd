extends GdUnitTestSuite
## Perf probe (Stage 2a exit): 300 awake mixed enemies (swarmers, spitters,
## drifters, a few brutes) in the test level with both flow fields, the
## spitters' shots, bulkheads, gore and the HUD running, player strafing and
## firing nonstop in the hall so kills, gore and respawns are included. Run
## windowed through tools/throttle.ps1. Same budgets as the Stage 1 swarm
## probe (see docs/performance.md).

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ENEMIES := 300
const HALL_CELL := Vector2i(28, 26)
const WARMUP_TICKS := 240
const HORDE_WARMUP_TICKS := 900
const MEASURE_FRAMES := 600
const BUDGET_SIM_P95_MS := 6.0
const BUDGET_CPU_P95_MS := 8.0

var _level: RaidLevel


func test_raid_level_300_mixed_enemies_within_frame_budget() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_make_game(ENEMIES))
	await _warm_up(runner)
	await _measure("raid_level_300_mixed")


## Draft 41: the worst crowd there is. A Good Luck! hulk with a life pod set
## off: the horde at its awake cap, a quarter of it tough kinds, elites in it.
func test_raid_level_good_luck_horde_within_frame_budget() -> void:
	var game: Node = _make_game(0)
	for def: DifficultyDef in Session.level_content().difficulties:
		if def.id == "good_luck":
			_level.difficulty_override = def
	var runner: GdUnitSceneRunner = scene_runner(game)
	await get_tree().physics_frame
	_level.run.threat.value = 100.0
	_level.run.start_pod(0)
	await _warm_up(runner, HORDE_WARMUP_TICKS)
	await _measure("raid_level_good_luck_horde")


func _measure(probe: String) -> void:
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
	print("PERF %s machine=%s" % [probe, SectionProfiler.machine()])
	for line: String in _level.profiler.report_lines():
		print(line)
	var sim_p95: float = _percentile(sim_ms, 0.95)
	var cpu_p95: float = _percentile(cpu_ms, 0.95)
	print(
		"PERF %s enemies_avg=%d sim_ms_avg=%.2f sim_ms_p95=%.2f budget=%.1f"
		% [probe, enemies / MEASURE_FRAMES, _mean(sim_ms), sim_p95, BUDGET_SIM_P95_MS]
	)
	print(
		"PERF %s game_cpu_ms_avg=%.2f game_cpu_ms_p95=%.2f budget=%.1f"
		% [probe, _mean(cpu_ms), cpu_p95, BUDGET_CPU_P95_MS]
	)
	assert_int(enemies / MEASURE_FRAMES).is_greater_equal(ENEMIES - 40)
	assert_float(sim_p95).is_less_equal(BUDGET_SIM_P95_MS)
	assert_float(cpu_p95).is_less_equal(BUDGET_CPU_P95_MS)


func _make_game(population: int) -> Node:
	var game: Node = auto_free(MAIN.instantiate())
	game.raid_scene = null
	_level = LEVEL.instantiate()
	_level.place_sleepers = false
	_level.debug_population = population
	_level.invulnerable = true
	_level.write_run_log = false
	game.ready.connect(
		func() -> void:
			game.get_node("GameScreen").show_content(_level),
	)
	return game


func _warm_up(runner: GdUnitSceneRunner, ticks: int = WARMUP_TICKS) -> void:
	await get_tree().physics_frame
	_level.player.position = RoomGrid.cell_center(HALL_CELL)
	_level.run.oxygen.seconds_left = 9999.0
	for i: int in ticks:
		await get_tree().physics_frame
	var screen: Vector2 = _level.player.get_global_transform_with_canvas().origin
	_level.player._mouse_screen = screen + Vector2(120, 0)
	Input.action_press("fire")
	await runner.simulate_frames(2)


func _steer(frame: int) -> void:
	var moves: Array[String] = ["move_right", "move_down", "move_left", "move_up"]
	for action: String in moves:
		Input.action_release(action)
	Input.action_press(moves[(frame / 60) % moves.size()])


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
