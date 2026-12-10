extends GdUnitTestSuite
## Perf probe (Stage 3 exit): the raid level probe's 300 awake mixed enemies
## plus ground loot held at its cap (500 pieces) round the player's patrol,
## so the magnet is always pulling dozens of pieces and kills keep bursting
## more. Bit pixels (Draft 23) are held at their own cap round the player too,
## topped up by GRAIN_REFILL_PER_FRAME bouncing pixels a frame, and measured
## on their own budget. Same whole-frame budgets as the raid level probe (see
## docs/performance.md). Run windowed through tools/throttle.ps1.

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ENEMIES := 300
const HALL_CELL := Vector2i(28, 26)
const WARMUP_TICKS := 240
const MEASURE_FRAMES := 600
## The ground is filled to the cap before measuring, then topped up by this
## many bouncing pieces a frame: 120 a second, several times a heavy fight
## (20 kills a second at about 3 pieces each), so every frame also evicts.
const REFILL_PER_FRAME := 2
const SPREAD := 160.0
## 240 bit pixels a second, about four times a heavy fight (20 kills a
## second at 2-3 bits each) on top of the item refill.
const GRAIN_REFILL_PER_FRAME := 4
const ITEMS: Array[String] = [
	"bits",
	"scrap_plating",
	"servo_motor",
	"gyro_core",
	"ammo_box",
	"tissue_sample",
]
const BUDGET_SIM_P95_MS := 6.0
const BUDGET_CPU_P95_MS := 8.0
## Loot's own share (step plus view sync), separate from the noisy whole frame.
const BUDGET_LOOT_P95_MS := 0.8
## The bit pixels' share (their step plus view sync), on top of the loot's.
## Owner call 2026-12-10: 0.8 ms at four times a heavy fight (the plan's
## guess was 0.4); a real fight costs about a third of it.
const BUDGET_GRAINS_P95_MS := 0.8

var _level: RaidLevel
var _rng := RandomNumberGenerator.new()


func test_ground_loot_at_cap_with_300_enemies_within_frame_budget() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_make_game())
	await _warm_up(runner)
	_level.profiler.enabled = true
	var sim_ms := PackedFloat32Array()
	var cpu_ms := PackedFloat32Array()
	var loot_ms := PackedFloat32Array()
	var step_ms := PackedFloat32Array()
	var grain_ms := PackedFloat32Array()
	var pieces: int = 0
	var pixels: int = 0
	var layer: LootLayer = _level.get_node("Loot")
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		_refill()
		_refill_grains(GRAIN_REFILL_PER_FRAME, true)
		await get_tree().process_frame
		var grains_usec: int = _level.loot.ground.grain_usec + layer.grain_view_usec
		sim_ms.append(_level.frame_sim_usec / 1000.0)
		cpu_ms.append((_level.frame_sim_usec + _level.view_usec) / 1000.0)
		step_ms.append((_level.loot_sim_usec - _level.loot.ground.grain_usec) / 1000.0)
		loot_ms.append((_level.loot_sim_usec + _level.loot_view_usec - grains_usec) / 1000.0)
		grain_ms.append(grains_usec / 1000.0)
		pieces += _level.loot.ground.count
		pixels += _level.loot.ground.grains.count
	_release_inputs()
	print("PERF ground_loot_cap machine=%s" % SectionProfiler.machine())
	for line: String in _level.profiler.report_lines():
		print(line)
	var sim_p95: float = _percentile(sim_ms, 0.95)
	var cpu_p95: float = _percentile(cpu_ms, 0.95)
	print(
		"PERF ground_loot_cap pieces_avg=%d sim_ms_avg=%.2f sim_ms_p95=%.2f budget=%.1f"
		% [pieces / MEASURE_FRAMES, _mean(sim_ms), sim_p95, BUDGET_SIM_P95_MS]
	)
	print(
		"PERF ground_loot_cap game_cpu_ms_avg=%.2f game_cpu_ms_p95=%.2f budget=%.1f"
		% [_mean(cpu_ms), cpu_p95, BUDGET_CPU_P95_MS]
	)
	var loot_p95: float = _percentile(loot_ms, 0.95)
	print(
		"PERF ground_loot_cap loot_ms_avg=%.3f loot_ms_p95=%.3f (step_avg=%.3f) budget=%.1f"
		% [_mean(loot_ms), loot_p95, _mean(step_ms), BUDGET_LOOT_P95_MS]
	)
	var grain_p95: float = _percentile(grain_ms, 0.95)
	print(
		"PERF ground_loot_cap bit_pixels_avg=%d grains_ms_avg=%.3f grains_ms_p95=%.3f budget=%.1f"
		% [pixels / MEASURE_FRAMES, _mean(grain_ms), grain_p95, BUDGET_GRAINS_P95_MS]
	)
	assert_float(loot_p95).is_less_equal(BUDGET_LOOT_P95_MS)
	assert_float(grain_p95).is_less_equal(BUDGET_GRAINS_P95_MS)
	assert_int(pixels / MEASURE_FRAMES).is_greater_equal(_level.loot.rules.grain_cap - 100)
	assert_int(pieces / MEASURE_FRAMES).is_greater_equal(_level.loot.rules.ground_cap - 60)
	assert_float(sim_p95).is_less_equal(BUDGET_SIM_P95_MS)
	assert_float(cpu_p95).is_less_equal(BUDGET_CPU_P95_MS)


## Adds bit pixels scattered round the player.
func _refill_grains(amount: int, bounce: bool) -> void:
	var grains: BitGrains = _level.loot.ground.grains
	for k: int in amount:
		var offset := Vector2(_rng.randf_range(-SPREAD, SPREAD), _rng.randf_range(-SPREAD, SPREAD))
		var at: Vector2 = _level.player.position + offset
		if not _level.grid.blocks(RoomGrid.world_to_cell(at), true):
			grains.add(at, 1, bounce)


## Tops the ground back up towards the cap, scattered round the player.
func _refill(amount: int = REFILL_PER_FRAME, bounce: bool = true) -> void:
	var ground: GroundLoot = _level.loot.ground
	for k: int in amount:
		var offset := Vector2(_rng.randf_range(-SPREAD, SPREAD), _rng.randf_range(-SPREAD, SPREAD))
		var at: Vector2 = _level.player.position + offset
		if not _level.grid.blocks(RoomGrid.world_to_cell(at), true):
			ground.add_piece(at, ITEMS[_rng.randi() % ITEMS.size()], 1, bounce)


func _make_game() -> Node:
	var game: Node = auto_free(MAIN.instantiate())
	game.start_scene = null
	_level = LEVEL.instantiate()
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
	_level.player.position = RoomGrid.cell_center(HALL_CELL)
	_level.run.oxygen.seconds_left = 9999.0
	for i: int in WARMUP_TICKS:
		await get_tree().physics_frame
	var screen: Vector2 = _level.player.get_global_transform_with_canvas().origin
	_level.player._mouse_screen = screen + Vector2(120, 0)
	for k: int in 400:
		if _level.loot.ground.count >= _level.loot.ground.capacity:
			break
		_refill(REFILL_PER_FRAME * 10, false)
	for k: int in 400:
		if _level.loot.ground.grains.count >= _level.loot.ground.grains.capacity:
			break
		_refill_grains(GRAIN_REFILL_PER_FRAME * 10, false)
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
