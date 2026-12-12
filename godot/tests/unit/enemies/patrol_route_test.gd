extends GdUnitTestSuite
## PatrolRoute (playtest bug 2026-12-11: packs walked straight at their turn
## point and piled up against the wall between rooms).

const RADIUS := 10.0


func _grid(rows: Array[String]) -> RoomGrid:
	return RoomGrid.from_rows(PackedStringArray(rows))


func _assert_walkable(grid: RoomGrid, route: PackedVector2Array) -> void:
	for k: int in route.size() - 1:
		assert_bool(PatrolRoute.clear_line(grid, route[k], route[k + 1], RADIUS)) \
				.override_failure_message("leg %d %s -> %s crosses a wall"
		% [k, route[k], route[k + 1]]) \
				.is_true()


func test_patrol_route_open_floor_is_a_straight_line() -> void:
	var grid := _grid(["##########", "#........#", "#........#", "#........#", "##########"])
	var route := PatrolRoute.find(grid, Vector2(48, 80), Vector2(272, 80), RADIUS)
	assert_array(Array(route)).is_equal([Vector2(48, 80), Vector2(272, 80)])


func test_patrol_route_goes_round_a_wall() -> void:
	var grid := _grid(["##########", "#...#....#", "#...#....#", "#........#", "##########"])
	var route := PatrolRoute.find(grid, Vector2(48, 48), Vector2(240, 48), RADIUS)
	assert_int(route.size()).is_greater(2)
	assert_vector(route[0]).is_equal(Vector2(48, 48))
	assert_vector(route[-1]).is_equal(Vector2(240, 48))
	_assert_walkable(grid, route)


func test_patrol_route_goes_round_a_gap() -> void:
	var grid := _grid(["##########", "#...~....#", "#...~....#", "#........#", "##########"])
	var route := PatrolRoute.find(grid, Vector2(48, 48), Vector2(240, 48), RADIUS)
	assert_int(route.size()).is_greater(2)
	for k: int in route.size():
		assert_bool(grid.is_gap(RoomGrid.world_to_cell(route[k]))).is_false()


func test_patrol_route_no_way_through_stays() -> void:
	var grid := _grid(["##########", "#...#....#", "#...#....#", "#...#....#", "##########"])
	var route := PatrolRoute.find(grid, Vector2(48, 48), Vector2(240, 48), RADIUS)
	assert_array(Array(route)).is_equal([Vector2(48, 48)])


func test_patrol_route_same_cell_is_start_and_goal() -> void:
	var grid := _grid(["#####", "#...#", "#####"])
	var route := PatrolRoute.find(grid, Vector2(44, 48), Vector2(52, 48), RADIUS)
	assert_vector(route[0]).is_equal(Vector2(44, 48))
	assert_vector(route[-1]).is_equal(Vector2(52, 48))


## Every pack in generated levels gets a route to its turn point, and each
## leg is walkable.
func test_patrol_route_sweep_every_pack_finds_its_waypoint() -> void:
	var content: LevelContent = GameData.level_content()
	var failed := PackedStringArray()
	var packs: int = 0
	for k: int in 60:
		var hulk := HulkDef.make(
			"Test",
			PackedStringArray(["industrial", "science", "flesh"]),
			Vector2i(4 + k % 5, 3 + k % 4),
			DifficultyDef.of_danger(60),
			500 + k * 11,
		)
		var layout := LevelLayout.parse(LevelGenerator.generate(content, hulk).rows())
		for start: Vector2 in layout.pack_starts:
			packs += 1
			var goal: Vector2 = layout.waypoint_for(start)
			var route := PatrolRoute.find(layout.grid, start, goal, RADIUS)
			if route[-1] != goal:
				failed.append("level %d: pack at %s has no route to %s" % [k, start, goal])
				continue
			for leg: int in route.size() - 1:
				if not PatrolRoute.clear_line(layout.grid, route[leg], route[leg + 1], RADIUS):
					failed.append("level %d: pack at %s leg %d crosses a wall" % [k, start, leg])
	assert_int(packs).is_greater(20)
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()
