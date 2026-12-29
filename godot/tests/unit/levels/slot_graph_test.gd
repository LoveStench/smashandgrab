extends GdUnitTestSuite
## The room graph on the slot grid (Stage 4 plan D2).


func _grown(seed_value: int, size: Vector2i = Vector2i(6, 5), target: int = 20) -> SlotGraph:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var graph := SlotGraph.new(size)
	graph.grow(rng, Vector2i(0, 2), target)
	return graph


func test_slot_graph_grow_reaches_target() -> void:
	assert_int(_grown(3).slots.size()).is_equal(20)


func test_slot_graph_grow_stops_when_grid_is_full() -> void:
	assert_int(_grown(3, Vector2i(3, 3), 50).slots.size()).is_equal(9)


func test_slot_graph_grow_every_room_reached_from_the_dock() -> void:
	var graph: SlotGraph = _grown(11)
	assert_int(graph.distances([Vector2i(0, 2)]).size()).is_equal(graph.slots.size())


func test_slot_graph_grow_stays_in_the_grid() -> void:
	for slot: Vector2i in _grown(5).slots:
		assert_bool(_grown(5).in_grid(slot)).is_true()


func test_slot_graph_same_seed_same_rooms() -> void:
	assert_array(_grown(42).slots).is_equal(_grown(42).slots)


func test_slot_graph_set_edge_sets_both_sides() -> void:
	var graph := SlotGraph.new(Vector2i(2, 1))
	graph.add(Vector2i(0, 0))
	graph.add(Vector2i(1, 0))
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.VENT)
	assert_str(graph.edge(Vector2i(1, 0), "W")).is_equal(SlotGraph.VENT)


func test_slot_graph_set_edge_empty_removes_both_sides() -> void:
	var graph := SlotGraph.new(Vector2i(2, 1))
	graph.add(Vector2i(0, 0))
	graph.add(Vector2i(1, 0))
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.OPEN)
	graph.set_edge(Vector2i(1, 0), "W", "")
	assert_str(graph.edge(Vector2i(0, 0), "E")).is_empty()


func test_slot_graph_vents_are_not_walked() -> void:
	var graph := SlotGraph.new(Vector2i(2, 1))
	graph.add(Vector2i(0, 0))
	graph.add(Vector2i(1, 0))
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.VENT)
	assert_int(graph.degree(Vector2i(0, 0))).is_equal(0)
	assert_bool(graph.distances([Vector2i(0, 0)]).has(Vector2i(1, 0))).is_false()


func test_slot_graph_bit_doors_are_walked() -> void:
	var graph := SlotGraph.new(Vector2i(2, 1))
	graph.add(Vector2i(0, 0))
	graph.add(Vector2i(1, 0))
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.BIT)
	assert_int(graph.distances([Vector2i(0, 0)])[Vector2i(1, 0)]).is_equal(1)


func test_slot_graph_loops_always_with_chance_one() -> void:
	var graph: SlotGraph = _grown(9, Vector2i(3, 3), 9)
	graph.add_loops(RandomNumberGenerator.new(), 1.0, 0.0)
	assert_int(graph.degree(Vector2i(1, 1))).is_equal(4)


func test_slot_graph_vents_fill_unlinked_pairs_with_chance_one() -> void:
	var graph: SlotGraph = _grown(9, Vector2i(3, 3), 9)
	graph.add_loops(RandomNumberGenerator.new(), 0.0, 1.0)
	for slot: Vector2i in graph.slots:
		for dir: String in ["E", "S"]:
			if graph.has(slot + SlotGraph.DIRS[dir]):
				assert_str(graph.edge(slot, dir)).is_not_empty()


func test_slot_graph_farthest_picks_the_far_end_of_a_line() -> void:
	var graph := SlotGraph.new(Vector2i(4, 1))
	for x: int in 4:
		graph.add(Vector2i(x, 0))
		if x > 0:
			graph.set_edge(Vector2i(x - 1, 0), "E", SlotGraph.OPEN)
	assert_vector(graph.farthest([Vector2i(0, 0)], graph.slots)).is_equal(Vector2i(3, 0))


func test_slot_graph_farthest_of_empty_pool_is_none() -> void:
	assert_vector(_grown(1).farthest([Vector2i(0, 2)], [])).is_equal(Vector2i(-1, -1))


func test_slot_graph_zones_cover_every_room_with_each_zone_used() -> void:
	var graph: SlotGraph = _grown(21)
	var zone: Dictionary[Vector2i, int] = graph.zones(Vector2i(0, 2), 3)
	assert_int(zone.size()).is_equal(graph.slots.size())
	for k: int in 3:
		assert_bool(zone.values().has(k)).is_true()


func test_slot_graph_zones_first_zone_holds_the_dock() -> void:
	assert_int(_grown(21).zones(Vector2i(0, 2), 3)[Vector2i(0, 2)]).is_equal(0)


func test_graph_can_do_without_a_dead_end_but_not_a_way_through() -> void:
	var graph := SlotGraph.new(Vector2i(3, 1))
	for x: int in 3:
		graph.add(Vector2i(x, 0))
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.OPEN)
	graph.set_edge(Vector2i(1, 0), "E", SlotGraph.OPEN)
	assert_bool(graph.can_do_without(Vector2i(2, 0), Vector2i(0, 0))).is_true()
	assert_bool(graph.can_do_without(Vector2i(1, 0), Vector2i(0, 0))).is_false()


## The doorways are remembered, so a change must reach both rooms.
func test_graph_walked_dirs_follow_a_changed_edge_on_both_sides() -> void:
	var graph := SlotGraph.new(Vector2i(2, 1))
	graph.add(Vector2i(0, 0))
	graph.add(Vector2i(1, 0))
	assert_int(graph.degree(Vector2i(1, 0))).is_equal(0)
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.OPEN)
	assert_array(graph.walked_to(Vector2i(0, 0))).is_equal([Vector2i(1, 0)])
	assert_array(graph.walked_to(Vector2i(1, 0))).is_equal([Vector2i(0, 0)])
	graph.set_edge(Vector2i(0, 0), "E", SlotGraph.VENT)
	assert_int(graph.degree(Vector2i(0, 0))).is_equal(0)
	assert_array(graph.walked_to(Vector2i(1, 0))).is_empty()
