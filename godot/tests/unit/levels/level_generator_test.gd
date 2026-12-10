extends GdUnitTestSuite
## The level generator (Stage 4 plan; CLAUDE.md procgen rules): a fixed seed
## gives the same level, every generated level is solvable across a seed
## sweep, and pods, nests, the vault, quest rooms, bulkheads and vents follow
## the plan. Uses the real chunks and generator numbers.

const SWEEP := 300

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()


func _hulk(
	seed_value: int,
	biomes: Array = ["industrial", "science", "flesh"],
	size: Vector2i = Vector2i(7, 5),
	threat: int = 40,
) -> HulkDef:
	return HulkDef.make("Test", PackedStringArray(biomes), size, threat, seed_value)


func _level(
	seed_value: int,
	biomes: Array = ["industrial", "science", "flesh"],
	size: Vector2i = Vector2i(7, 5),
	threat: int = 40,
) -> GeneratedLevel:
	return LevelGenerator.generate(_content, _hulk(seed_value, biomes, size, threat))


## The sweep's hulks: sizes from 3x3 to 10x8, biome blends, threats 0-100.
func _sweep_hulk(k: int) -> HulkDef:
	var all: Array = ["industrial", "science", "flesh"]
	var biomes: Array = [all[k % 3], all[(k + 1) % 3]] if k % 4 != 0 else all
	return _hulk(
		1000 + k * 37,
		biomes,
		Vector2i(3 + k % 8, 3 + floori(k / 8.0) % 6),
		(k * 13) % 101,
	)


## The first level from seed rom on that has a vault (most do).
func _level_with_vault(from: int, threat: int = 40) -> GeneratedLevel:
	for k: int in 50:
		var level: GeneratedLevel = _level(
			from + k,
			["industrial", "science", "flesh"],
			Vector2i(7, 5),
			threat,
		)
		if level.vault.x >= 0:
			return level
	return null


func _count(level: GeneratedLevel, mark: String) -> int:
	var n: int = 0
	for row: String in level.rows():
		n += row.count(mark)
	return n


func test_gen_same_seed_same_level() -> void:
	var a: GeneratedLevel = _level(77)
	var b: GeneratedLevel = _level(77)
	assert_array(Array(a.rows())).is_equal(Array(b.rows()))
	assert_int(a.checksum()).is_equal(b.checksum())
	assert_array(a.pods).is_equal(b.pods)
	assert_dict(a.quest_items).is_equal(b.quest_items)


func test_gen_different_seeds_differ() -> void:
	assert_int(_level(77).checksum()).is_not_equal(_level(78).checksum())


func test_gen_sweep_every_level_solvable() -> void:
	var failed := PackedStringArray()
	for k: int in SWEEP:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		var problems: PackedStringArray = level.problems
		problems.append_array(LevelCheck.problems(level))
		if not problems.is_empty():
			failed.append("hulk %d (seed %d): %s" % [k, level.hulk.level_seed, problems])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func test_gen_sweep_rarely_needs_a_retry() -> void:
	var retries: int = 0
	for k: int in 100:
		retries += 1 if LevelGenerator.generate(_content, _sweep_hulk(k)).attempt > 0 else 0
	assert_int(retries).is_less_equal(10)


func test_gen_level_is_its_slots_times_sixteen_tiles() -> void:
	var level: GeneratedLevel = _level(5, ["industrial", "flesh"], Vector2i(6, 4))
	assert_int(level.width).is_equal(96)
	assert_int(level.height).is_equal(64)
	assert_int(level.rows().size()).is_equal(64)


func test_gen_dock_on_the_west_edge_with_one_start() -> void:
	var level: GeneratedLevel = _level(8)
	assert_int(level.dock.x).is_equal(0)
	assert_str(level.kinds[level.dock]).is_equal(GeneratedLevel.DOCK)
	assert_int(_count(level, "P")).is_equal(1)


func test_gen_pods_counted_by_size_and_never_in_the_dock() -> void:
	var level: GeneratedLevel = _level(12, ["industrial", "science", "flesh"], Vector2i(8, 6))
	assert_int(level.pods.size()).is_equal(_content.gen.pods_for(level.room_count()))
	assert_bool(level.pods.has(level.dock)).is_false()
	assert_int(_count(level, "O")).is_equal(level.pods.size())


func test_gen_pods_are_distinct_rooms() -> void:
	var level: GeneratedLevel = _level(12, ["industrial", "science", "flesh"], Vector2i(8, 6))
	for pod: Vector2i in level.pods:
		assert_int(level.pods.count(pod)).is_equal(1)


func test_gen_nests_follow_base_threat() -> void:
	var calm: GeneratedLevel = _level(30, ["flesh", "science"], Vector2i(8, 6), 0)
	var hot: GeneratedLevel = _level(30, ["flesh", "science"], Vector2i(8, 6), 100)
	assert_int(calm.nests.size()).is_equal(_content.gen.nests_for(0))
	assert_int(hot.nests.size()).is_equal(_content.gen.nests_for(100))
	assert_int(_count(hot, "N")).is_equal(hot.nests.size())


func test_gen_nests_keep_their_distance_from_the_dock() -> void:
	var level: GeneratedLevel = _level(31, ["flesh", "industrial"], Vector2i(8, 6), 100)
	var dist: Dictionary[Vector2i, int] = level.graph.distances([level.dock])
	for nest: Vector2i in level.nests:
		assert_int(dist[nest]).is_greater_equal(_content.gen.nest_min_distance)


func test_gen_vault_is_a_dead_end_behind_a_bit_door() -> void:
	var level: GeneratedLevel = _level_with_vault(40)
	assert_object(level).is_not_null()
	assert_int(level.graph.degree(level.vault)).is_equal(1)
	var dir: String = level.graph.walked_dirs(level.vault)[0]
	assert_str(level.graph.edge(level.vault, dir)).is_equal(SlotGraph.BIT)
	assert_int(_count(level, "B")).is_equal(ChunkDef.DOOR_WIDTH)


func test_gen_vault_holds_no_sleepers() -> void:
	var level: GeneratedLevel = _level_with_vault(40, 100)
	var origin: Vector2i = level.vault * ChunkDef.SLOT
	for y: int in ChunkDef.SLOT:
		for x: int in ChunkDef.SLOT:
			assert_bool(LevelLayout.ENEMY_CHARS.has(level.char_at(origin + Vector2i(x, y)))).is_false()


func test_gen_quest_room_placed_when_its_biome_is_in_the_hulk() -> void:
	var level: GeneratedLevel = _level(50, ["industrial", "flesh"])
	assert_bool(level.quest_rooms.has("recover_flight_recorder")).is_true()
	assert_array(level.quest_items.values()).contains_exactly(["flight_recorder"])
	var cell: Vector2i = level.quest_items.keys()[0]
	assert_vector(GeneratedLevel.slot_of(cell)).is_equal(
		level.quest_rooms["recover_flight_recorder"]
	)


func test_gen_no_quest_room_without_its_biome() -> void:
	var level: GeneratedLevel = _level(50, ["science", "flesh"])
	assert_bool(level.quest_rooms.is_empty()).is_true()
	assert_bool(level.quest_items.is_empty()).is_true()


func test_gen_zone_borders_get_bulkheads() -> void:
	var level: GeneratedLevel = _level(60)
	for slot: Vector2i in level.graph.slots:
		for dir: String in ["E", "S"]:
			var other: Vector2i = slot + SlotGraph.DIRS[dir]
			if level.graph.edge(slot, dir) == SlotGraph.OPEN:
				assert_str(level.biome_of[slot]).is_equal(level.biome_of[other])


func test_gen_every_biome_of_the_hulk_gets_rooms() -> void:
	var level: GeneratedLevel = _level(61)
	for biome: String in ["industrial", "science", "flesh"]:
		assert_bool(level.biome_of.values().has(biome)).is_true()


func test_gen_vent_tiles_are_vents() -> void:
	for k: int in 10:
		var level: GeneratedLevel = _level(70 + k)
		for cell: Vector2i in level.vent_cells:
			assert_str(level.char_at(cell)).is_equal("v")


func test_gen_no_spots_left_in_the_tiles() -> void:
	var level: GeneratedLevel = _level(80)
	for mark: String in ["e", "n", "c", "m", "s", "Q"]:
		assert_int(_count(level, mark)).is_equal(0)


func test_gen_every_slot_has_a_chunk_of_its_biome() -> void:
	var level: GeneratedLevel = _level(81)
	for slot: Vector2i in level.graph.slots:
		var id: String = level.chunk_at[slot]
		var chunk: ChunkDef = _content.chunks.filter(
			func(c: ChunkDef) -> bool:
				return c.id == id,
		)[0]
		assert_bool(chunk.biomes.has(level.biome_of[slot])).is_true()


func test_gen_rows_parse_into_a_layout() -> void:
	var level: GeneratedLevel = _level_with_vault(90)
	var layout: LevelLayout = LevelLayout.parse(level.rows())
	assert_int(layout.pods.size()).is_equal(level.pods.size())
	assert_int(layout.bit_doors.size()).is_equal(1)
	assert_int(layout.vent_cells.size()).is_equal(level.vent_cells.size())
	assert_bool(layout.player_start != Vector2.ZERO).is_true()


func test_gen_failed_build_reports_problems() -> void:
	var content := LevelContent.new()
	content.gen = GenDef.new()
	content.gen.attempts = 2
	content.biomes["industrial"] = _content.biomes["industrial"]
	var level: GeneratedLevel = LevelGenerator.generate(content, _hulk(1, ["industrial"]))
	assert_bool(level.problems.is_empty()).is_false()
	assert_int(level.attempt).is_equal(1)


func test_level_check_solvable_level_has_no_problems() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["#######", "#P...O#", "#######"]))
	assert_array(Array(LevelCheck.problems(level))).is_empty()


func test_level_check_pod_behind_a_gap_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["#######", "#P.~.O#", "#######"]))
	assert_str("\n".join(LevelCheck.problems(level))).contains(
		"pod at (5, 1) is not reachable on foot"
	)


func test_level_check_pod_behind_a_shut_bit_door_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["#######", "#P.B.O#", "#######"]))
	assert_str("\n".join(LevelCheck.problems(level))).contains("not reachable on foot")


func test_level_check_pod_behind_a_crate_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["#######", "#P.C.O#", "#######"]))
	assert_str("\n".join(LevelCheck.problems(level))).contains("not reachable on foot")


func test_level_check_no_start_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["#####", "#..O#", "#####"]))
	assert_str("\n".join(LevelCheck.problems(level))).contains("needs one dock start")


func test_level_check_no_pod_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["#####", "#P..#", "#####"]))
	assert_str("\n".join(LevelCheck.problems(level))).contains("has no pod")


func test_level_check_sealed_floor_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["########", "#P.O#..#", "########"]))
	assert_str("\n".join(LevelCheck.problems(level))).contains("tile (5, 1) is sealed off")


func test_level_check_floor_behind_a_vent_is_not_sealed() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["########", "#P.Ov..#", "########"]))
	assert_array(Array(LevelCheck.problems(level))).is_empty()


func test_level_check_unreachable_quest_item_is_reported() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["########", "#P.Ov..#", "########"]))
	level.quest_items[Vector2i(6, 1)] = "flight_recorder"
	assert_str("\n".join(LevelCheck.problems(level))).contains(
		"quest item at (6, 1) is not reachable"
	)
