extends GdUnitTestSuite
## Perf probe (Draft 58): a modded pair fired nonstop into 300 packed enemies,
## throwing splinters and setting them alight. The swarm step is included;
## drawing is not.

const ENEMIES := 300
const TICKS := 600
const BUDGET_P95_MS := 6.0


func test_modded_pair_in_a_crowd_within_the_sim_budget() -> void:
	var grid: RoomGrid = TestDefs.open_grid(30, 17)
	var swarm := SwarmSim.new(GameData.enemy("swarmer"), ENEMIES, grid.size_pixels())
	var field := FlowField.new(grid)
	var player := Vector2(290, 270)
	field.build(RoomGrid.world_to_cell(player))
	var shots := ProjectileSim.new(1024)
	var gun: WeaponDef = _gun()
	var rng := RandomNumberGenerator.new()
	rng.seed = 58
	var times := PackedFloat32Array()
	var kills: int = 0
	var most_burning: int = 0
	for tick: int in TICKS:
		while swarm.count < ENEMIES:
			swarm.spawn(Vector2(rng.randf_range(300, 900), rng.randf_range(60, 480)))
		var start: int = Time.get_ticks_usec()
		if tick % 2 == 0:
			var aim: Vector2 = Vector2.RIGHT.rotated(rng.randf_range(-0.5, 0.5))
			shots.fire(player, aim, gun, 0)
		swarm.step(1.0 / 60.0, grid, field, player, 9.0)
		swarm.status.step(1.0 / 60.0, swarm, grid)
		shots.step(1.0 / 60.0, grid, swarm)
		shots.clear_hits()
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		kills += swarm.deaths.size()
		var burning: int = 0
		for i: int in swarm.count:
			burning += 1 if swarm.status.burn[i] > 0.0 else 0
		most_burning = maxi(most_burning, burning)
		swarm.deaths.clear()
		swarm.death_directions.clear()
		swarm.death_types.clear()
		swarm.death_sources.clear()
	times.sort()
	var p95: float = times[int(times.size() * 0.95)]
	print(
		"PERF modded_pair ms_p95=%.2f ms_max=%.2f kills=%d burning=%d"
		% [p95, times[-1], kills, most_burning]
	)
	# A probe that hits nothing measures nothing.
	assert_int(kills).is_greater(100)
	assert_int(most_burning).is_greater(0)
	assert_float(p95).is_less_equal(BUDGET_P95_MS)


## Draft 76: a whole fire build in a packed crowd, where everything that dies
## explodes and passes its fire on. Fails if the caps stop holding.
func test_fire_build_in_a_crowd_within_the_sim_budget() -> void:
	var grid: RoomGrid = TestDefs.open_grid(30, 17)
	var swarm := SwarmSim.new(GameData.enemy("swarmer"), ENEMIES, grid.size_pixels())
	var field := FlowField.new(grid)
	var player := Vector2(290, 270)
	field.build(RoomGrid.world_to_cell(player))
	var rig := GunRig.new(ProjectileSim.new(1024), 1)
	var state := PlayerState.new(GameData.player())
	var effects: GearEffects = _fire_build(swarm)
	var gun: WeaponDef = GameData.weapon("smg")
	var rng := RandomNumberGenerator.new()
	rng.seed = 76
	var times := PackedFloat32Array()
	var kills: int = 0
	var blasts: int = 0
	for tick: int in TICKS:
		while swarm.count < ENEMIES:
			swarm.spawn(Vector2(rng.randf_range(300, 900), rng.randf_range(60, 480)))
		var start: int = Time.get_ticks_usec()
		if tick % 3 == 0:
			rig.shots.fire(player, Vector2.RIGHT.rotated(rng.randf_range(-0.5, 0.5)), gun, 0)
		swarm.step(1.0 / 60.0, grid, field, player, 9.0)
		swarm.status.step(1.0 / 60.0, swarm, grid)
		rig.shots.step(1.0 / 60.0, grid, swarm)
		rig.step(1.0 / 60.0, grid, swarm)
		effects.step(1.0 / 60.0, rig, swarm, player, state)
		blasts += _apply_blasts(rig.shots, swarm)
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		kills += swarm.deaths.size()
		swarm.clear_deaths()
		effects.clear_cues()
		rig.clear_cues()
	times.sort()
	var p95: float = times[int(times.size() * 0.95)]
	print(
		"PERF fire_build ms_p95=%.2f ms_max=%.2f kills=%d blasts=%d"
		% [p95, times[-1], kills, blasts]
	)
	assert_int(kills).is_greater(100)
	assert_int(blasts).is_greater(50)
	assert_float(p95).is_less_equal(BUDGET_P95_MS)


## Four of each fire line at the top grade, the most that count.
func _fire_build(swarm: SwarmSim) -> GearEffects:
	var worn := GearStats.new()
	for stat: String in ["light", "hot", "spread", "pop"]:
		worn.add(stat, GameData.catalog().gear.buff_amount(stat, Rarity.EPIC) * 4.0)
	var effects := GearEffects.new(RaidGear.new(worn, GearRules.new()))
	effects.put_on(MeleeAttack.new(TestDefs.melee()), swarm.status)
	return effects


func _apply_blasts(shots: ProjectileSim, swarm: SwarmSim) -> int:
	var made: int = shots.blasts.size()
	for k: int in made:
		Blasts.explode_at(
			swarm,
			shots.blasts[k],
			shots.blast_radii[k],
			shots.blast_enemy_damage[k],
			0.0,
			Vector2.ZERO,
			0.0,
			shots.blast_guns[k],
		)
	shots.clear_hits()
	return made


func _gun() -> WeaponDef:
	var catalog: ItemCatalog = GameData.catalog()
	var mods: Array[ModDef] = [catalog.mod("scorcher"), catalog.mod("splitter")]
	return WeaponMods.apply(GameData.weapon("smg"), mods)
