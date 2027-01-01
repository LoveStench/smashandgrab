extends GdUnitTestSuite
## Draft 53: strikes, shells, puddles, mines, turrets, stuck bolts and feeding
## (GunRig and its sims), without a scene.

const TICK := 1.0 / 60.0
const FROM := Vector2(100, 100)

var _grid: RoomGrid
var _swarm: SwarmSim
var _shots: ProjectileSim
var _rig: GunRig


func before_test() -> void:
	_grid = TestDefs.open_grid(20, 12)
	_swarm = _swarm_of({ "move_speed": 0.0 })
	_shots = ProjectileSim.new(64)
	_rig = GunRig.new(_shots, 7)


func _swarm_of(overrides: Dictionary) -> SwarmSim:
	return SwarmSim.new(TestDefs.enemy(overrides), 32, _grid.size_pixels())


func _enemy(at: Vector2) -> int:
	var i: int = _swarm.spawn(at)
	_swarm.reindex()
	return i


func _fire(gun: WeaponDef, target: Vector2 = Vector2(200, 100)) -> void:
	_rig.fire(gun, FROM, Vector2.RIGHT, target, _grid, _swarm)


func _run(ticks: int) -> void:
	for i: int in ticks:
		_shots.clear_hits()
		_shots.step(TICK, _grid, _swarm)
		_rig.step(TICK, _grid, _swarm)


func test_cone_hits_only_in_front_and_in_reach() -> void:
	_enemy(Vector2(140, 100))
	_enemy(Vector2(60, 100))
	_enemy(Vector2(260, 100))
	_fire(TestDefs.weapon({ "mode": "cone", "arc_degrees": 60.0, "max_range": 60.0 }))
	assert_float(_swarm.health[0]).is_equal(10.0)
	assert_float(_swarm.health[1]).is_equal(20.0)
	assert_float(_swarm.health[2]).is_equal(20.0)


func test_cone_gives_health_only_when_it_lands() -> void:
	var gun: WeaponDef = TestDefs.weapon(
		{ "mode": "cone", "arc_degrees": 60.0, "max_range": 60.0, "heal_on_hit": 2.0 }
	)
	_fire(gun)
	assert_float(_rig.take_health()).is_equal(0.0)
	_enemy(Vector2(140, 100))
	_fire(gun)
	assert_float(_rig.take_health()).is_equal(2.0)
	assert_float(_rig.take_health()).is_equal(0.0)


func test_line_hits_everything_to_the_wall() -> void:
	for x: int in [150, 300, 450]:
		_enemy(Vector2(x, 100))
	_enemy(Vector2(300, 140))
	_fire(TestDefs.weapon({ "mode": "line", "line_width": 4.0, "max_range": 900.0 }))
	for i: int in 3:
		assert_float(_swarm.health[i]).is_equal(10.0)
	assert_float(_swarm.health[3]).is_equal(20.0)


func test_line_stops_in_an_armoured_creature() -> void:
	_swarm = _swarm_of({ "stops_pierce": 1 })
	_enemy(Vector2(150, 100))
	_enemy(Vector2(300, 100))
	_fire(TestDefs.weapon({ "mode": "line", "line_width": 4.0, "max_range": 900.0 }))
	assert_float(_swarm.health[0]).is_equal(10.0)
	assert_float(_swarm.health[1]).is_equal(20.0)


func test_line_reports_the_wall_so_a_container_there_is_hurt() -> void:
	_fire(TestDefs.weapon({ "mode": "line", "line_width": 4.0, "max_range": 900.0 }))
	assert_int(_shots.wall_hits.size()).is_equal(1)
	assert_float(_shots.wall_hit_damage[0]).is_equal(10.0)


func test_chain_hops_to_its_limit_each_once() -> void:
	for k: int in 5:
		_enemy(Vector2(150 + k * 40, 100))
	_fire(TestDefs.weapon({ "mode": "chain", "jump_reach": 60.0, "targets": 3 }))
	var hurt: int = 0
	for i: int in 5:
		hurt += 1 if _swarm.health[i] == 10.0 else 0
	assert_int(hurt).is_equal(3)


func test_tether_takes_the_nearest_up_to_its_targets() -> void:
	_enemy(Vector2(250, 100))
	_enemy(Vector2(150, 100))
	_fire(TestDefs.weapon({ "mode": "tether", "targets": 1 }))
	assert_float(_swarm.health[0]).is_equal(20.0)
	assert_float(_swarm.health[1]).is_equal(10.0)
	assert_int(_rig.tethered[0]).is_equal(_swarm.ids[1])


func test_tether_hurts_big_creatures_more() -> void:
	_swarm = _swarm_of({ "knockback_resist": 1.0, "max_health": 100.0 })
	_enemy(Vector2(150, 100))
	_fire(TestDefs.weapon({ "mode": "tether", "big_scale": 2.5 }))
	assert_float(_swarm.health[0]).is_equal(75.0)


func test_strikes_never_pass_a_wall() -> void:
	_grid = RoomGrid.from_rows(
		PackedStringArray(["##########", "#...#....#", "#...#....#", "##########"])
	)
	_swarm = _swarm_of({ })
	_enemy(Vector2(180, 48))
	for mode: String in ["cone", "line", "chain", "tether"]:
		_rig.fire(
			TestDefs.weapon(
				{ "mode": mode, "arc_degrees": 90.0, "line_width": 4.0, "jump_reach": 90.0 }
			),
			Vector2(80, 48),
			Vector2.RIGHT,
			Vector2(180, 48),
			_grid,
			_swarm,
		)
	assert_float(_swarm.health[0]).is_equal(20.0)


func test_shell_bursts_where_it_lands_then_its_bomblets() -> void:
	var gun: WeaponDef = TestDefs.weapon(
		{
			"mode": "lob",
			"payload": "blast",
			"blast_radius": 26.0,
			"bomblets": 4,
			"bomblet_radius": 20.0,
			"bomblet_damage": 5.0,
			"flight_seconds": 0.2,
		}
	)
	_fire(gun, Vector2(250, 150))
	assert_int(_rig.lobs.count()).is_equal(1)
	var bursts: int = 0
	for i: int in 60:
		_run(1)
		bursts += _shots.blasts.size()
	assert_int(bursts).is_equal(5)
	assert_int(_rig.lobs.count()).is_equal(0)


func test_puddle_slows_and_hurts_then_dries() -> void:
	_enemy(Vector2(250, 150))
	var gun: WeaponDef = TestDefs.weapon(
		{
			"mode": "lob",
			"payload": "puddle",
			"flight_seconds": 0.1,
			"puddle_radius": 30.0,
			"puddle_seconds": 1.0,
			"puddle_dps": 10.0,
			"slow_scale": 0.25,
		}
	)
	_fire(gun, Vector2(250, 150))
	_run(40)
	assert_float(_swarm.status.speed_scale(0)).is_equal(0.25)
	_run(60)
	assert_int(_rig.puddles.count()).is_equal(0)
	assert_float(_swarm.health[0]).is_between(8.0, 12.5)


func test_puddles_are_capped() -> void:
	for k: int in PuddleSim.MAX + 5:
		_rig.puddles.add(Vector2(k, 0), TestDefs.weapon({ "puddle_seconds": 5.0 }))
	assert_int(_rig.puddles.count()).is_equal(PuddleSim.MAX)
	assert_float(_rig.puddles.positions[0].x).is_equal(5.0)


func _mine() -> WeaponDef:
	return TestDefs.weapon(
		{
			"mode": "lob",
			"payload": "mine",
			"max_out": 2,
			"trigger_radius": 20.0,
			"bomblet_radius": 36.0,
			"bomblet_damage": 60.0,
		}
	)


func test_mine_waits_to_arm_then_bursts_under_a_creature() -> void:
	_enemy(Vector2(250, 150))
	_rig.gadgets.add(Vector2(250, 150), _mine(), _shots)
	_run(10)
	assert_int(_rig.gadgets.count()).is_equal(1)
	_run(20)
	assert_int(_rig.gadgets.count()).is_equal(0)


func test_mine_past_the_limit_sets_off_the_oldest() -> void:
	for x: int in [200, 250, 300]:
		_rig.gadgets.add(Vector2(x, 150), _mine(), _shots)
	assert_int(_rig.gadgets.count()).is_equal(2)
	assert_vector(_shots.blasts[0]).is_equal(Vector2(200, 150))


func test_turret_shoots_what_it_sees_and_ends_with_a_burst() -> void:
	_enemy(Vector2(300, 150))
	var gun: WeaponDef = TestDefs.weapon(
		{
			"mode": "lob",
			"payload": "turret",
			"life_seconds": 1.0,
			"turret_rate": 8.0,
			"damage": 2.0,
			"bomblet_radius": 24.0,
			"bomblet_damage": 1.0,
		}
	)
	_rig.gadgets.add(Vector2(250, 150), gun, _shots)
	_run(58)
	assert_float(_swarm.health[0]).is_less(20.0)
	assert_bool(_rig.cues.has(&"turret_fire")).is_true()
	_run(4)
	assert_int(_rig.gadgets.count()).is_equal(0)


func test_bolt_sticks_in_a_big_creature_then_goes_off() -> void:
	_swarm = _swarm_of({ "knockback_resist": 1.0, "max_health": 200.0, "move_speed": 0.0 })
	_enemy(Vector2(150, 100))
	var gun: WeaponDef = TestDefs.weapon(
		{
			"stick_seconds": 0.5,
			"stick_damage": 95.0,
			"stick_blast_damage": 40.0,
			"blast_radius": 38.0,
		}
	)
	_shots.fire(FROM, Vector2.RIGHT, gun, 0)
	_run(10)
	assert_float(_swarm.health[0]).is_equal(190.0)
	assert_int(_rig.bolt_ids.size()).is_equal(1)
	_run(35)
	assert_float(_swarm.health[0]).is_equal(95.0)
	assert_int(_rig.bolt_ids.size()).is_equal(0)


func test_bolt_in_a_creature_that_dies_is_dropped() -> void:
	_swarm = _swarm_of({ "knockback_resist": 1.0 })
	_enemy(Vector2(150, 100))
	_shots.fire(FROM, Vector2.RIGHT, TestDefs.weapon({ "stick_seconds": 5.0 }), 0)
	_run(10)
	_swarm.damage(0, 999.0)
	TestDefs.run_swarm(_swarm, _grid, FlowField.new(_grid), FROM, 1)
	_run(1)
	assert_int(_rig.bolt_ids.size()).is_equal(0)


func test_only_flesh_guns_feed_and_big_kills_feed_more() -> void:
	var plain: int = _shots.source_of(TestDefs.weapon({ "id": "plain" }))
	var flesh: int = _shots.source_of(
		TestDefs.weapon({ "id": "maw", "flesh": true, "fed": { "damage": [1, 2, 3] } })
	)
	_rig.on_kill(plain, TestDefs.enemy())
	_rig.on_kill(0, TestDefs.enemy())
	assert_float(_rig.fed.value).is_equal(0.0)
	_rig.on_kill(flesh, TestDefs.enemy())
	_rig.on_kill(flesh, TestDefs.enemy({ "knockback_resist": 1.0 }))
	assert_float(_rig.fed.value).is_equal(1.0 + FedMeter.BIG_MEAL)


func test_fx_are_capped() -> void:
	for k: int in GunFx.MAX + 10:
		_rig.fx.ring(Vector2.ZERO, 5.0, Color.WHITE)
	assert_int(_rig.fx.count()).is_equal(GunFx.MAX)


func _blade() -> WeaponDef:
	return TestDefs.weapon(
		{
			"mode": "cone",
			"arc_degrees": 120.0,
			"max_range": 60.0,
			"line_width": 10.0,
			"stab_every": 3,
			"stab_scale": 1.5,
			"stab_reach": 200.0,
			"cuts_shots": 2,
		}
	)


func test_blade_cuts_twice_then_stabs_further() -> void:
	var near: int = _enemy(Vector2(140, 100))
	var far: int = _enemy(Vector2(260, 100))
	_swarm.health[near] = 500.0
	var gun: WeaponDef = _blade()
	_fire(gun)
	assert_bool(_rig.blade.stabbing).is_false()
	var side: float = _rig.blade.side
	_fire(gun)
	assert_float(_rig.blade.side).is_equal(-side)
	assert_float(_swarm.health[far]).is_equal(20.0)
	_fire(gun)
	assert_bool(_rig.blade.stabbing).is_true()
	assert_float(_swarm.health[far]).is_equal(5.0)
	assert_float(_swarm.health[near]).is_equal(465.0)
	assert_array(_rig.cues).contains([&"tail_blade_stab"])


func test_blade_left_alone_starts_over() -> void:
	var gun: WeaponDef = _blade()
	_fire(gun)
	_fire(gun)
	_rig.blade.step(BladeCombo.REST + 0.1)
	_fire(gun)
	assert_bool(_rig.blade.stabbing).is_false()
	assert_int(_rig.blade.count).is_equal(1)


func test_blade_cuts_bullets_up_to_its_limit_and_only_for_a_moment() -> void:
	var shots := EnemyShotSim.new(8)
	for x: int in [120, 130, 140]:
		shots.fire(Vector2(x, 100), Vector2.LEFT, 0.0, 1.0)
	_fire(_blade())
	assert_int(_rig.blade.cut(shots, FROM).size()).is_equal(2)
	assert_int(_rig.blade.cut(shots, FROM).size()).is_equal(0)
	_fire(_blade())
	_rig.blade.step(BladeCombo.CUT_SECONDS + 0.01)
	assert_int(_rig.blade.cut(shots, FROM).size()).is_equal(0)
