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
	danger: int = 40,
) -> HulkDef:
	return HulkDef.make(
		"Test",
		PackedStringArray(biomes),
		size,
		DifficultyDef.of_danger(danger),
		seed_value,
	)


func _level(
	seed_value: int,
	biomes: Array = ["industrial", "science", "flesh"],
	size: Vector2i = Vector2i(7, 5),
	danger: int = 40,
) -> GeneratedLevel:
	return LevelGenerator.generate(_content, _hulk(seed_value, biomes, size, danger))


## The sweep's hulks: sizes from 3x3 to 10x8, biome blends, dangers 0-100.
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
func _level_with_vault(from: int, danger: int = 40) -> GeneratedLevel:
	for k: int in 50:
		var level: GeneratedLevel = _level(
			from + k,
			["industrial", "science", "flesh"],
			Vector2i(7, 5),
			danger,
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


## Draft 40: a life pod is at the end of a dead end with nothing to shut the
## horde out, so it can only come from one way.
func test_gen_sweep_pods_are_dead_ends_with_an_open_way_in() -> void:
	var failed := PackedStringArray()
	for k: int in 100:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		for pod: Vector2i in level.pods:
			var edges: Array[String] = []
			for dir: String in SlotGraph.DIRS:
				if not level.graph.edge(pod, dir).is_empty():
					edges.append(level.graph.edge(pod, dir))
			if edges != [SlotGraph.OPEN]:
				failed.append("hulk %d pod %s: %s" % [k, pod, edges])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func test_gen_pods_are_set_into_a_wall_facing_the_way_in() -> void:
	for k: int in 30:
		var level: GeneratedLevel = _level(600 + k)
		var layout: LevelLayout = LevelLayout.parse(level.rows())
		for i: int in layout.pods.size():
			var slot: Vector2i = GeneratedLevel.slot_of(RoomGrid.world_to_cell(layout.pods[i]))
			var way_in: String = level.graph.walked_dirs(slot)[0]
			assert_vector(layout.pod_facings[i]).is_equal(Vector2(SlotGraph.DIRS[way_in]))


func test_gen_pods_have_sleepers_on_the_approach() -> void:
	var sleepers: int = 0
	for k: int in 20:
		var level: GeneratedLevel = _level(640 + k)
		for pod: Vector2i in level.pods:
			for y: int in ChunkDef.SLOT:
				for x: int in ChunkDef.SLOT:
					var mark: String = level.char_at(pod * ChunkDef.SLOT + Vector2i(x, y))
					sleepers += 1 if LevelLayout.ENEMY_CHARS.has(mark) else 0
	assert_int(sleepers).is_greater(20)


func test_gen_nests_follow_the_size_and_the_difficulty() -> void:
	var calm: GeneratedLevel = _level(30, ["flesh", "science"], Vector2i(8, 6), 0)
	var hot: GeneratedLevel = _level(30, ["flesh", "science"], Vector2i(8, 6), 100)
	assert_int(calm.nests.size()).is_equal(_content.gen.nests_for(0, calm.room_count()))
	assert_int(hot.nests.size()).is_equal(_content.gen.nests_for(100, hot.room_count()))
	assert_int(_count(hot, "N")).is_equal(hot.nests.size())


func test_nests_for_a_big_hulk_are_more_and_danger_still_counts() -> void:
	var gen := GenDef.new()
	assert_int(gen.nests_for(10, 66)).is_equal(11)
	assert_int(gen.nests_for(100, 12)).is_equal(gen.nests_at_hundred)
	assert_int(gen.nests_for(0, 0)).is_equal(gen.nests_at_zero)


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


## Ground blockers for the width rule in a built level: wall, gap, the
## vending machines (both cells) and the biome props, which stay solid once
## broken (Draft 47); outside the level counts as wall.
static func _ground_blocks(level: GeneratedLevel, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= level.width or cell.y >= level.height:
		return true
	return ("#~AHG" + "".join(LevelLayout.PROP_CHARS.keys())).contains(level.char_at(cell))


## One-tile spots (passages, notches, vents, bulkhead doorways) in a level.
static func _pinches(level: GeneratedLevel) -> Array[Vector2i]:
	var blocks := func(cell: Vector2i) -> bool:
		return _ground_blocks(level, cell)
	var found: Array[Vector2i] = []
	for y: int in level.height:
		for x: int in level.width:
			var cell := Vector2i(x, y)
			if not blocks.call(cell) and ChunkDef.is_pinched(cell, blocks):
				found.append(cell)
	return found


func test_gen_sweep_no_one_tile_passages() -> void:
	var failed := PackedStringArray()
	for k: int in 120:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		var pinches: Array[Vector2i] = _pinches(level)
		if not pinches.is_empty():
			failed.append("hulk %d: %d one-tile cells, first %s" % [k, pinches.size(), pinches[0]])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


## Bug (Draft 40 test run): a bulkhead between two slots of one big room stood
## in the middle of its floor and pinched it.
func test_gen_big_rooms_have_no_bulkhead_inside() -> void:
	var inner_edges: int = 0
	for k: int in 60:
		var level: GeneratedLevel = _level(700 + k)
		for slot: Vector2i in level.graph.slots:
			for dir: String in ["E", "S"]:
				var other: Vector2i = slot + SlotGraph.DIRS[dir]
				if level.graph.edge(slot, dir) != SlotGraph.BULKHEAD:
					continue
				if level.origin_of[slot] != level.origin_of[other]:
					continue
				inner_edges += 1
				for cell: Vector2i in ChunkDef.doorway(dir, 0, ChunkDef.SLOT, ChunkDef.SLOT):
					var at: Vector2i = GeneratedLevel.tile_of(slot, cell)
					assert_str(level.char_at(at)).is_not_equal("D")
	assert_int(inner_edges).is_greater(0)


func test_gen_bulkhead_doorways_are_two_tiles_wide() -> void:
	var seen: int = 0
	for k: int in 10:
		var layout := LevelLayout.parse(_level(300 + k).rows())
		for cells: Array in layout.bulkheads:
			assert_int(cells.size()).is_equal(2)
			seen += 1
	assert_int(seen).is_greater(0)


func test_gen_bulkhead_door_width_follows_the_data() -> void:
	var wide: LevelContent = GameData.level_content()
	wide.gen.bulkhead_door_width = 4
	var hulk: HulkDef = _hulk(300)
	var layout := LevelLayout.parse(LevelGenerator.generate(wide, hulk).rows())
	assert_bool(layout.bulkheads.is_empty()).is_false()
	for cells: Array in layout.bulkheads:
		assert_int(cells.size()).is_equal(4)


func test_gen_vents_are_two_tiles_wide() -> void:
	var vents: int = 0
	for k: int in 20:
		var level: GeneratedLevel = _level(320 + k)
		var blocks := func(cell: Vector2i) -> bool:
			return _ground_blocks(level, cell)
		for cell: Vector2i in level.vent_cells:
			vents += 1
			assert_bool(ChunkDef.is_pinched(cell, blocks)) \
					.override_failure_message("vent at %s in level %d is one tile wide"
			% [cell, 320 + k]) \
					.is_false()
	assert_int(vents).is_greater(0)


## Sleeper counts by enemy id over some danger-40 levels (packs and nests aside).
func _sleeper_counts(levels: int) -> Dictionary:
	var counts: Dictionary = { }
	for k: int in levels:
		var layout := LevelLayout.parse(_level(400 + k).rows())
		for id: String in layout.enemy_ids:
			if id != "nest":
				counts[id] = counts.get(id, 0) + 1
	return counts


func test_gen_sleeper_mix_is_mostly_swarmers_and_few_brutes() -> void:
	var counts: Dictionary = _sleeper_counts(30)
	var total: int = 0
	for id: String in counts:
		total += counts[id]
	assert_float(float(counts.get("swarmer", 0)) / total).is_greater_equal(0.65)
	assert_float(float(counts.get("brute", 0)) / total).is_less_equal(0.03)


func test_gen_sleeper_caps_hold_in_every_level() -> void:
	for k: int in 40:
		var level: GeneratedLevel = _level(500 + k, ["industrial", "flesh"], Vector2i(8, 6), 100)
		assert_int(_count(level, "h")).is_less_equal(_content.gen.sleeper_cap("howler"))
		assert_int(_count(level, "b")).is_less_equal(_content.gen.sleeper_cap("brute"))


func test_gen_sleepers_never_past_the_level_max() -> void:
	for k: int in 10:
		var level: GeneratedLevel = _level(
			600 + k,
			["industrial", "science", "flesh"],
			Vector2i(10, 8),
			100,
		)
		var layout := LevelLayout.parse(level.rows())
		var sleepers: int = layout.enemy_ids.size() - layout.enemy_ids.count("nest")
		assert_int(sleepers).is_less_equal(_content.gen.sleepers_max)
		assert_int(sleepers).is_greater(_content.gen.sleepers_max / 2)


func test_gen_density_is_in_the_target_band() -> void:
	# Draft 28: about 3x the Stage 4 density (2 enemies per 100 floor tiles),
	# under the test level's 15 because generated levels are twice its size.
	var enemies: int = 0
	var floor_tiles: int = 0
	for k: int in 20:
		var layout := LevelLayout.parse(_level(700 + k).rows())
		enemies += layout.enemy_ids.size()
		for y: int in layout.grid.height:
			for x: int in layout.grid.width:
				floor_tiles += 0 if layout.grid.blocks(Vector2i(x, y), true) else 1
	var per_hundred: float = 100.0 * enemies / floor_tiles
	assert_float(per_hundred).is_between(3.5, 9.0)


func test_gen_lockers_never_touch_another_locker() -> void:
	var lockers: int = 0
	for k: int in 30:
		var level: GeneratedLevel = _level(800 + k)
		for y: int in level.height:
			for x: int in level.width:
				if level.char_at(Vector2i(x, y)) != "L":
					continue
				lockers += 1
				for step: Vector2i in SpotFiller.AROUND:
					assert_str(level.char_at(Vector2i(x, y) + step)) \
							.override_failure_message("lockers touch at %s in level %d"
					% [Vector2i(x, y), 800 + k]) \
							.is_not_equal("L")
	assert_int(lockers).is_greater(0)


## Draft 42 (owner): pods sit only on exterior walls, so no room lies behind
## the wall the pod is set into.
func test_gen_sweep_pods_are_on_the_hull() -> void:
	var failed := PackedStringArray()
	for k: int in 100:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		for pod: Vector2i in level.pods:
			var way_in: String = level.graph.walked_dirs(pod)[0]
			var behind: Vector2i = pod + SlotGraph.DIRS[SlotGraph.OPPOSITE[way_in]]
			if level.graph.has(behind):
				failed.append("hulk %d pod %s has room %s behind it" % [k, pod, behind])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


func test_gen_sweep_every_level_has_its_pods() -> void:
	var failed := PackedStringArray()
	for k: int in 100:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		var wanted: int = _content.gen.pods_for(level.room_count())
		if level.pods.size() < wanted:
			failed.append("hulk %d: %d of %d pods" % [k, level.pods.size(), wanted])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


## Draft 45: the event hulk (12 by 8, every biome) builds and is solvable.
func test_gen_sweep_event_hulks_are_solvable_with_every_biome() -> void:
	var failed := PackedStringArray()
	var def: OfferDef = GameData.offer()
	for k: int in 12:
		var hulk: HulkDef = HulkOffer.event_hulk(_content, def, 5000 + k * 41)
		var level: GeneratedLevel = LevelGenerator.generate(_content, hulk)
		if not level.problems.is_empty():
			failed.append("event %d: %s" % [k, level.problems])
			continue
		var seen: Dictionary[String, bool] = { }
		for slot: Vector2i in level.graph.slots:
			seen[level.biome_of[slot]] = true
		if seen.size() != _content.implemented_biomes().size():
			failed.append("event %d: biomes %s" % [k, seen.keys()])
	assert_array(Array(failed)).override_failure_message("\n".join(failed)).is_empty()


## Props (Draft 47) turn up across a sweep, in every implemented biome, and
## each stands whole (its char on every cell of its footprint).
func test_gen_sweep_places_biome_props() -> void:
	var by_biome: Dictionary = { }
	for k: int in 40:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		for y: int in level.height:
			for x: int in level.width:
				var ch: String = level.char_at(Vector2i(x, y))
				if LevelLayout.PROP_CHARS.has(ch):
					by_biome[level.biome_at(Vector2i(x, y))] = true
		var layout := LevelLayout.parse(level.rows())
		var defs: Dictionary = { }
		for id: String in layout.used_container_ids():
			defs[id] = GameData.container(id)
		assert_array(Array(Containers.new(layout.grid, layout.container_cells, defs).problems)).is_empty()
	for biome: String in ["industrial", "science", "flesh"]:
		assert_bool(by_biome.has(biome)).override_failure_message("no props in " + biome).is_true()


func test_level_check_reach_stops_at_walls_and_the_level_edge() -> void:
	var level := GeneratedLevel.from_rows(PackedStringArray(["..#.", ".##.", "...#"]))
	var tiles: PackedByteArray = LevelCheck.reach(level, Vector2i(0, 0), "#")
	assert_array(Array(tiles)).is_equal([1, 1, 0, 0, 1, 0, 0, 0, 1, 1, 1, 0])


## Draft 109: each biome has its own mix of containers.
func test_gen_sweep_glass_lockers_lean_to_science_and_machines_to_industrial() -> void:
	var counts: Dictionary = { }
	for k: int in 40:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _sweep_hulk(k))
		for cell: Vector2i in LevelLayout.parse(level.rows()).container_cells:
			var id: String = LevelLayout.CONTAINER_CHARS[level.char_at(cell)]
			var key: String = "%s:%s" % [level.biome_at(cell), id]
			counts[key] = int(counts.get(key, 0)) + 1
	assert_int(int(counts.get("science:glass_locker", 0))).is_greater(
		int(counts.get("industrial:glass_locker", 0)) * 2
	)
	assert_int(int(counts.get("industrial:machine", 0))).is_greater(
		int(counts.get("science:machine", 0))
	)
