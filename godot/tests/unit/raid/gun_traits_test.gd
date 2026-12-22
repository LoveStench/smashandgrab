extends GdUnitTestSuite
## Draft 53: what the new guns' plain shots do (ProjectileSim), and winding up,
## charging and feeding (Armament, FedMeter, WeaponDef).

const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _swarm: SwarmSim
var _sim: ProjectileSim


func before_test() -> void:
	_grid = TestDefs.open_grid(20, 12)
	_swarm = SwarmSim.new(TestDefs.enemy(), 16, _grid.size_pixels())
	_sim = ProjectileSim.new(32)


func _run(ticks: int) -> void:
	for i: int in ticks:
		_swarm.status.step(TICK, _swarm, _grid)
		_sim.step(TICK, _grid, _swarm)


func _enemy(at: Vector2) -> int:
	var i: int = _swarm.spawn(at)
	_swarm.reindex()
	return i


func _fire(overrides: Dictionary) -> void:
	_sim.fire(Vector2(100, 100), Vector2.RIGHT, TestDefs.weapon(overrides), 0)


func test_bounces_shot_turns_back_off_the_wall_until_they_run_out() -> void:
	_fire({ "bounces": 1, "max_range": 5000.0, "projectile_speed": 960.0 })
	_run(40)
	assert_float(_sim.velocities[0].x).is_less(0.0)
	_run(60)
	assert_int(_sim.count).is_equal(0)


func test_bounces_keep_the_speed_along_the_wall() -> void:
	_sim.fire(
		Vector2(100, 100),
		Vector2(1, 1),
		TestDefs.weapon({ "bounces": 1, "max_range": 5000.0 }),
		0,
	)
	var along: float = _sim.velocities[0].x
	while _sim.count > 0 and _sim.velocities[0].y > 0.0:
		_run(1)
	assert_float(_sim.velocities[0].x).is_equal_approx(along, 0.01)


func test_rehit_cuts_everything_it_passes_and_is_not_spent() -> void:
	_enemy(Vector2(150, 96))
	_enemy(Vector2(150, 106))
	_fire({ "rehit_seconds": 0.5, "shot_radius": 8.0 })
	_run(10)
	assert_float(_swarm.health[0]).is_equal(10.0)
	assert_float(_swarm.health[1]).is_equal(10.0)
	assert_int(_sim.count).is_equal(1)


func test_rehit_cuts_again_after_its_wait() -> void:
	_enemy(Vector2(130, 100))
	_fire({ "rehit_seconds": 0.1, "shot_radius": 16.0, "projectile_speed": 60.0, "damage": 1.0 })
	_run(60)
	assert_float(_swarm.health[0]).is_less(17.0)


func test_flies_over_creatures_and_bursts_at_its_range() -> void:
	_enemy(Vector2(140, 100))
	_fire({ "flies_over": true, "blast_radius": 30.0, "max_range": 200.0 })
	_run(25)
	assert_float(_swarm.health[0]).is_equal(20.0)
	assert_int(_sim.count).is_equal(0)


func test_homing_turns_towards_a_creature() -> void:
	_enemy(Vector2(180, 180))
	_fire({ "homing": 6.0, "projectile_speed": 120.0 })
	_run(20)
	assert_float(_sim.velocities[0].y).is_greater(0.0)


func test_splinters_fly_on_from_a_hit() -> void:
	_enemy(Vector2(150, 100))
	_fire({ "splinters": 2, "splinter_damage": 3.0 })
	_run(6)
	assert_int(_sim.count).is_equal(2)


func test_splinters_do_not_splinter_again() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "splinters": 2, "splinter_damage": 3.0 })
	assert_int(gun.splinter().splinters).is_equal(0)
	assert_float(gun.splinter().damage).is_equal(3.0)


func test_burn_hurts_after_the_hit_and_ends() -> void:
	_enemy(Vector2(150, 100))
	_fire({ "damage": 1.0, "burn_dps": 4.0, "burn_seconds": 1.0 })
	_run(20)
	assert_int(_swarm.status.on[0]).is_equal(1)
	_run(120)
	assert_float(_swarm.health[0]).is_between(14.0, 16.5)
	assert_int(_swarm.status.on[0]).is_equal(0)


func test_nail_carries_a_small_creature_to_the_wall_and_pins_it() -> void:
	_enemy(Vector2(400, 100))
	_fire({ "pin_seconds": 1.0, "max_range": 600.0, "damage": 5.0 })
	_run(80)
	assert_int(_swarm.status.nailed[0]).is_equal(SwarmStatus.PINNED)
	assert_float(_swarm.positions[0].x).is_greater(580.0)
	assert_float(_swarm.health[0]).is_equal(20.0)
	_run(70)
	assert_int(_swarm.status.nailed[0]).is_equal(SwarmStatus.NONE)
	assert_float(_swarm.health[0]).is_equal(15.0)


func test_nail_only_hurts_a_big_creature() -> void:
	_swarm = SwarmSim.new(TestDefs.enemy({ "knockback_resist": 1.0 }), 4, _grid.size_pixels())
	_enemy(Vector2(150, 100))
	_fire({ "pin_seconds": 1.0, "damage": 5.0 })
	_run(10)
	assert_int(_swarm.status.nailed[0]).is_equal(SwarmStatus.NONE)
	assert_float(_swarm.health[0]).is_equal(15.0)


func test_blasts_carry_the_guns_own_cue() -> void:
	_fire({ "blast_radius": 20.0, "blast_cue": "small_blast", "max_range": 50.0 })
	_run(5)
	while _sim.blasts.is_empty() and _sim.count > 0:
		_run(1)
	assert_str(_sim.blast_cues[0]).is_equal("small_blast")


func test_spin_starts_slow_and_reaches_full_rate() -> void:
	var gun: WeaponDef = TestDefs.weapon(
		{ "fire_rate": 30.0, "spin_rate": 5.0, "spin_seconds": 1.0 }
	)
	var held := Armament.new(gun, null)
	var counts := PackedInt32Array([0, 0])
	for i: int in 120:
		held.tick(TICK)
		held.hold(TICK, true)
		if held.try_fire() != null:
			counts[i / 60] += 1
	assert_int(counts[0]).is_less(counts[1])
	assert_int(counts[1]).is_between(28, 31)
	for i: int in 60:
		held.hold(TICK, false)
	assert_float(held.spin).is_equal(0.0)


func test_charge_needs_the_full_hold_and_letting_go_loses_it() -> void:
	var held := Armament.new(TestDefs.weapon({ "charge_seconds": 0.5 }), null)
	for i: int in 20:
		held.hold(TICK, true)
	assert_object(held.try_fire()).is_null()
	held.hold(TICK, false)
	assert_float(held.charge).is_equal(0.0)
	for i: int in 31:
		held.hold(TICK, true)
	assert_object(held.try_fire()).is_not_null()
	assert_object(held.try_fire()).is_null()


func test_move_scale_slows_only_while_firing() -> void:
	var held := Armament.new(TestDefs.weapon({ "move_scale": 0.5 }), null)
	assert_float(held.move_scale(true)).is_equal(0.5)
	assert_float(held.move_scale(false)).is_equal(1.0)


func test_at_stage_overrides_the_fed_fields_only() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "flesh": true, "fed": { "damage": [1, 2, 3] } })
	assert_float(gun.at_stage(1).damage).is_equal(1.0)
	assert_float(gun.at_stage(3).damage).is_equal(3.0)
	assert_float(gun.at_stage(99).damage).is_equal(3.0)
	assert_float(gun.at_stage(2).max_range).is_equal(gun.max_range)


func test_at_stage_of_a_plain_gun_is_itself() -> void:
	var gun: WeaponDef = TestDefs.weapon()
	assert_object(gun.at_stage(3)).is_same(gun)


func test_refresh_makes_the_stages_again() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "flesh": true, "fed": { "damage": [1, 2, 3] } })
	gun.at_stage(1)
	gun.max_range = 50.0
	gun.refresh()
	assert_float(gun.at_stage(1).max_range).is_equal(50.0)


func test_cross_check_fed_needs_three_values_of_a_real_field() -> void:
	var problems: PackedStringArray = WeaponDef.cross_check(
		{ "flesh": true, "fed": { "damage": [1.0, 2.0], "taste": [1.0, 2.0, 3.0] } }
	)
	assert_int(problems.size()).is_equal(2)


func test_cross_check_mode_names_its_missing_number() -> void:
	assert_str("".join(WeaponDef.cross_check({ "mode": "cone" }))).contains("arc_degrees")
	assert_str("".join(WeaponDef.cross_check({ "mode": "lob" }))).contains("payload")


func test_fed_meter_grows_with_kills_and_goes_hungry() -> void:
	var fed := FedMeter.new()
	assert_int(fed.stage()).is_equal(1)
	fed.feed(true)
	assert_int(fed.stage()).is_equal(2)
	assert_bool(fed.just_grew).is_true()
	for k: int in 30:
		fed.feed(false)
	assert_float(fed.value).is_equal(FedMeter.FULL)
	assert_int(fed.stage()).is_equal(3)
	fed.tick(100.0)
	assert_int(fed.stage()).is_equal(1)
	assert_float(fed.value).is_equal(0.0)
