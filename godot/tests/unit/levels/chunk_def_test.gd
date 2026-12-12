extends GdUnitTestSuite
## The chunk format and its structural lint (Stage 4 plan D1, D3, D4).


## A one-slot hall with doors on all four edges and floor inside.
func _rows(doors: PackedStringArray = PackedStringArray(["N", "E", "S", "W"])) -> Array[String]:
	var rows: Array[String] = []
	for y: int in 16:
		var row: String = ""
		for x: int in 16:
			var edge: bool = x == 0 or y == 0 or x == 15 or y == 15
			var doorway: bool = (
				(
					x >= 6 and x <= 9
					and ((y == 0 and doors.has("N")) or (y == 15 and doors.has("S")))
				)
				or (
					y >= 6 and y <= 9
					and ((x == 0 and doors.has("W")) or (x == 15 and doors.has("E")))
				)
			)
			row += "#" if edge and not doorway else "."
		rows.append(row)
	return rows


func _chunk(
	rows: Array[String],
	room: String = "hall",
	doors: Array = ["N", "E", "S", "W"],
) -> ChunkDef:
	return ChunkDef.from_dict(
		{
			"id": "test",
			"biomes": ["industrial"],
			"room": room,
			"slots": [1, 1],
			"doors": doors,
			"weight": 1,
			"rows": rows,
		}
	)


func _put(rows: Array[String], cell: Vector2i, ch: String) -> Array[String]:
	rows[cell.y] = rows[cell.y].substr(0, cell.x) + ch + rows[cell.y].substr(cell.x + 1)
	return rows


func _problems(chunk: ChunkDef) -> String:
	return "\n".join(chunk.check())


func test_chunk_from_dict_short_door_names_become_slot_zero() -> void:
	assert_array(Array(_chunk(_rows()).doors)).contains_exactly(["N0", "E0", "S0", "W0"])


func test_chunk_check_valid_hall_has_no_problems() -> void:
	assert_array(Array(_chunk(_rows()).check())).is_empty()


func test_chunk_check_wrong_row_count_is_reported() -> void:
	var rows: Array[String] = _rows()
	rows.pop_back()
	assert_str(_problems(_chunk(rows))).contains("needs 16 rows")


func test_chunk_check_short_row_is_reported() -> void:
	var rows: Array[String] = _rows()
	rows[3] = rows[3].substr(0, 15)
	assert_str(_problems(_chunk(rows))).contains("row 3 must be 16 wide")


func test_chunk_check_unknown_mark_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(5, 5), "X")))).contains("unknown mark 'X'")


func test_chunk_check_doorway_cell_not_floor_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(7, 0), "#")))).contains(
		"doorway cell (7, 0) must be floor"
	)


func test_chunk_check_open_edge_without_a_door_is_reported() -> void:
	var rows: Array[String] = _rows()
	assert_str(_problems(_chunk(rows, "hall", ["N", "E", "S"]))).contains(
		"edge cell (0, 6) must be wall"
	)


func test_chunk_check_door_past_the_edge_is_reported() -> void:
	assert_str(_problems(_chunk(_rows(), "hall", ["N", "E", "S", "W", "N1"]))).contains(
		"door 'N1' is past"
	)


func test_chunk_check_bad_door_name_is_reported() -> void:
	assert_str(_problems(_chunk(_rows(), "hall", ["N", "E", "S", "W", "Q0"]))).contains(
		"door 'Q0' must be"
	)


func test_chunk_check_floor_cut_off_is_reported() -> void:
	var rows: Array[String] = _put(_put(_rows(), Vector2i(2, 1), "#"), Vector2i(1, 2), "#")
	assert_str(_problems(_chunk(rows))).contains("cannot be reached on foot")


func test_chunk_check_vending_against_a_wall_is_fine() -> void:
	# One tile now (Draft 28): no floor needed below it.
	var rows: Array[String] = _put(_put(_rows(), Vector2i(5, 5), "m"), Vector2i(5, 6), "#")
	assert_array(Array(_chunk(rows).check())).is_empty()


func test_chunk_check_vending_in_open_floor_is_fine() -> void:
	assert_array(Array(_chunk(_put(_rows(), Vector2i(5, 5), "m")).check())).is_empty()


func test_chunk_check_dock_without_start_is_reported() -> void:
	assert_str(_problems(_chunk(_rows(), "dock"))).contains("a dock chunk needs exactly one 'P'")


func test_chunk_check_pod_mark_outside_pod_chunk_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(5, 5), "O")))).contains(
		"'O' belongs only in pod chunks"
	)


## Draft 40: a life pod sits at the end of a dead end.
func test_chunk_check_pod_chunk_with_several_doors_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(5, 5), "O"), "pod"))).contains(
		"a pod chunk must be one slot with one door"
	)


func test_chunk_check_quest_chunk_without_quest_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(5, 5), "Q"), "quest"))).contains(
		"must name its quest"
	)


func test_chunk_check_nest_chunk_without_nest_spot_is_reported() -> void:
	assert_str(_problems(_chunk(_rows(), "nest"))).contains("needs at least one nest spot")


func test_chunk_check_vault_with_few_containers_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(5, 5), "c"), "vault"))).contains(
		"three container spots"
	)


func test_chunk_check_slots_out_of_range_is_reported() -> void:
	var chunk: ChunkDef = _chunk(_rows())
	chunk.width_slots = 4
	assert_str(_problems(chunk)).contains("slots must be 1-3")


func test_chunk_door_cells_east_edge_of_second_slot() -> void:
	var chunk: ChunkDef = _chunk(_rows())
	chunk.height_slots = 2
	assert_array(chunk.door_cells("E", 1)).contains_exactly(
		[Vector2i(15, 22), Vector2i(15, 23), Vector2i(15, 24), Vector2i(15, 25)]
	)


func test_chunk_count_of_counts_marks() -> void:
	assert_int(_chunk(_put(_put(_rows(), Vector2i(4, 4), "e"), Vector2i(8, 8), "e")).count_of("e")).is_equal(
		2
	)


func test_chunk_check_one_tile_passage_is_reported() -> void:
	var rows: Array[String] = _put(_put(_rows(), Vector2i(3, 5), "#"), Vector2i(5, 5), "#")
	assert_str(_problems(_chunk(rows))).contains("floor at (4, 5) is a one-tile passage")


func test_chunk_check_one_tile_ledge_between_wall_and_gap_is_reported() -> void:
	var rows: Array[String] = _put(_put(_rows(), Vector2i(4, 4), "#"), Vector2i(4, 6), "~")
	assert_str(_problems(_chunk(rows))).contains("floor at (4, 5) is a one-tile passage")


func test_chunk_check_vending_one_tile_from_a_wall_is_reported() -> void:
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(2, 5), "m")))).contains(
		"floor at (1, 5) is a one-tile passage"
	)


func test_chunk_check_two_tile_passage_is_fine() -> void:
	var rows: Array[String] = _put(_put(_rows(), Vector2i(3, 5), "#"), Vector2i(6, 5), "#")
	assert_array(Array(_chunk(rows).check())).is_empty()


func test_chunk_check_vending_by_a_doorway_is_reported() -> void:
	# The doorway may be walled off in a level, leaving (7, 14) one tile tall.
	assert_str(_problems(_chunk(_put(_rows(), Vector2i(7, 13), "m")))).contains(
		"floor at (7, 14) is a one-tile passage"
	)


func test_chunk_is_pinched_needs_both_sides_blocked() -> void:
	var walls: Dictionary[Vector2i, bool] = { Vector2i(0, 1): true, Vector2i(1, 0): true }
	var blocks := func(cell: Vector2i) -> bool:
		return walls.has(cell)
	assert_bool(ChunkDef.is_pinched(Vector2i(1, 1), blocks)).is_false()
	walls[Vector2i(2, 1)] = true
	assert_bool(ChunkDef.is_pinched(Vector2i(1, 1), blocks)).is_true()
