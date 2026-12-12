extends GdUnitTestSuite
## Entry perf probes (Stage 6, CLAUDE.md bullet budget). Run windowed through
## tools/throttle.ps1 like the raid probes.
## entry_bullets (the spike): the bullet pool held full (bullet_cap enemy
## bullets, refilled every frame by ring volleys), the ship weaving and
## firing the spread, foes on screen; the sim step and the view sync timed.
## entry_peak: the real entry at danger 100 through its densest stretch
## (the brood-mother; earlier waves arrive at once, so it is harsher than
## play), ship weaving and firing; the entry's game CPU per frame timed.
## Budgets as the raid's: sim 6 ms, game CPU 8 ms at p95 (whole frame);
## the bullets alone (step plus their MultiMesh sync) 2 ms.

const MAIN := preload("res://scenes/main/main.tscn")
const ENTRY := preload("res://scenes/entry/entry_level.tscn")
const WARMUP_TICKS := 60
const MEASURE_FRAMES := 600
const BUDGET_SIM_P95_MS := 6.0
const BUDGET_CPU_P95_MS := 8.0
const BUDGET_BULLETS_P95_MS := 2.0
const PEAK_FROM := 11.0 ## Seconds into the shmup: the brood-mother's wave.

var _entry: EntryLevel


func after_test() -> void:
	for action: String in ["entry_spread", "move_left", "move_right"]:
		Input.action_release(action)


func test_entry_bullets_full_pool_within_budget() -> void:
	await _make(0)
	_entry.set_physics_process(false)
	_entry.sequence.phase = EntrySequence.Phase.SHMUP
	var run: EntryRun = _entry.run
	var ring := EntryFoeDef.new()
	ring.pattern = "ring"
	ring.bullets = 24
	ring.bullet_speed = 90.0
	var sim_ms := PackedFloat32Array()
	var bullets_ms := PackedFloat32Array()
	var counts: int = 0
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		while run.bullets.count < run.bullets.capacity:
			var origin := Vector2(randf_range(20, 385), randf_range(20, 300))
			if BulletPatterns.fire(run.bullets, ring, origin, run.ship.position, frame * 0.1) == 0:
				break
		run.ship.pulses = 99
		var start: int = Time.get_ticks_usec()
		run.step(1.0 / 60.0, Vector2.ZERO, true, false)
		var sim: int = Time.get_ticks_usec() - start
		var sync_start: int = Time.get_ticks_usec()
		_entry.view().sync(1.0 / 60.0)
		var sync: int = Time.get_ticks_usec() - sync_start
		sim_ms.append(sim / 1000.0)
		bullets_ms.append((sim + sync) / 1000.0)
		counts += run.bullets.count
		await get_tree().process_frame
	var p95: float = _percentile(bullets_ms, 0.95)
	print(
		"PERF entry_bullets bullets_avg=%d step_ms_p95=%.2f step_plus_sync_ms_avg=%.2f p95=%.2f budget=%.1f machine=%s"
		% [
			counts / MEASURE_FRAMES,
			_percentile(sim_ms, 0.95),
			_mean(bullets_ms),
			p95,
			BUDGET_BULLETS_P95_MS,
			SectionProfiler.machine(),
		]
	)
	assert_int(counts / MEASURE_FRAMES).is_greater(GameData.entry().bullet_cap / 2)
	assert_float(p95).is_less_equal(BUDGET_BULLETS_P95_MS)


func test_entry_peak_at_danger_100_within_frame_budget() -> void:
	await _make(100)
	_entry.sequence.phase = EntrySequence.Phase.SHMUP
	_entry.run.clock = PEAK_FROM
	_entry.run.ship.pulses = 99
	Input.action_press("entry_spread")
	for i: int in WARMUP_TICKS:
		await get_tree().physics_frame
	var cpu_ms := PackedFloat32Array()
	var most: int = 0
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		_entry.run.ship.pulses = 99
		await get_tree().process_frame
		cpu_ms.append(_entry.frame_usec / 1000.0)
		most = maxi(most, _entry.run.bullets.count)
	var p95: float = _percentile(cpu_ms, 0.95)
	print(
		"PERF entry_peak danger=100 bullets_max=%d frame_ms_avg=%.2f frame_ms_p95=%.2f budget=%.1f machine=%s"
		% [most, _mean(cpu_ms), p95, BUDGET_CPU_P95_MS, SectionProfiler.machine()]
	)
	assert_int(most).is_greater(0)
	assert_float(p95).is_less_equal(BUDGET_CPU_P95_MS)


## The entry in the real 960x540 game screen, at `danger`.
func _make(danger: int) -> void:
	var game: Node = auto_free(MAIN.instantiate())
	game.raid_scene = null
	var hulk := HulkDef.new()
	hulk.difficulty = DifficultyDef.of_danger(danger)
	hulk.level_seed = 5
	_entry = ENTRY.instantiate()
	_entry.hulk = hulk
	game.ready.connect(
		func() -> void:
			game.get_node("GameScreen").show_content(_entry),
	)
	scene_runner(game)
	await get_tree().physics_frame
	_entry.def.shmup_seconds = 9999.0


func _steer(frame: int) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	Input.action_press("move_left" if (frame / 45) % 2 == 0 else "move_right")


static func _mean(values: PackedFloat32Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / maxf(values.size(), 1)


static func _percentile(values: PackedFloat32Array, p: float) -> float:
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(int(p * sorted.size()), 0, sorted.size() - 1)]
