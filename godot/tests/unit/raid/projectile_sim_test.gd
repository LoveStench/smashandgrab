extends GdUnitTestSuite

var _grid: RoomGrid
var _swarm: SwarmSim


func before_test() -> void:
	_grid = TestDefs.open_grid(20, 12)
	_swarm = SwarmSim.new(TestDefs.enemy(), 8, _grid.size_pixels())


func _run(sim: ProjectileSim, ticks: int) -> void:
	for i: int in ticks:
		sim.step(1.0 / 60.0, _grid, _swarm)


func test_fire_moves_projectile_along_direction() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(), 0)
	_run(sim, 6)
	assert_float(sim.positions[0].x).is_equal_approx(160.0, 0.01)


func test_fire_full_pool_returns_false() -> void:
	var sim := ProjectileSim.new(1)
	assert_bool(sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(), 0)).is_true()
	assert_bool(sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(), 0)).is_false()


func test_fire_zero_direction_returns_false() -> void:
	assert_bool(ProjectileSim.new(1).fire(Vector2(100, 100), Vector2.ZERO, TestDefs.weapon(), 0)).is_false()


func test_step_hits_enemy_damages_it_and_is_spent() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 7.0 }), 0)
	_run(sim, 10)
	assert_float(_swarm.health[0]).is_equal(13.0)
	assert_int(sim.count).is_equal(0)
	assert_int(sim.enemy_hits.size()).is_equal(1)


func test_step_only_first_enemy_in_line_is_hit() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.spawn(Vector2(180, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(), 0)
	_run(sim, 10)
	assert_float(_swarm.health[1]).is_equal(20.0)


func test_step_skips_enemies_already_dead() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.spawn(Vector2(200, 100))
	_swarm.reindex()
	_swarm.damage(0, 100.0)
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(), 0)
	_run(sim, 15)
	assert_float(_swarm.health[1]).is_equal(10.0)


func test_step_wall_stops_projectile_and_reports_it() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 100), Vector2.LEFT, TestDefs.weapon(), 0)
	_run(sim, 20)
	assert_int(sim.count).is_equal(0)
	assert_int(sim.wall_hits.size()).is_equal(1)


func test_step_projectile_expires_at_max_range() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 200), Vector2.RIGHT, TestDefs.weapon({ "max_range": 50.0 }), 0)
	_run(sim, 6)
	assert_int(sim.count).is_equal(0)
	assert_int(sim.wall_hits.size()).is_equal(0)


func test_step_hit_with_knockback_pushes_enemy_along_shot() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy({ "move_speed": 0.0 }), 8, _grid.size_pixels())
	var field := FlowField.new(_grid)
	field.build(Vector2i(1, 1))
	swarm.spawn(Vector2(160, 100))
	swarm.reindex()
	var sim := ProjectileSim.new(4)
	sim.fire(
		Vector2(100, 100),
		Vector2.RIGHT,
		TestDefs.weapon({ "damage": 1.0, "knockback": 200.0 }),
		0,
	)
	for i: int in 10:
		sim.step(1.0 / 60.0, _grid, swarm)
	TestDefs.run_swarm(swarm, _grid, field, Vector2(40, 40), 10)
	assert_float(swarm.positions[0].x).is_greater(165.0)


func test_step_hit_without_knockback_leaves_enemy_in_place() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy({ "move_speed": 0.0 }), 8, _grid.size_pixels())
	var field := FlowField.new(_grid)
	field.build(Vector2i(1, 1))
	swarm.spawn(Vector2(160, 100))
	swarm.reindex()
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 1.0 }), 0)
	for i: int in 10:
		sim.step(1.0 / 60.0, _grid, swarm)
	TestDefs.run_swarm(swarm, _grid, field, Vector2(40, 40), 10)
	assert_float(swarm.positions[0].x).is_equal_approx(160.0, 0.5)


func test_step_piercing_shot_hits_enemies_in_line() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.spawn(Vector2(220, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 5.0, "pierce": 1 }), 0)
	_run(sim, 20)
	assert_float(_swarm.health[0]).is_equal(15.0)
	assert_float(_swarm.health[1]).is_equal(15.0)


func test_step_piercing_shot_hits_each_enemy_once() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 5.0, "pierce": 3 }), 0)
	_run(sim, 20)
	assert_float(_swarm.health[0]).is_equal(15.0)


func test_step_piercing_shot_spent_after_last_pierce() -> void:
	var sim := ProjectileSim.new(4)
	for x: int in [160, 220, 280]:
		_swarm.spawn(Vector2(x, 100))
	_swarm.reindex()
	sim.fire(
		Vector2(100, 100),
		Vector2.RIGHT,
		TestDefs.weapon({ "damage": 5.0, "pierce": 1, "max_range": 500.0 }),
		0,
	)
	_run(sim, 30)
	assert_float(_swarm.health[2]).is_equal(20.0)
	assert_int(sim.count).is_equal(0)


func test_step_bigger_shot_radius_hits_enemy_off_line() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 112))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "shot_radius": 6.0 }), 0)
	_run(sim, 10)
	assert_float(_swarm.health[0]).is_less(20.0)


func test_step_small_shot_radius_misses_enemy_off_line() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 112))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "shot_radius": 2.0 }), 0)
	_run(sim, 10)
	assert_float(_swarm.health[0]).is_equal(20.0)


func test_step_piercing_shot_stops_in_armoured_enemy() -> void:
	var armoured: int = _swarm.add_type(TestDefs.enemy({ "id": "armoured", "stops_pierce": 1 }))
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100), armoured)
	_swarm.spawn(Vector2(220, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 5.0, "pierce": 3 }), 0)
	_run(sim, 20)
	assert_float(_swarm.health[0]).is_equal(15.0)
	assert_float(_swarm.health[1]).is_equal(20.0)
	assert_int(sim.count).is_equal(0)


func test_step_piercing_shot_passes_enemy_without_stops_pierce() -> void:
	var plain: int = _swarm.add_type(TestDefs.enemy({ "id": "plain", "stops_pierce": 0 }))
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100), plain)
	_swarm.spawn(Vector2(220, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 5.0, "pierce": 3 }), 0)
	_run(sim, 20)
	assert_float(_swarm.health[1]).is_equal(15.0)


func test_brute_data_stops_pierce() -> void:
	assert_int(GameData.enemy("brute").stops_pierce).is_equal(1)


func test_step_wall_hit_reports_damage_and_direction() -> void:
	var sim := ProjectileSim.new(4)
	var weapon: WeaponDef = TestDefs.weapon()
	sim.fire(Vector2(100, 100), Vector2.LEFT, weapon, 0)
	_run(sim, 20)
	assert_float(sim.wall_hit_damage[0]).is_equal(weapon.damage)
	assert_vector(sim.wall_hit_directions[0]).is_equal_approx(Vector2.LEFT, Vector2.ONE * 0.001)


func test_clear_hits_empties_every_report() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 100), Vector2.LEFT, TestDefs.weapon(), 0)
	_run(sim, 20)
	sim.clear_hits()
	assert_int(sim.wall_hits.size() + sim.wall_hit_damage.size()).is_equal(0)
	assert_int(sim.wall_hit_directions.size() + sim.enemy_hits.size()).is_equal(0)


func _rocket(extra: Dictionary = { }) -> WeaponDef:
	var fields: Dictionary = {
		"damage": 9.0,
		"blast_radius": 60.0,
		"blast_player_damage": 12.0,
		"blast_container_damage": 30.0,
	}
	fields.merge(extra, true)
	return TestDefs.weapon(fields)


func test_step_rocket_bursts_at_the_first_enemy_without_hitting_it() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, _rocket(), 2)
	_run(sim, 10)
	assert_int(sim.count).is_equal(0)
	assert_int(sim.blasts.size()).is_equal(1)
	assert_float(_swarm.health[0]).is_equal(20.0)
	assert_int(sim.enemy_hits.size()).is_equal(0)


func test_step_rocket_blast_reports_radius_and_damages() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, _rocket(), 2)
	_run(sim, 10)
	assert_array(
		[
			sim.blast_radii[0],
			sim.blast_enemy_damage[0],
			sim.blast_player_damage[0],
			sim.blast_container_damage[0],
		]
	).is_equal([60.0, 9.0, 12.0, 30.0])


func test_step_rocket_bursts_at_a_wall_instead_of_a_wall_hit() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 100), Vector2.LEFT, _rocket(), 2)
	_run(sim, 20)
	assert_int(sim.blasts.size()).is_equal(1)
	assert_int(sim.wall_hits.size()).is_equal(0)
	assert_bool(_grid.is_solid_at(sim.blasts[0])).is_false()


func test_step_rocket_bursts_at_the_end_of_its_range() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 200), Vector2.RIGHT, _rocket({ "max_range": 50.0 }), 2)
	_run(sim, 6)
	assert_int(sim.count).is_equal(0)
	assert_int(sim.blasts.size()).is_equal(1)


func test_step_ordinary_shot_never_reports_a_blast() -> void:
	var sim := ProjectileSim.new(4)
	_swarm.spawn(Vector2(160, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(), 0)
	sim.fire(Vector2(100, 200), Vector2.LEFT, TestDefs.weapon(), 0)
	_run(sim, 20)
	assert_int(sim.blasts.size()).is_equal(0)


func test_clear_hits_empties_the_blasts() -> void:
	var sim := ProjectileSim.new(4)
	sim.fire(Vector2(100, 100), Vector2.LEFT, _rocket(), 2)
	_run(sim, 20)
	sim.clear_hits()
	assert_int(sim.blasts.size() + sim.blast_radii.size() + sim.blast_enemy_damage.size()).is_equal(
		0
	)
	assert_int(sim.blast_player_damage.size() + sim.blast_container_damage.size()).is_equal(0)


## Stage 6: the damage buff scales every player shot.
func test_projectile_sim_damage_scale_raises_shot_damage() -> void:
	var sim := ProjectileSim.new(4)
	sim.damage_scale = 1.5
	_swarm.spawn(Vector2(160, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon({ "damage": 4.0 }), 0)
	_run(sim, 10)
	assert_float(_swarm.health[0]).is_equal(14.0)


## Stage 8: a kill knows the gun, for the quests (a family counts as one gun).
func test_projectile_sim_kill_is_put_down_to_the_gun() -> void:
	var sim := ProjectileSim.new(4)
	var gun: WeaponDef = TestDefs.weapon({ "id": "loaner", "family": "shotgun", "damage": 999.0 })
	_swarm.spawn(Vector2(160, 100))
	_swarm.spawn(Vector2(400, 100))
	_swarm.reindex()
	sim.fire(Vector2(100, 100), Vector2.RIGHT, gun, 0)
	_run(sim, 10)
	_swarm.damage(1, 999.0, Vector2.RIGHT)
	var field := FlowField.new(_grid)
	_swarm.step(0.016, _grid, field, Vector2(1000, 1000), 8.0)
	var killers: Array[String] = []
	for source: int in _swarm.death_sources:
		killers.append(sim.guns[source])
	killers.sort()
	assert_array(killers).is_equal(["", "shotgun"])


## Draft 58: only so many splinters a step, however many hits.
func test_step_splinters_are_capped_each_step() -> void:
	var sim := ProjectileSim.new(256)
	var swarm := SwarmSim.new(TestDefs.enemy(), 64, _grid.size_pixels())
	var gun: WeaponDef = TestDefs.weapon({ "splinters": 2, "splinter_damage": 1.0 })
	for k: int in 40:
		var at := Vector2(100 + (k % 8) * 40, 60 + (k / 8) * 50)
		swarm.spawn(at)
		sim.fire(at - Vector2(4, 0), Vector2.RIGHT, gun, 0)
	swarm.reindex()
	sim.step(1.0 / 60.0, _grid, swarm)
	assert_int(sim.count).is_less_equal(40 + ProjectileSim.MAX_SPLINTERS + gun.splinters)
