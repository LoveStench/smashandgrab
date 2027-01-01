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
const BUDGET_DRAW_P95_MS := 2.0

var _level: RaidLevel
var _gun_storm: bool = false
var _answer_nests: bool = false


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


## Draft 66: rank S on the hardest hulk before any pod, waves landing one on
## another (no breath and no wait), with every body moving like an animal.
## A pattern holds the next wave back (Draft 68), so the room is kept nearly
## full here and the waves land on top of that crowd.
func test_raid_level_waves_landing_within_frame_budget() -> void:
	var game: Node = _make_game(ENEMIES - 30)
	_level.difficulty_override = DifficultyDef.find(
		Session.level_content().difficulties,
		"good_luck",
	)
	var runner: GdUnitSceneRunner = scene_runner(game)
	await get_tree().physics_frame
	_level.waves.def.breath_seconds = 0.0
	_level.waves.def.least_fight_seconds = 0.0
	_level.waves.def.calm_share = 1.0
	_level.waves.def.wave_seconds = 30.0
	# Draft 68: a bullet pattern in the air nearly all the time.
	_level.troop.def.after_seconds = 0.0
	_level.troop.def.gather_seconds = 1.0
	_level.run.threat.value = 100.0
	_level.run.threat.lock()
	await _warm_up(runner, HORDE_WARMUP_TICKS)
	var landed: Array[int] = [0]
	var count_wave: Callable = func(id: StringName, _at: Vector2, _way: Vector2) -> void:
		landed[0] += 1 if id == &"wave_warning" else 0
	CueBus.cue.connect(count_wave)
	await _measure("raid_level_waves_landing")
	CueBus.cue.disconnect(count_wave)
	print("PERF raid_level_waves_landing waves=%d" % landed[0])
	# Draft 87: at rank S that is two shapes at once, with a captain.
	assert_object(_level.waves.shape).is_not_null()
	assert_int(landed[0]).is_greater_equal(1)


## Draft 59: the same horde after every Deepening: tougher creatures, elite
## brutes, the Scorpion hunting, and a nest answered every couple of seconds.
## While it hunts the horde comes at a quarter of its rate (ScorpionDef.horde_share),
## so the room is kept full here: it walking in on a crowd that was already there.
func test_raid_level_deepened_horde_within_frame_budget() -> void:
	var game: Node = _make_game(ENEMIES - 30)
	_level.difficulty_override = RitualRules.deepened(
		GameData.rituals(),
		DifficultyDef.find(GameData.level_content().difficulties, "good_luck"),
		GameData.rituals().max_level(),
	)
	var runner: GdUnitSceneRunner = scene_runner(game)
	await get_tree().physics_frame
	_level.run.threat.value = 100.0
	_level.scorpion.call_in()
	_level.run.start_pod(0)
	await _warm_up(runner, HORDE_WARMUP_TICKS)
	_answer_nests = true
	await _measure("raid_level_deepened_horde")
	_answer_nests = false


## Draft 53: the new guns' worst case. The minigun held down in a crowd that is
## burning and plagued, with full puddles, mines and turrets out and the arc
## gun, tethers and mortar going off on top.
func test_raid_level_new_guns_within_frame_budget() -> void:
	var runner: GdUnitSceneRunner = scene_runner(_make_game(ENEMIES))
	await _warm_up(runner)
	_level.player.armament.set_weapon(0, GameData.weapon("minigun"))
	_gun_storm = true
	await _measure("raid_level_new_guns")
	_gun_storm = false


## Draft 86: the four machines on screen among 300 awake enemies.
func test_raid_level_machines_within_frame_budget() -> void:
	var game: Node = _make_game(ENEMIES)
	_level.machine_override = [
		MachineSite.make(MachineDef.HAULER, Rect2i(HALL_CELL + Vector2i(-12, -5), Vector2i(24, 2))),
		MachineSite.make(MachineDef.FIRE_PIPE, Rect2i(HALL_CELL + Vector2i(-8, 4), Vector2i(4, 1))),
		MachineSite.make(MachineDef.ARC_COIL, Rect2i(HALL_CELL + Vector2i(6, 1), Vector2i(2, 2))),
		MachineSite.make(MachineDef.MAW, Rect2i(HALL_CELL + Vector2i(-6, -1), Vector2i(3, 3))),
	]
	var runner: GdUnitSceneRunner = scene_runner(game)
	await _warm_up(runner)
	await _measure("raid_level_machines")


## Performance pass, 2026-12-31: what the other probes leave out, every _draw() of the raid and its HUD,
## with a life pod set off (its plate, ring, arrow and vignette all on).
func test_raid_level_drawing_within_budget() -> void:
	var game: Node = _make_game(ENEMIES)
	var runner: GdUnitSceneRunner = scene_runner(game)
	await get_tree().physics_frame
	_level.run.threat.value = 100.0
	_level.run.start_pod(0)
	await _warm_up(runner)
	var clock := DrawClock.new(game)
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		await get_tree().process_frame
	clock.stop()
	_release_inputs()
	var p95: float = FrameBudget.percentile(clock.frame_ms, 0.95)
	print(
		"PERF raid_level_drawing draw_ms_avg=%.2f draw_ms_p95=%.2f budget=%.1f"
		% [FrameBudget.mean(clock.frame_ms), p95, BUDGET_DRAW_P95_MS]
	)
	print("PROF drawing %s" % ", ".join(clock.top(8)))
	assert_float(p95).is_less_equal(BUDGET_DRAW_P95_MS)


## Fires every special gun in turn from where the player stands.
func _storm(frame: int) -> void:
	var guns: Array[String] = [
		"arc_gun",
		"heartstring",
		"cluster_mortar",
		"tar_gun",
		"mine_layer",
		"drop_turret",
		"flamethrower",
		"plague_darts",
	]
	if frame % 6 != 0:
		return
	var gun: WeaponDef = GameData.weapon(guns[(frame / 6) % guns.size()])
	var dir: Vector2 = Vector2.from_angle(frame * 0.7)
	var from: Vector2 = _level.player.position
	if gun.mode == "shots":
		_level.projectiles.fire(from, dir, gun, gun.shot_style())
	else:
		_level.rig.fire(gun, from, dir, from + dir * 110.0, _level.grid, _level.swarm)


func _measure(probe: String) -> void:
	_level.profiler.enabled = true
	var budget := FrameBudget.new()
	var enemies: int = 0
	for frame: int in MEASURE_FRAMES:
		_steer(frame)
		if _gun_storm:
			_storm(frame)
		if _answer_nests and frame % 120 == 60:
			_level._wake_a_pack(_level.player.position)
		await get_tree().process_frame
		budget.record(_level.frame_tick_usecs, _level.view_usec)
		enemies += _level.swarm.count
	_release_inputs()
	print("PERF %s machine=%s" % [probe, SectionProfiler.machine()])
	for line: String in _level.profiler.report_lines():
		print(line)
	print("PERF %s enemies_avg=%d" % [probe, enemies / MEASURE_FRAMES])
	for line: String in budget.report(probe, BUDGET_SIM_P95_MS, BUDGET_CPU_P95_MS):
		print(line)
	assert_int(enemies / MEASURE_FRAMES).is_greater_equal(ENEMIES - 40)
	assert_float(budget.sim_p95()).is_less_equal(BUDGET_SIM_P95_MS)
	assert_float(budget.cpu_p95()).is_less_equal(BUDGET_CPU_P95_MS)
	assert_float(budget.multi_tick_share()).is_less_equal(FrameBudget.MAX_MULTI_TICK_SHARE)


func _make_game(population: int) -> Node:
	var game: Node = auto_free(MAIN.instantiate())
	game.raid_scene = null
	_level = LEVEL.instantiate()
	_level.place_sleepers = false
	_level.debug_population = population
	_level.invulnerable = true
	_level.write_run_log = false
	_level.drop_buffs = false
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
