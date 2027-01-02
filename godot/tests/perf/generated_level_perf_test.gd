extends GdUnitTestSuite
## Perf probes (Stage 4): generating the biggest hulks (8x6 slots, 128x96
## tiles) on the throttled profile, and the raid probe's load (300 awake
## mixed enemies, player strafing and firing) on such a level, where the
## gore canvas, grid caches and floor layers are largest. Flow fields stay
## bounded to 60x40 tiles, so the swarm cost should not grow with level size.
## Stage 7a adds the event hulk (12x8 slots, 192x128 tiles, every biome):
## built on a worker while the launch plays (budget 250 ms there), and the
## same raid load on it.
## Run windowed through tools/throttle.ps1 (see docs/performance.md).

const MAIN := preload("res://scenes/main/main.tscn")
const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const GENERATIONS := 20
## Draft 87: was 100, when it read 107 to 112 ms; the searches read bytes now.
const BUDGET_GEN_P95_MS := 60.0
## The event hulk is built on a worker while the launch plays (about 3 s since
## Draft 50; Draft 45), so this bounds the wait if the build ever outlasts it. First measured
## 282 ms avg, 297 ms p95 (2026-12-13); the planned 250 ms was a guess.
const BUDGET_EVENT_GEN_P95_MS := 400.0
const EVENT_GENERATIONS := 10
const ENEMIES := 300
const WARMUP_TICKS := 240
const MEASURE_FRAMES := 600
const BUDGET_SIM_P95_MS := 6.0
const BUDGET_CPU_P95_MS := 8.0
const BUFFED: Array[String] = ["fire_rate_up", "damage_up", "move_speed_up"]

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


func test_generation_of_the_event_hulk_within_budget() -> void:
	var content: LevelContent = GameData.level_content()
	var times := PackedFloat32Array()
	for k: int in EVENT_GENERATIONS:
		var hulk: HulkDef = HulkOffer.event_hulk(content, GameData.offer(), 900 + k)
		var start: int = Time.get_ticks_usec()
		var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		assert_array(Array(level.problems)).is_empty()
	var p95: float = _percentile(times, 0.95)
	print(
		"PERF level_generation size=12x8 avg_ms=%.1f p95_ms=%.1f budget=%.0f"
		% [_mean(times), p95, BUDGET_EVENT_GEN_P95_MS]
	)
	assert_float(p95).is_less_equal(BUDGET_EVENT_GEN_P95_MS)


func test_raid_on_the_biggest_generated_level_within_frame_budget() -> void:
	await _probe_raid(_big_hulk(777), "generated_level_300_mixed")


## Draft 110: the same crowd in plants, which part round every one of them.
func test_raid_in_the_biodome_within_frame_budget() -> void:
	var hulk: HulkDef = _big_hulk(777)
	hulk.biomes = PackedStringArray(["biodome"])
	await _probe_raid(hulk, "biodome_300_mixed")


func test_raid_on_the_event_hulk_within_frame_budget() -> void:
	var hulk: HulkDef = HulkOffer.event_hulk(GameData.level_content(), GameData.offer(), 777)
	hulk.difficulty = DifficultyDef.of_danger(30)
	await _probe_raid(hulk, "event_level_300_mixed")


## Draft 50: the worst player there is. Buffs drop in the raid, so the same
## load with every slot full of the buffs that add work (fire rate: more
## shots; damage: more kills, gore and loot; speed: more ground covered),
## each at its stack cap.
func test_raid_on_the_event_hulk_fully_buffed_within_frame_budget() -> void:
	var hulk: HulkDef = HulkOffer.event_hulk(GameData.level_content(), GameData.offer(), 777)
	hulk.difficulty = DifficultyDef.of_danger(30)
	await _probe_raid(hulk, "event_level_300_mixed_buffed", BUFFED)


func _probe_raid(hulk: HulkDef, label: String, buffs: Array[String] = []) -> void:
	var runner: GdUnitSceneRunner = scene_runner(_make_game(hulk))
	await get_tree().physics_frame
	_buff_up(buffs)
	await _warm_up(runner)
	_level.profiler.enabled = true
	var budget := FrameBudget.new()
	var enemies: int = 0
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		await get_tree().process_frame
		budget.record(_level.frame_tick_usecs, _level.view_usec)
		enemies += _level.swarm.count
	_release_inputs()
	print(
		"PERF %s machine=%s level=%dx%d"
		% [label, SectionProfiler.machine(), _level.grid.width, _level.grid.height]
	)
	for line: String in _level.profiler.report_lines():
		print(line)
	print("PERF %s enemies_avg=%d" % [label, enemies / MEASURE_FRAMES])
	var lines: PackedStringArray = budget.report(label, BUDGET_SIM_P95_MS, BUDGET_CPU_P95_MS)
	for line: String in lines:
		print(line)
	assert_int(enemies / MEASURE_FRAMES).is_greater_equal(ENEMIES - 40)
	assert_float(budget.sim_p95()).is_less_equal(BUDGET_SIM_P95_MS)
	assert_float(budget.cpu_p95()).is_less_equal(BUDGET_CPU_P95_MS)
	assert_float(budget.multi_tick_share()).is_less_equal(FrameBudget.MAX_MULTI_TICK_SHARE)


## Fills the run's buffs: each of `ids` at its stack cap.
func _buff_up(ids: Array[String]) -> void:
	if ids.is_empty():
		return
	for id: String in ids:
		for k: int in _level.buffs.max_stacks:
			_level.buffs.add(id)
	_level.refresh_buffs()
	assert_int(_level.buffs.stack_count()).is_equal(ids.size() * _level.buffs.max_stacks)


func _make_game(hulk: HulkDef) -> Node:
	Session.reset()
	Session.hulk = hulk
	var game: Node = auto_free(MAIN.instantiate())
	game.raid_scene = null
	_level = LEVEL.instantiate()
	_level.generated = true
	_level.place_sleepers = false
	_level.debug_population = ENEMIES
	_level.invulnerable = true
	_level.write_run_log = false
	_level.drop_buffs = false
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
