extends GdUnitTestSuite

const ROWS := ["########", "#P.D.wO#", "#~.D.rS#", "########"]


func _layout() -> LevelLayout:
	return LevelLayout.parse(PackedStringArray(ROWS))


func test_parse_reads_player_start() -> void:
	assert_vector(_layout().player_start).is_equal(RoomGrid.cell_center(Vector2i(1, 1)))


func test_parse_groups_adjacent_door_cells_into_one_bulkhead() -> void:
	var layout: LevelLayout = _layout()
	assert_int(layout.bulkheads.size()).is_equal(1)
	assert_int(layout.bulkheads[0].size()).is_equal(2)


func test_parse_reads_enemy_placements_by_id() -> void:
	var layout: LevelLayout = _layout()
	assert_array(layout.enemy_ids).is_equal(["swarmer", "spitter"])
	assert_array(Array(layout.used_enemy_ids())).is_equal(["swarmer", "spitter"])


func test_parse_reads_pods_spawns_and_gaps() -> void:
	var layout: LevelLayout = _layout()
	assert_int(layout.pods.size()).is_equal(1)
	assert_int(layout.spawn_points.size()).is_equal(1)
	assert_bool(layout.grid.is_gap(Vector2i(1, 2))).is_true()


func test_parse_pods_face_away_from_the_wall_beside_them() -> void:
	var rows := PackedStringArray(
		["#######", "#P.O..#", "#.....#", "#O....#", "#.....#", "#....O#", "#######"]
	)
	var layout: LevelLayout = LevelLayout.parse(rows)
	assert_array(layout.pod_facings).is_equal([Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT])


func test_parse_pod_with_no_wall_beside_it_has_no_facing() -> void:
	var rows := PackedStringArray(["#####", "#P..#", "#.O.#", "#...#", "#####"])
	assert_array(LevelLayout.parse(rows).pod_facings).is_equal([Vector2.ZERO])


func test_test_level_pods_are_set_into_walls() -> void:
	var layout := LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	for facing: Vector2 in layout.pod_facings:
		assert_bool(facing != Vector2.ZERO).is_true()


func test_test_level_dock_reaches_every_pod() -> void:
	var layout := LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	var field := FlowField.new(layout.grid)
	field.build(RoomGrid.world_to_cell(layout.player_start))
	assert_int(layout.pods.size()).is_equal(2)
	for pod: Vector2 in layout.pods:
		assert_int(field.distance(RoomGrid.world_to_cell(pod))).is_not_equal(FlowField.UNREACHABLE)


func test_test_level_enemies_all_have_data() -> void:
	var layout := LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	for id: String in layout.used_enemy_ids():
		assert_bool(FileAccess.file_exists("res://data/enemies/%s.json" % id)).is_true()


func test_parse_reads_pack_starts_and_waypoints() -> void:
	var layout: LevelLayout = LevelLayout.parse(
		PackedStringArray(["#######", "#PK..k#", "#######"])
	)
	assert_int(layout.pack_starts.size()).is_equal(1)
	assert_vector(layout.waypoint_for(layout.pack_starts[0])).is_equal(
		RoomGrid.cell_center(Vector2i(5, 1))
	)


func test_waypoint_for_without_waypoints_is_start() -> void:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(["#####", "#PK.#", "#####"]))
	assert_vector(layout.waypoint_for(layout.pack_starts[0])).is_equal(layout.pack_starts[0])


func test_waypoint_for_picks_nearest() -> void:
	var layout: LevelLayout = LevelLayout.parse(
		PackedStringArray(["##########", "#Pk.K...k#", "##########"])
	)
	assert_vector(layout.waypoint_for(layout.pack_starts[0])).is_equal(
		RoomGrid.cell_center(Vector2i(2, 1))
	)


func test_parse_reads_new_roster_placements() -> void:
	var layout: LevelLayout = LevelLayout.parse(
		PackedStringArray(["#######", "#PulhN#", "#######"])
	)
	assert_array(Array(layout.used_enemy_ids())).contains_exactly_in_any_order(
		["bloater", "lasso", "howler", "nest"]
	)


func test_test_level_has_nests_packs_and_full_roster() -> void:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	assert_int(layout.pack_starts.size()).is_greater_equal(2)
	assert_array(Array(layout.used_enemy_ids())).contains(["bloater", "lasso", "howler", "nest"])


func test_test_level_has_many_shooters() -> void:
	var layout := LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	assert_int(layout.enemy_ids.count("spitter")).is_greater_equal(30)


func test_horde_mix_includes_spitters() -> void:
	assert_bool(DifficultyDef.new().arrivals.has("spitter")).is_true()


func test_parse_reads_container_cells_by_id() -> void:
	var layout: LevelLayout = LevelLayout.parse(
		PackedStringArray(["#####", "#C.L#", "#..L#", "#####"])
	)
	assert_str(layout.container_cells[Vector2i(1, 1)]).is_equal("crate")
	assert_str(layout.container_cells[Vector2i(3, 1)]).is_equal("locker")
	assert_str(layout.container_cells[Vector2i(3, 2)]).is_equal("locker")
	assert_array(Array(layout.used_container_ids())).is_equal(["crate", "locker"])


func test_parse_container_cells_are_floor_in_the_grid() -> void:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(["###", "#C#", "###"]))
	assert_bool(layout.grid.is_solid(Vector2i(1, 1))).is_false()


func test_test_level_containers_all_place_cleanly() -> void:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	var defs: Dictionary = { }
	for id: String in layout.used_container_ids():
		defs[id] = GameData.container(id)
	var boxes := Containers.new(layout.grid, layout.container_cells, defs)
	assert_array(Array(boxes.problems)).is_empty()
	assert_int(boxes.count()).is_equal(36)


func test_parse_reads_vending_machines_by_id() -> void:
	var layout := LevelLayout.parse(PackedStringArray(["#####", "#GHG#", "#GHG#", "#####"]))
	assert_str(layout.vending_cells[Vector2i(2, 2)]).is_equal("stim")
	assert_str(layout.vending_cells[Vector2i(3, 1)]).is_equal("grenade")
	assert_array(Array(layout.used_vending_ids())).is_equal(["grenade", "stim"])
