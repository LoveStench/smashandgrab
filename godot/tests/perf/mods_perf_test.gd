extends GdUnitTestSuite
## Perf probe (Draft 58): a modded pair fired nonstop into 300 packed enemies,
## throwing splinters and setting everything alight. Simulation only.

const ENEMIES := 300
const TICKS := 600
const BUDGET_P95_MS := 6.0


func test_modded_pair_in_a_crowd_within_the_sim_budget() -> void:
	var grid: RoomGrid = TestDefs.open_grid(30, 17)
	var swarm := SwarmSim.new(GameData.enemy("swarmer"), ENEMIES, grid.size_pixels())
	var shots := ProjectileSim.new(1024)
	var gun: WeaponDef = _gun()
	var rng := RandomNumberGenerator.new()
	rng.seed = 58
	var times := PackedFloat32Array()
	for tick: int in TICKS:
		while swarm.count < ENEMIES:
			swarm.spawn(Vector2(rng.randf_range(300, 900), rng.randf_range(60, 480)))
		swarm.reindex()
		var start: int = Time.get_ticks_usec()
		if tick % 2 == 0:
			var aim: Vector2 = Vector2.RIGHT.rotated(rng.randf_range(-0.5, 0.5))
			shots.fire(Vector2(80, 270), aim, gun, 0)
		swarm.status.step(1.0 / 60.0, swarm, grid)
		shots.step(1.0 / 60.0, grid, swarm)
		shots.clear_hits()
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		swarm.deaths.clear()
		swarm.death_directions.clear()
		swarm.death_types.clear()
		swarm.death_sources.clear()
	times.sort()
	var p95: float = times[int(times.size() * 0.95)]
	print("PERF modded_pair ms_p95=%.2f ms_max=%.2f" % [p95, times[-1]])
	assert_float(p95).is_less_equal(BUDGET_P95_MS)


func _gun() -> WeaponDef:
	var catalog: ItemCatalog = GameData.catalog()
	var mods: Array[ModDef] = [catalog.mod("scorcher"), catalog.mod("splitter")]
	return WeaponMods.apply(GameData.weapon("smg"), mods)
