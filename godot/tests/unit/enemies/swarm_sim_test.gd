extends GdUnitTestSuite

var _grid: RoomGrid
var _field: FlowField


func before_test() -> void:
	_grid = TestDefs.open_grid(20, 12)
	_field = FlowField.new(_grid)


func _swarm(overrides: Dictionary = { }, capacity: int = 16) -> SwarmSim:
	return SwarmSim.new(TestDefs.enemy(overrides), capacity, _grid.size_pixels())


func _aim_field_at(pos: Vector2) -> void:
	_field.build(RoomGrid.world_to_cell(pos))


func test_spawn_beyond_capacity_returns_minus_one() -> void:
	var swarm: SwarmSim = _swarm({ }, 1)
	assert_int(swarm.spawn(Vector2(64, 64))).is_equal(0)
	assert_int(swarm.spawn(Vector2(64, 64))).is_equal(-1)


func test_step_enemy_moves_towards_player() -> void:
	var swarm: SwarmSim = _swarm()
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200))
	TestDefs.run_swarm(swarm, _grid, _field, player, 30)
	assert_float(swarm.positions[0].x).is_greater(120.0)


func test_step_enemy_does_not_overlap_player() -> void:
	var swarm: SwarmSim = _swarm()
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(260, 200))
	TestDefs.run_swarm(swarm, _grid, _field, player, 120)
	assert_float(swarm.positions[0].distance_to(player)).is_greater_equal(8.0 + 9.0 - 0.1)


func test_step_contact_damage_respects_cooldown() -> void:
	var swarm: SwarmSim = _swarm(
		{ "contact_damage": 5.0, "attack_cooldown": 1.0, "move_speed": 0.0 }
	)
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(player + Vector2(18, 0))
	assert_float(TestDefs.run_swarm(swarm, _grid, _field, player, 90)).is_equal(10.0)


func test_step_bite_with_recoil_hops_back_from_player() -> void:
	var swarm: SwarmSim = _swarm({ "bite_recoil": 32.0, "attack_cooldown": 1.0 })
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(player + Vector2(18, 0))
	assert_float(TestDefs.run_swarm(swarm, _grid, _field, player, 1)).is_equal(5.0)
	TestDefs.run_swarm(swarm, _grid, _field, player, 11)
	assert_float(swarm.positions[0].distance_to(player)).is_greater(40.0)


func test_step_bite_without_recoil_stays_in_contact() -> void:
	var swarm: SwarmSim = _swarm({ "attack_cooldown": 1.0 })
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(player + Vector2(18, 0))
	TestDefs.run_swarm(swarm, _grid, _field, player, 12)
	assert_float(swarm.positions[0].distance_to(player)).is_less(22.0)


func test_step_recoiled_biter_returns_and_bites_after_cooldown() -> void:
	var swarm: SwarmSim = _swarm({ "bite_recoil": 32.0, "attack_cooldown": 1.0 })
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(player + Vector2(18, 0))
	assert_float(TestDefs.run_swarm(swarm, _grid, _field, player, 90)).is_equal(10.0)


func test_step_recoil_survives_swap_remove() -> void:
	var swarm: SwarmSim = _swarm({ "bite_recoil": 32.0, "attack_cooldown": 1.0 })
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(40, 40))
	swarm.spawn(player + Vector2(18, 0))
	TestDefs.run_swarm(swarm, _grid, _field, player, 1)
	swarm.damage(0, 999.0)
	TestDefs.run_swarm(swarm, _grid, _field, player, 11)
	assert_float(swarm.positions[0].distance_to(player)).is_greater(40.0)


func test_step_out_of_reach_deals_no_damage() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	var player := Vector2(300, 200)
	_aim_field_at(player)
	swarm.spawn(player + Vector2(100, 0))
	assert_float(TestDefs.run_swarm(swarm, _grid, _field, player, 60)).is_equal(0.0)


func test_damage_lethal_removes_enemy_and_records_death() -> void:
	var swarm: SwarmSim = _swarm()
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(100, 100))
	assert_bool(swarm.damage(0, 25.0)).is_true()
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(500, 300), 9.0)
	assert_int(swarm.count).is_equal(0)
	assert_int(swarm.deaths.size()).is_equal(1)


func test_damage_non_lethal_keeps_enemy_and_flashes() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100))
	assert_bool(swarm.damage(0, 5.0)).is_false()
	assert_float(swarm.health[0]).is_equal(15.0)
	assert_float(swarm.flash[0]).is_greater(0.0)


func test_damage_already_dead_enemy_returns_false() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100))
	swarm.damage(0, 50.0)
	assert_bool(swarm.damage(0, 50.0)).is_false()


func test_damage_bad_index_is_ignored() -> void:
	assert_bool(_swarm().damage(5, 10.0)).is_false()


func test_step_removing_dead_keeps_survivor_data() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(100, 100))
	swarm.spawn(Vector2(200, 100))
	swarm.damage(0, 50.0)
	swarm.damage(1, 5.0)
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(500, 300), 9.0)
	assert_int(swarm.count).is_equal(1)
	assert_float(swarm.health[0]).is_equal(15.0)


func test_knock_pushes_enemy_away() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(200, 200))
	swarm.knock(0, Vector2(300, 0))
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 300), 10)
	assert_float(swarm.positions[0].x).is_greater(220.0)


func test_knock_full_resist_does_not_move_enemy() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0, "knockback_resist": 1.0 })
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(200, 200))
	swarm.knock(0, Vector2(300, 0))
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 300), 10)
	assert_float(swarm.positions[0].x).is_equal_approx(200.0, 0.001)


func test_step_stacked_enemies_separate() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(200, 200))
	swarm.spawn(Vector2(201, 200))
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 300), 30)
	assert_float(swarm.positions[0].distance_to(swarm.positions[1])).is_greater(8.0)


func test_step_enemies_never_enter_walls() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	_aim_field_at(Vector2(300, 200))
	swarm.spawn(Vector2(48, 48))
	swarm.knock(0, Vector2(-2000, -2000))
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(300, 200), 20)
	assert_bool(_grid.is_solid_at(swarm.positions[0])).is_false()
	assert_float(swarm.positions[0].x).is_greater_equal(32.0 + 8.0)


func test_clear_empties_swarm() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100))
	swarm.clear()
	assert_int(swarm.count).is_equal(0)


func test_step_crowded_enemy_walks_slower_than_lone_enemy() -> void:
	var player := Vector2(560, 200)
	_aim_field_at(player)
	var lone: SwarmSim = _swarm()
	lone.spawn(Vector2(100, 200))
	var packed: SwarmSim = _swarm()
	packed.spawn(Vector2(100, 200))
	for offset: Vector2 in [Vector2(0, 6), Vector2(0, -6), Vector2(-6, 0)]:
		packed.spawn(Vector2(100, 200) + offset)
	TestDefs.run_swarm(lone, _grid, _field, player, 2)
	TestDefs.run_swarm(packed, _grid, _field, player, 2)
	var packed_lead: float = 0.0
	for i: int in packed.count:
		packed_lead = maxf(packed_lead, packed.positions[i].x)
	assert_float(packed_lead - 100.0).is_less(lone.positions[0].x - 100.0 + 6.0)


func test_step_dense_crowd_stays_mostly_unoverlapped() -> void:
	var swarm: SwarmSim = _swarm({ }, 64)
	var player := Vector2(320, 192)
	_aim_field_at(player)
	for i: int in 60:
		swarm.spawn(player + Vector2(120, 0).rotated(i * 0.4) + Vector2(i % 5, i % 3))
	TestDefs.run_swarm(swarm, _grid, _field, player, 300)
	var deep: int = 0
	for i: int in swarm.count:
		for j: int in range(i + 1, swarm.count):
			if swarm.positions[i].distance_to(swarm.positions[j]) < 8.0:
				deep += 1
	assert_int(deep).is_less(swarm.count / 4)


func test_damage_lethal_with_direction_records_death_direction() -> void:
	var swarm: SwarmSim = _swarm()
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(100, 100))
	swarm.damage(0, 25.0, Vector2(0, -3))
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(500, 300), 9.0)
	assert_int(swarm.death_directions.size()).is_equal(1)
	assert_vector(swarm.death_directions[0]).is_equal_approx(Vector2.UP, Vector2(0.001, 0.001))


func test_damage_lethal_without_direction_records_zero_direction() -> void:
	var swarm: SwarmSim = _swarm()
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(100, 100))
	swarm.damage(0, 25.0)
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(500, 300), 9.0)
	assert_vector(swarm.death_directions[0]).is_equal(Vector2.ZERO)


func test_clear_empties_death_directions() -> void:
	var swarm: SwarmSim = _swarm()
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(100, 100))
	swarm.damage(0, 25.0, Vector2.RIGHT)
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(500, 300), 9.0)
	swarm.clear()
	assert_int(swarm.death_directions.size()).is_equal(0)


func test_add_type_spawns_with_that_types_health() -> void:
	var swarm: SwarmSim = _swarm()
	var brute: int = swarm.add_type(TestDefs.enemy({ "id": "brute", "max_health": 400.0 }))
	var i: int = swarm.spawn(Vector2(64, 64), brute)
	assert_int(swarm.types[i]).is_equal(brute)
	assert_float(swarm.health[i]).is_equal(400.0)


func test_spawn_unknown_type_is_refused() -> void:
	assert_int(_swarm().spawn(Vector2(64, 64), 3)).is_equal(-1)


func test_step_types_move_at_their_own_speed() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 30.0 })
	var fast: int = swarm.add_type(TestDefs.enemy({ "id": "fast", "move_speed": 120.0 }))
	var player := Vector2(600, 100)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 100))
	swarm.spawn(Vector2(100, 300), fast)
	TestDefs.run_swarm(swarm, _grid, _field, player, 30)
	assert_float(swarm.positions[1].x - 100.0).is_greater(swarm.positions[0].x - 100.0)


func test_step_sleeper_outside_agro_stays_put() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.agro_radius = 100.0
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200), 0, false)
	TestDefs.run_swarm(swarm, _grid, _field, player, 30)
	assert_vector(swarm.positions[0]).is_equal(Vector2(100, 200))
	assert_int(swarm.awake[0]).is_equal(0)


func test_step_sleeper_inside_agro_wakes_and_reports_it() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.agro_radius = 500.0
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200), 0, false)
	TestDefs.run_swarm(swarm, _grid, _field, player, 2)
	assert_int(swarm.awake[0]).is_equal(1)
	assert_int(swarm.woke.size()).is_equal(1)


func test_step_awake_enemy_keeps_chasing_beyond_agro_range() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.agro_radius = 50.0
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200), 0, true)
	TestDefs.run_swarm(swarm, _grid, _field, player, 30)
	assert_float(swarm.positions[0].x).is_greater(120.0)


func test_damage_wakes_a_sleeper() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 200), 0, false)
	swarm.damage(0, 1.0)
	assert_int(swarm.awake[0]).is_equal(1)


func test_step_flyer_crosses_gap_walker_does_not() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(
			[
				"##########",
				"#........#",
				"#...~~...#",
				"#...~~...#",
				"#...~~...#",
				"#........#",
				"##########",
			]
		)
	)
	var ground := FlowField.new(grid)
	var air := FlowField.new(grid, true)
	var player: Vector2 = RoomGrid.cell_center(Vector2i(7, 3))
	ground.build(Vector2i(7, 3))
	air.build(Vector2i(7, 3))
	var swarm := SwarmSim.new(TestDefs.enemy(), 8, grid.size_pixels())
	var flyer: int = swarm.add_type(TestDefs.enemy({ "id": "flyer", "field": "air" }))
	swarm.spawn(RoomGrid.cell_center(Vector2i(2, 3)), flyer)
	swarm.spawn(RoomGrid.cell_center(Vector2i(2, 3)) + Vector2(0, 4))
	for t: int in 60:
		swarm.step(1.0 / 60.0, grid, ground, player, 9.0, air)
		for i: int in swarm.count:
			if swarm.types[i] == 0:
				assert_bool(grid.is_gap(RoomGrid.world_to_cell(swarm.positions[i]))).is_false()
	var crossed: bool = false
	for i: int in swarm.count:
		if swarm.types[i] == flyer and grid.is_gap(RoomGrid.world_to_cell(swarm.positions[i])):
			crossed = true
	assert_bool(crossed).is_true()


func test_step_flyer_does_not_separate_from_walker() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	var flyer: int = swarm.add_type(
		TestDefs.enemy({ "id": "flyer", "field": "air", "move_speed": 0.0 })
	)
	swarm.spawn(Vector2(200, 200))
	swarm.spawn(Vector2(201, 200), flyer)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 300), 10)
	assert_float(swarm.positions[0].distance_to(swarm.positions[1])).is_less(2.0)


func test_swarm_death_records_creature_type() -> void:
	var grid: RoomGrid = TestDefs.open_grid(10, 10)
	var swarm := SwarmSim.new(TestDefs.enemy(), 8, grid.size_pixels())
	var big: int = swarm.add_type(TestDefs.enemy({ "id": "big" }))
	swarm.spawn(Vector2(100, 100), big)
	swarm.damage(0, 9999.0)
	swarm.step(1.0 / 60.0, grid, FlowField.new(grid), Vector2(-999, -999), 9.0)
	assert_array(Array(swarm.death_types)).is_equal([big])


func test_swarm_roll_variant_same_seed_and_id_is_stable() -> void:
	assert_int(SwarmSim.roll_variant(7, 12, 3)).is_equal(SwarmSim.roll_variant(7, 12, 3))


func test_swarm_roll_variant_stays_in_range() -> void:
	for id: int in 200:
		var v: int = SwarmSim.roll_variant(99, id, 3)
		assert_bool(v >= 0 and v < 3).is_true()


func test_swarm_roll_variant_uses_every_variant() -> void:
	var seen: Dictionary = { }
	for id: int in 200:
		seen[SwarmSim.roll_variant(5, id, 3)] = true
	assert_int(seen.size()).is_equal(3)


func test_swarm_roll_variant_one_variant_is_zero() -> void:
	assert_int(SwarmSim.roll_variant(5, 9, 1)).is_equal(0)
	assert_int(SwarmSim.roll_variant(5, 9, 0)).is_equal(0)


func test_swarm_spawn_gives_unique_ids() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, Vector2(400, 400))
	swarm.spawn(Vector2(50, 50))
	swarm.spawn(Vector2(80, 50))
	assert_int(swarm.ids[0]).is_not_equal(swarm.ids[1])


func test_swarm_index_of_id_follows_swap_remove() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, Vector2(400, 400))
	swarm.spawn(Vector2(50, 50))
	swarm.spawn(Vector2(80, 50))
	var last_id: int = swarm.ids[1]
	swarm.health[0] = 0.0
	var grid: RoomGrid = TestDefs.open_grid(12, 12)
	var field := FlowField.new(grid)
	field.build(Vector2i(10, 10))
	swarm.step(1.0 / 60.0, grid, field, Vector2(330, 330), 9.0)
	assert_int(swarm.index_of_id(last_id)).is_equal(0)


func test_swarm_index_of_missing_id_is_minus_one() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, Vector2(400, 400))
	assert_int(swarm.index_of_id(42)).is_equal(-1)


func test_swarm_variant_rolled_from_variant_seed() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy({ "variants": 3 }), 4, Vector2(400, 400))
	swarm.variant_seed = 11
	swarm.spawn(Vector2(50, 50))
	assert_int(swarm.variants[0]).is_equal(SwarmSim.roll_variant(11, swarm.ids[0], 3))


func test_step_fresh_spawn_moves_on_its_first_tick() -> void:
	var swarm: SwarmSim = _swarm()
	var player := Vector2(500, 200)
	_aim_field_at(player)
	for k: int in 4:
		swarm.spawn(Vector2(100, 120 + k * 40))
	TestDefs.run_swarm(swarm, _grid, _field, player, 1)
	for k: int in 4:
		assert_float(swarm.positions[k].x).is_greater(100.0)


func test_step_near_enemy_tracks_a_moving_player_every_tick() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 60.0 })
	_aim_field_at(Vector2(300, 200))
	swarm.spawn(Vector2(300, 160))
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(300, 200), 9.0)
	var before: Vector2 = swarm.positions[0]
	swarm.step(1.0 / 60.0, _grid, _field, Vector2(340, 160), 9.0)
	assert_float(swarm.positions[0].x).is_greater(before.x)


func test_step_far_enemy_keeps_its_heading_between_field_reads() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 60.0 })
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200))
	swarm.spawn(Vector2(100, 300))
	TestDefs.run_swarm(swarm, _grid, _field, player, 2)
	for k: int in 2:
		var moved: Vector2 = swarm.positions[k] - Vector2(100, 200 + k * 100)
		assert_float(moved.length()).is_equal_approx(2.0, 0.05)


func _half_rate_swarm() -> SwarmSim:
	var swarm: SwarmSim = _swarm({ "move_speed": 60.0 })
	swarm.half_rate_outside = true
	swarm.full_rate_rect = Rect2(300, 0, 340, 384)
	return swarm


func test_half_rate_off_screen_enemy_moves_every_second_tick() -> void:
	var swarm: SwarmSim = _half_rate_swarm()
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200))
	var moves: int = 0
	var last: Vector2 = swarm.positions[0]
	for k: int in 10:
		swarm.step(1.0 / 60.0, _grid, _field, player, 9.0)
		if swarm.positions[0] != last:
			moves += 1
		last = swarm.positions[0]
	assert_int(moves).is_equal(5)


func test_half_rate_off_screen_enemy_covers_full_rate_distance() -> void:
	var swarm: SwarmSim = _half_rate_swarm()
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200))
	TestDefs.run_swarm(swarm, _grid, _field, player, 30)
	assert_float(swarm.positions[0].x - 100.0).is_equal_approx(30.0, 2.1)


func test_half_rate_on_screen_enemy_moves_every_tick() -> void:
	var swarm: SwarmSim = _half_rate_swarm()
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(400, 200))
	var last: Vector2 = swarm.positions[0]
	for k: int in 6:
		swarm.step(1.0 / 60.0, _grid, _field, player, 9.0)
		assert_vector(swarm.positions[0]).is_not_equal(last)
		last = swarm.positions[0]


func test_half_rate_off_by_default() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 60.0 })
	assert_bool(swarm.half_rate_outside).is_false()
	var player := Vector2(500, 200)
	_aim_field_at(player)
	swarm.spawn(Vector2(100, 200))
	var last: Vector2 = swarm.positions[0]
	for k: int in 4:
		swarm.step(1.0 / 60.0, _grid, _field, player, 9.0)
		assert_vector(swarm.positions[0]).is_not_equal(last)
		last = swarm.positions[0]


func test_half_rate_off_screen_enemy_still_routes_round_a_wall() -> void:
	var grid: RoomGrid = TestDefs.open_grid(20, 12)
	for y: int in range(0, 9):
		grid.set_solid(Vector2i(8, y), true)
	var field := FlowField.new(grid)
	var player := RoomGrid.cell_center(Vector2i(14, 2))
	field.build(RoomGrid.world_to_cell(player))
	var swarm: SwarmSim = _swarm({ "move_speed": 120.0 })
	swarm.half_rate_outside = true
	swarm.full_rate_rect = Rect2(10000, 0, 1, 1)
	swarm.spawn(RoomGrid.cell_center(Vector2i(3, 2)))
	TestDefs.run_swarm(swarm, grid, field, player, 480)
	assert_float(swarm.positions[0].distance_to(player)).is_less(40.0)

# Draft 28: wake chains, gunfire noise and brutes smashing containers.


func _chained() -> SwarmSim:
	var swarm: SwarmSim = _swarm()
	swarm.agro_radius = 10.0
	swarm.chain_radius = 160.0
	swarm.chain_delay = 0.3
	return swarm


func test_wake_chain_wakes_near_sleeper_after_delay() -> void:
	var swarm: SwarmSim = _chained()
	swarm.spawn(Vector2(100, 200), 0, false)
	swarm.spawn(Vector2(220, 200), 0, false)
	swarm.damage(0, 1.0)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(-999, -999), 10)
	assert_int(swarm.awake[1]).is_equal(0)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(-999, -999), 15)
	assert_int(swarm.awake[1]).is_equal(1)


func test_wake_chain_skips_sleeper_beyond_radius() -> void:
	var swarm: SwarmSim = _chained()
	swarm.spawn(Vector2(100, 200), 0, false)
	swarm.spawn(Vector2(400, 200), 0, false)
	swarm.damage(0, 1.0)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(-999, -999), 60)
	assert_int(swarm.awake[1]).is_equal(0)
	assert_int(swarm.chain_pending()).is_equal(0)


func test_wake_chain_spreads_link_by_link() -> void:
	var swarm: SwarmSim = _chained()
	for x: int in [100, 240, 380, 520]:
		swarm.spawn(Vector2(x, 200), 0, false)
	swarm.damage(0, 1.0)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(-999, -999), 90)
	for i: int in 4:
		assert_int(swarm.awake[i]).is_equal(1)


func test_wake_chain_off_at_zero_radius() -> void:
	var swarm: SwarmSim = _chained()
	swarm.chain_radius = 0.0
	swarm.spawn(Vector2(100, 200), 0, false)
	swarm.spawn(Vector2(140, 200), 0, false)
	swarm.damage(0, 1.0)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(-999, -999), 60)
	assert_int(swarm.awake[1]).is_equal(0)
	assert_int(swarm.chain_pending()).is_equal(0)


func test_gunfire_noise_wakes_sleeper_beyond_agro() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.agro_radius = 50.0
	swarm.noise_radius = 500.0
	swarm.spawn(Vector2(100, 200), 0, false)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 200), 1)
	assert_int(swarm.awake[0]).is_equal(1)


func test_no_gunfire_noise_leaves_sleeper_beyond_agro() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.agro_radius = 50.0
	swarm.noise_radius = 0.0
	swarm.spawn(Vector2(100, 200), 0, false)
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 200), 5)
	assert_int(swarm.awake[0]).is_equal(0)


const CRATE := Vector2i(5, 2)


func _crate_grid() -> RoomGrid:
	return RoomGrid.from_rows(
		PackedStringArray(["##########", "#........#", "#....#...#", "#........#", "##########"]),
	)


func _smash_step(overrides: Dictionary, is_crate: bool = true) -> SwarmSim:
	var grid: RoomGrid = _crate_grid()
	var swarm := SwarmSim.new(TestDefs.enemy(overrides), 4, grid.size_pixels())
	swarm.smashable = func(cell: Vector2i) -> bool:
		return is_crate and cell == CRATE
	swarm.spawn(RoomGrid.cell_center(Vector2i(4, 2)))
	swarm.step(1.0 / 60.0, grid, FlowField.new(grid), Vector2(-999, -999), 9.0)
	return swarm


func test_container_bash_enemy_smashes_touching_crate() -> void:
	var swarm: SwarmSim = _smash_step(
		{ "radius": 12.0, "container_bash": 4.0, "contact_damage": 5.0 }
	)
	assert_array(swarm.smash_cells).contains_exactly([CRATE])
	assert_float(swarm.smash_damage[0]).is_equal(20.0)


func test_enemy_without_container_bash_never_smashes() -> void:
	var swarm: SwarmSim = _smash_step({ "radius": 12.0 })
	assert_array(swarm.smash_cells).is_empty()


func test_container_bash_ignores_plain_walls() -> void:
	var swarm: SwarmSim = _smash_step({ "radius": 12.0, "container_bash": 4.0 }, false)
	assert_array(swarm.smash_cells).is_empty()


func test_container_bash_needs_to_touch_the_crate() -> void:
	var swarm: SwarmSim = _smash_step({ "radius": 4.0, "container_bash": 4.0 })
	assert_array(swarm.smash_cells).is_empty()


func test_awake_count_counts_only_awake() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.spawn(Vector2(100, 100), 0, true)
	swarm.spawn(Vector2(140, 100), 0, false)
	swarm.spawn(Vector2(180, 100), 0, true)
	assert_int(swarm.awake_count()).is_equal(2)

# Draft 29: no waking through walls.


func _walled() -> RoomGrid:
	return RoomGrid.from_rows(
		PackedStringArray(
			[
				"####################",
				"#........#.........#",
				"#........#.........#",
				"#........#.........#",
				"####################",
			]
		)
	)


func test_agro_does_not_reach_through_a_wall() -> void:
	var grid: RoomGrid = _walled()
	var field := FlowField.new(grid)
	field.build(Vector2i(7, 2))
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, grid.size_pixels())
	swarm.agro_radius = 300.0
	swarm.spawn(RoomGrid.cell_center(Vector2i(12, 2)), 0, false)
	for t: int in 10:
		swarm.step(1.0 / 60.0, grid, field, RoomGrid.cell_center(Vector2i(7, 2)), 9.0)
	assert_int(swarm.awake[0]).is_equal(0)


func test_agro_by_walking_distance_wakes_in_the_open() -> void:
	var grid: RoomGrid = _walled()
	var field := FlowField.new(grid)
	field.build(Vector2i(2, 2))
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, grid.size_pixels())
	swarm.agro_radius = 300.0
	swarm.spawn(RoomGrid.cell_center(Vector2i(7, 2)), 0, false)
	swarm.step(1.0 / 60.0, grid, field, RoomGrid.cell_center(Vector2i(2, 2)), 9.0)
	assert_int(swarm.awake[0]).is_equal(1)


func test_wake_chain_does_not_cross_a_wall() -> void:
	var grid: RoomGrid = _walled()
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, grid.size_pixels())
	swarm.agro_radius = 1.0
	swarm.chain_radius = 200.0
	swarm.chain_delay = 0.0
	swarm.spawn(RoomGrid.cell_center(Vector2i(8, 2)), 0, false)
	swarm.spawn(RoomGrid.cell_center(Vector2i(11, 2)), 0, false)
	swarm.damage(0, 1.0)
	for t: int in 30:
		swarm.step(1.0 / 60.0, grid, FlowField.new(grid), Vector2(-999, -999), 9.0)
	assert_int(swarm.awake[1]).is_equal(0)


## A big body has an index of its own; both sides must still make room.
func test_step_small_and_big_body_push_each_other_apart() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	var big: int = swarm.add_type(TestDefs.enemy({ "move_speed": 0.0, "radius": 24.0 }))
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(200, 200), big)
	swarm.spawn(Vector2(226, 200))
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 300), 60)
	assert_float(swarm.positions[0].x).is_less(200.0)
	assert_float(swarm.positions[1].x).is_greater(226.0)
	assert_float(swarm.positions[0].distance_to(swarm.positions[1])).is_greater(30.0)


func test_step_big_bodies_side_by_side_push_apart_once() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0, "radius": 20.0 })
	_aim_field_at(Vector2(500, 300))
	swarm.spawn(Vector2(200, 200))
	swarm.spawn(Vector2(210, 200))
	TestDefs.run_swarm(swarm, _grid, _field, Vector2(500, 300), 60)
	var apart: float = swarm.positions[0].distance_to(swarm.positions[1])
	assert_float(apart).is_between(36.0, 41.0)
