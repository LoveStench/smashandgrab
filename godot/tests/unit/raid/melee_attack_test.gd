extends GdUnitTestSuite

var _swarm: SwarmSim


func before_test() -> void:
	_swarm = SwarmSim.new(TestDefs.enemy(), 8, Vector2(640, 384))


func _spawn(at: Vector2) -> int:
	var i: int = _swarm.spawn(at)
	_swarm.reindex()
	return i


func test_swing_hits_enemy_in_front_and_damages_it() -> void:
	var melee := MeleeAttack.new(TestDefs.melee({ "damage": 8.0 }))
	_spawn(Vector2(230, 200))
	assert_int(melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)).is_equal(1)
	assert_float(_swarm.health[0]).is_equal(12.0)


func test_swing_misses_enemy_behind() -> void:
	var melee := MeleeAttack.new(TestDefs.melee())
	_spawn(Vector2(170, 200))
	assert_int(melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)).is_equal(0)


func test_swing_misses_enemy_out_of_reach() -> void:
	var melee := MeleeAttack.new(TestDefs.melee({ "reach": 40.0 }))
	_spawn(Vector2(260, 200))
	assert_int(melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)).is_equal(0)


func test_swing_on_cooldown_returns_minus_one() -> void:
	var melee := MeleeAttack.new(TestDefs.melee({ "cooldown": 0.5 }))
	melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	melee.tick(0.4)
	assert_int(melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)).is_equal(-1)
	melee.tick(0.2)
	assert_int(melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)).is_equal(0)


func test_swing_knocks_enemy_away_from_player() -> void:
	var melee := MeleeAttack.new(TestDefs.melee({ "knockback": 300.0 }))
	var grid: RoomGrid = TestDefs.open_grid(20, 12)
	var field := FlowField.new(grid)
	field.build(Vector2i(1, 1))
	_swarm = SwarmSim.new(TestDefs.enemy({ "move_speed": 0.0 }), 8, grid.size_pixels())
	_spawn(Vector2(230, 200))
	melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	TestDefs.run_swarm(_swarm, grid, field, Vector2(200, 200), 10)
	assert_float(_swarm.positions[0].x).is_greater(250.0)


func test_swing_hits_every_enemy_in_arc() -> void:
	var melee := MeleeAttack.new(TestDefs.melee({ "arc_degrees": 90.0 }))
	_spawn(Vector2(230, 200))
	_spawn(Vector2(220, 215))
	_spawn(Vector2(220, 185))
	assert_int(melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)).is_equal(3)


func test_melee_attack_miss_is_slower_than_a_hit() -> void:
	var def: MeleeDef = TestDefs.melee({ "cooldown": 0.4, "miss_cooldown": 0.8 })
	var missed := MeleeAttack.new(def)
	missed.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	missed.tick(0.5)
	assert_bool(missed.is_ready()).is_false()
	_spawn(Vector2(230, 200))
	var landed := MeleeAttack.new(def)
	landed.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	landed.tick(0.5)
	assert_bool(landed.is_ready()).is_true()


func test_melee_attack_cut_removes_the_bullet_and_readies_sooner() -> void:
	var melee := MeleeAttack.new(_cutter())
	var shots := EnemyShotSim.new(8)
	shots.fire(Vector2(230, 200), Vector2.LEFT, 100.0, 5.0, 4.0)
	melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	assert_int(melee.cut(shots, Vector2(200, 200)).size()).is_equal(1)
	assert_int(shots.count).is_equal(0)
	melee.tick(0.25)
	assert_bool(melee.is_ready()).is_true()


func test_melee_attack_cut_only_just_after_the_swing() -> void:
	var melee := MeleeAttack.new(_cutter())
	var shots := EnemyShotSim.new(8)
	melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	melee.tick(0.2)
	shots.fire(Vector2(230, 200), Vector2.LEFT, 100.0, 5.0, 4.0)
	assert_int(melee.cut(shots, Vector2(200, 200)).size()).is_equal(0)


func test_melee_attack_cut_stops_at_its_most() -> void:
	var melee := MeleeAttack.new(_cutter())
	var shots := EnemyShotSim.new(16)
	for k: int in 6:
		shots.fire(Vector2(220 + k * 2, 200), Vector2.LEFT, 100.0, 5.0, 4.0)
	melee.swing(_swarm, Vector2(200, 200), Vector2.RIGHT)
	melee.cut(shots, Vector2(200, 200))
	melee.cut(shots, Vector2(200, 200))
	assert_int(shots.count).is_equal(3)


func _cutter() -> MeleeDef:
	return TestDefs.melee(
		{
			"cooldown": 0.5,
			"miss_cooldown": 0.8,
			"cut_cooldown": 0.2,
			"cut_seconds": 0.12,
			"most_cuts": 3,
		}
	)
