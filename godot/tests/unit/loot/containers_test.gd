extends GdUnitTestSuite

# Room 9x6: crate at (2,2), locker at (5,1)-(5,2).
const ROWS := ["#########", "#....L..#", "#.C..L..#", "#.......#", "#.......#", "#########"]

var _layout: LevelLayout
var _grid: RoomGrid
var _boxes: Containers


func _defs() -> Dictionary:
	var crate := ContainerDef.from_dict(
		{ "id": "crate", "hp": 40.0, "width": 1, "height": 1, "loot": "crate", "debris": 4 }
	)
	var locker := ContainerDef.from_dict(
		{ "id": "locker", "hp": 120.0, "width": 1, "height": 2, "loot": "locker", "debris": 6 }
	)
	return { "crate": crate, "locker": locker }


func before_test() -> void:
	_layout = LevelLayout.parse(PackedStringArray(ROWS))
	_grid = _layout.grid
	_boxes = Containers.new(_grid, _layout.container_cells, _defs())


func _crate() -> int:
	return _boxes.index_at(Vector2i(2, 2))


func _locker() -> int:
	return _boxes.index_at(Vector2i(5, 1))


func test_containers_placed_one_per_footprint() -> void:
	assert_int(_boxes.count()).is_equal(2)
	assert_array(Array(_boxes.problems)).is_empty()


func test_containers_locker_owns_both_cells() -> void:
	assert_int(_boxes.index_at(Vector2i(5, 2))).is_equal(_locker())
	assert_that(_boxes.bounds(_locker())).is_equal(Rect2(160, 32, 32, 64))


func test_containers_intact_cells_are_solid() -> void:
	assert_bool(_grid.is_solid(Vector2i(2, 2))).is_true()
	assert_bool(_grid.is_solid(Vector2i(5, 1))).is_true()
	assert_bool(_grid.is_solid(Vector2i(5, 2))).is_true()
	assert_bool(_grid.blocks(Vector2i(2, 2), true)).is_true()
	assert_bool(_grid.blocks(Vector2i(2, 2), false)).is_true()


func test_containers_intact_cell_has_no_door_cost() -> void:
	assert_int(_grid.door_cost(Vector2i(2, 2))).is_equal(0)


func test_containers_damage_under_hp_reports_hit_not_break() -> void:
	assert_bool(_boxes.damage(_crate(), 39.0)).is_false()
	assert_bool(_boxes.is_broken(_crate())).is_false()
	assert_array(_boxes.event_ids).is_equal([&"container_hit"])
	assert_bool(_boxes.changed).is_false()


func test_containers_damage_to_zero_breaks_once() -> void:
	assert_bool(_boxes.damage(_crate(), 40.0, Vector2.RIGHT)).is_true()
	assert_bool(_boxes.damage(_crate(), 40.0)).is_false()
	assert_array(Array(_boxes.broken)).is_equal([_crate()])
	assert_array(_boxes.event_ids).is_equal([&"container_break"])
	assert_vector(_boxes.broken_directions[0]).is_equal(Vector2.RIGHT)


func test_containers_overkill_clamps_hp_to_zero() -> void:
	_boxes.damage(_crate(), 500.0)
	assert_float(_boxes.hp[_crate()]).is_equal(0.0)


func test_containers_zero_or_negative_damage_ignored() -> void:
	assert_bool(_boxes.damage(_crate(), 0.0)).is_false()
	assert_bool(_boxes.damage(_crate(), -5.0)).is_false()
	assert_float(_boxes.hp[_crate()]).is_equal(40.0)
	assert_array(_boxes.event_ids).is_empty()


func test_containers_bad_index_ignored() -> void:
	assert_bool(_boxes.damage(-1, 50.0)).is_false()
	assert_bool(_boxes.damage(99, 50.0)).is_false()


func test_containers_break_opens_cells_and_flags_change() -> void:
	_boxes.damage(_locker(), 120.0)
	assert_bool(_grid.is_solid(Vector2i(5, 1))).is_false()
	assert_bool(_grid.is_solid(Vector2i(5, 2))).is_false()
	assert_bool(_grid.blocks(Vector2i(5, 2), true)).is_false()
	assert_bool(_boxes.changed).is_true()
	assert_bool(_grid.is_solid(Vector2i(2, 2))).is_true()


func test_containers_damage_at_finds_cell_from_world() -> void:
	var hit: int = _boxes.damage_at(Vector2(180, 90), 10.0)
	assert_int(hit).is_equal(_locker())
	assert_float(_boxes.hp[_locker()]).is_equal(110.0)


func test_containers_damage_at_floor_or_broken_is_minus_one() -> void:
	assert_int(_boxes.damage_at(Vector2(40, 40), 10.0)).is_equal(-1)
	_boxes.damage(_crate(), 40.0)
	assert_int(_boxes.damage_at(_boxes.centre(_crate()), 10.0)).is_equal(-1)


func test_containers_arc_hits_container_in_front_within_reach() -> void:
	var origin := Vector2(_boxes.bounds(_crate()).position.x - 20.0, 80.0)
	assert_int(_boxes.damage_arc(origin, Vector2.RIGHT, 40.0, 110.0, 8.0)).is_equal(1)
	assert_float(_boxes.hp[_crate()]).is_equal(32.0)


func test_containers_arc_misses_container_behind() -> void:
	var origin := Vector2(_boxes.bounds(_crate()).position.x - 20.0, 80.0)
	assert_int(_boxes.damage_arc(origin, Vector2.LEFT, 40.0, 110.0, 8.0)).is_equal(0)


func test_containers_arc_misses_container_out_of_reach() -> void:
	var origin := Vector2(_boxes.bounds(_crate()).position.x - 60.0, 80.0)
	assert_int(_boxes.damage_arc(origin, Vector2.RIGHT, 40.0, 110.0, 8.0)).is_equal(0)


func test_containers_circle_hits_every_container_it_overlaps() -> void:
	var between := Vector2(128, 72)
	assert_int(_boxes.damage_circle(between, 72.0, 60.0)).is_equal(2)
	assert_bool(_boxes.is_broken(_crate())).is_true()
	assert_float(_boxes.hp[_locker()]).is_equal(60.0)


func test_containers_circle_skips_broken_and_far() -> void:
	_boxes.damage(_crate(), 40.0)
	assert_int(_boxes.damage_circle(Vector2(30, 160), 10.0, 60.0)).is_equal(0)
	assert_int(_boxes.damage_circle(_boxes.centre(_crate()), 30.0, 60.0)).is_equal(0)


func test_containers_clear_events_empties_queues() -> void:
	_boxes.damage(_crate(), 40.0)
	_boxes.clear_events()
	assert_array(_boxes.event_ids).is_empty()
	assert_int(_boxes.broken.size()).is_equal(0)


func test_containers_locker_with_one_cell_is_a_problem() -> void:
	var layout := LevelLayout.parse(PackedStringArray(["#####", "#.L.#", "#...#", "#####"]))
	var boxes := Containers.new(layout.grid, layout.container_cells, _defs())
	assert_int(boxes.count()).is_equal(0)
	assert_int(boxes.problems.size()).is_equal(1)
	assert_bool(layout.grid.is_solid(Vector2i(2, 1))).is_false()


func test_containers_unknown_kind_is_a_problem() -> void:
	var cells: Dictionary[Vector2i, String] = { Vector2i(1, 1): "barrel" }
	var boxes := Containers.new(TestDefs.open_grid(4, 4), cells, _defs())
	assert_int(boxes.count()).is_equal(0)
	assert_str(boxes.problems[0]).contains("barrel")


func test_containers_flow_field_routes_round_intact_and_through_broken() -> void:
	var rows := PackedStringArray(["#######", "#..#..#", "#..C..#", "#..#..#", "#######"])
	var layout := LevelLayout.parse(rows)
	var boxes := Containers.new(layout.grid, layout.container_cells, _defs())
	var field := FlowField.new(layout.grid)
	field.build(Vector2i(5, 2))
	assert_int(field.distance(Vector2i(1, 2))).is_equal(FlowField.UNREACHABLE)
	boxes.damage(0, 40.0)
	field.build(Vector2i(5, 2))
	assert_int(field.distance(Vector2i(1, 2))).is_less(FlowField.UNREACHABLE)
