extends GdUnitTestSuite

# Corridor 7 wide, 3 high; bulkhead: column x = 3 (cells (3,1)).
var _grid: RoomGrid
var _def: RaidDef
var _doors: Bulkheads


func before_test() -> void:
	_grid = RoomGrid.from_rows(PackedStringArray(["#########", "#.......#", "#########"]))
	_def = RaidDef.new()
	_def.bulkhead_hp = 100.0
	_def.bulkhead_cost_per_hp = 0.1
	_def.bulkhead_reach = 64.0
	var groups: Array[Array] = [[Vector2i(4, 1)]]
	_doors = Bulkheads.new(_grid, _def, groups)


func _door_pos() -> Vector2:
	return RoomGrid.cell_center(Vector2i(4, 1))


func _close() -> bool:
	return _doors.toggle_nearest(_door_pos() + Vector2(-40, 0), null, Vector2(-999, -999), 9.0)


func test_toggle_nearest_closes_open_bulkhead_with_cost() -> void:
	assert_bool(_close()).is_true()
	assert_int(_doors.states[0]).is_equal(Bulkheads.State.CLOSED)
	assert_bool(_grid.is_solid(Vector2i(4, 1))).is_true()
	assert_int(_grid.door_cost(Vector2i(4, 1))).is_equal(11)
	assert_bool(_doors.changed).is_true()
	assert_array(_doors.event_ids).contains([&"bulkhead_close"])


func test_toggle_nearest_twice_opens_again() -> void:
	_close()
	_close()
	assert_int(_doors.states[0]).is_equal(Bulkheads.State.OPEN)
	assert_bool(_grid.is_solid(Vector2i(4, 1))).is_false()
	assert_array(_doors.event_ids).contains([&"bulkhead_open"])


func test_toggle_nearest_out_of_reach_does_nothing() -> void:
	assert_bool(_doors.toggle_nearest(_door_pos() + Vector2(-200, 0), null, Vector2.ZERO, 9.0)).is_false()


func test_toggle_closing_on_player_is_refused() -> void:
	assert_bool(_doors.toggle_nearest(_door_pos(), null, _door_pos(), 9.0)).is_false()
	assert_int(_doors.states[0]).is_equal(Bulkheads.State.OPEN)
	assert_array(_doors.event_ids).contains([&"bulkhead_blocked"])


func test_toggle_closing_on_enemy_is_refused() -> void:
	var swarm := SwarmSim.new(TestDefs.enemy(), 4, _grid.size_pixels())
	swarm.spawn(_door_pos())
	swarm.reindex()
	assert_bool(
		_doors.toggle_nearest(_door_pos() + Vector2(-40, 0), swarm, Vector2(-999, -999), 9.0)
	).is_false()


func test_damage_closed_bulkhead_loses_hp_with_hit_event() -> void:
	_close()
	_doors.damage(0, 30.0)
	assert_float(_doors.hp[0]).is_equal(70.0)
	assert_array(_doors.event_ids).contains([&"bulkhead_hit"])


func test_damage_to_zero_breaks_and_opens_for_good() -> void:
	_close()
	_doors.damage(0, 150.0)
	assert_int(_doors.states[0]).is_equal(Bulkheads.State.BROKEN)
	assert_bool(_grid.is_solid(Vector2i(4, 1))).is_false()
	assert_array(_doors.event_ids).contains([&"bulkhead_break"])
	assert_bool(_close()).is_false()


func test_damage_lowers_field_cost_as_hp_drops() -> void:
	_close()
	_doors.changed = false
	_doors.damage(0, 50.0)
	assert_int(_grid.door_cost(Vector2i(4, 1))).is_equal(6)
	assert_bool(_doors.changed).is_true()


func test_damage_open_bulkhead_is_ignored() -> void:
	_doors.damage(0, 30.0)
	assert_float(_doors.hp[0]).is_equal(100.0)


func test_index_at_maps_cells_to_bulkheads() -> void:
	assert_int(_doors.index_at(Vector2i(4, 1))).is_equal(0)
	assert_int(_doors.index_at(Vector2i(2, 1))).is_equal(-1)


func test_swarm_enemy_pressing_closed_bulkhead_bashes_it() -> void:
	_close()
	var field := FlowField.new(_grid)
	var player: Vector2 = RoomGrid.cell_center(Vector2i(7, 1))
	field.build(Vector2i(7, 1))
	var swarm := SwarmSim.new(
		TestDefs.enemy({ "move_speed": 80.0, "bulkhead_bash": 4.0, "contact_damage": 5.0 }),
		4,
		_grid.size_pixels(),
	)
	swarm.spawn(RoomGrid.cell_center(Vector2i(2, 1)))
	for t: int in 60:
		swarm.step(1.0 / 60.0, _grid, field, player, 9.0)
	assert_array(swarm.bash_cells).contains([Vector2i(4, 1)])
	assert_float(swarm.bash_damage[0]).is_equal(20.0)


func test_bounds_covers_every_cell_of_a_bulkhead() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["####", "#..#", "#..#", "####"]))
	var groups: Array[Array] = [[Vector2i(1, 1), Vector2i(1, 2)]]
	var doors := Bulkheads.new(grid, _def, groups)
	assert_that(doors.bounds(0)).is_equal(Rect2(32, 32, 32, 64))
