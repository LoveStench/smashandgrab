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
