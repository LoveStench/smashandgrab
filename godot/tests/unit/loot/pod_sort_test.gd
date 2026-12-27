extends GdUnitTestSuite
## The pod screen's sorting rules (Stage 3b plan): moving, quest items,
## recycling and launching, with no scene.

var _catalog: ItemCatalog


func before() -> void:
	_catalog = GameData.catalog()


func _sort(items: Dictionary, bits: int = 0, capacity: int = 12, free: int = 60) -> PodSort:
	var haul := RaidHaul.new()
	haul.add_bits(bits)
	for item_id: String in items:
		haul.add_item(item_id, items[item_id])
	var def := PodDef.new()
	def.pod_capacity = capacity
	return PodSort.new(haul, _catalog, def, free)


func _ids(slots: Array[PodSlot]) -> Array:
	return slots.map(
		func(s: PodSlot) -> String:
			return s.item_id,
	)


func test_pod_sort_quest_first_then_rarity_then_value() -> void:
	var sort: PodSort = _sort(
		{ "scrap_plating": 5, "gyro_core": 1, "flight_recorder": 1, "reliquary_shard": 1 }
	)
	assert_array(_ids(sort.in_place(PodSort.POD))).is_equal(
		["flight_recorder", "reliquary_shard", "gyro_core", "scrap_plating"]
	)


func test_pod_sort_starts_with_everything_in_the_pod() -> void:
	var sort: PodSort = _sort({ "scrap_plating": 120, "smg": 1 })
	assert_int(sort.in_place(PodSort.POD).size()).is_equal(4)
	assert_array(sort.in_place(PodSort.RECYCLER)).is_empty()


func test_pod_launch_refused_while_over_limit() -> void:
	var sort: PodSort = _sort({ "scrap_plating": 120 }, 0, 2)
	assert_int(sort.over_by()).is_equal(1)
	assert_bool(sort.can_launch()).is_false()
	assert_bool(sort.launch(Stash.new(), BitPool.new())).is_false()


func test_pod_click_several_then_move_them_all() -> void:
	var sort: PodSort = _sort({ "scrap_plating": 5, "reagent_vial": 5, "smg": 1 })
	for found: PodSlot in sort.in_place(PodSort.POD).slice(1):
		sort.toggle(found.uid)
	assert_int(sort.move_selected(PodSort.POD)).is_equal(0)
	assert_int(sort.in_place(PodSort.RECYCLER).size()).is_equal(2)
	assert_bool(sort.selected.is_empty()).is_true()


func test_pod_toggle_twice_drops_the_selection() -> void:
	var sort: PodSort = _sort({ "smg": 1 })
	var uid: int = sort.slots[0].uid
	sort.toggle(uid)
	sort.toggle(uid)
	assert_bool(sort.selected.is_empty()).is_true()


func test_pod_toggle_unknown_uid_selects_nothing() -> void:
	var sort: PodSort = _sort({ "smg": 1 })
	sort.toggle(999)
	assert_bool(sort.selected.is_empty()).is_true()


func test_pod_move_back_from_the_recycler() -> void:
	var sort: PodSort = _sort({ "smg": 1 })
	sort.send(sort.slots[0].uid)
	sort.select_all(PodSort.RECYCLER)
	sort.move_selected(PodSort.RECYCLER)
	assert_int(sort.in_place(PodSort.POD).size()).is_equal(1)


func test_pod_shift_click_sends_one_stack_across_and_back() -> void:
	var sort: PodSort = _sort({ "smg": 1 })
	var uid: int = sort.slots[0].uid
	sort.send(uid)
	assert_int(sort.slot(uid).place).is_equal(PodSort.RECYCLER)
	sort.send(uid)
	assert_int(sort.slot(uid).place).is_equal(PodSort.POD)


func test_pod_story_item_takes_a_slot() -> void:
	var sort: PodSort = _sort({ "flight_recorder": 1, "smg": 1 }, 0, 12, 1)
	assert_int(sort.limit()).is_equal(1)
	assert_int(sort.over_by()).is_equal(1)


func test_pod_story_item_cannot_be_recycled_by_shift_click() -> void:
	var sort: PodSort = _sort({ "flight_recorder": 1 })
	assert_int(sort.send(sort.slots[0].uid)).is_equal(1)
	assert_int(sort.slots[0].place).is_equal(PodSort.POD)


func test_pod_story_item_cannot_be_recycled_by_selection() -> void:
	var sort: PodSort = _sort({ "flight_recorder": 1, "smg": 1 })
	sort.select_all(PodSort.POD)
	assert_int(sort.move_selected(PodSort.POD)).is_equal(1)
	assert_array(_ids(sort.in_place(PodSort.POD))).is_equal(["flight_recorder"])
	assert_array(_ids(sort.in_place(PodSort.RECYCLER))).is_equal(["smg"])


func test_pod_story_item_goes_home_with_a_full_stash() -> void:
	var sort: PodSort = _sort({ "flight_recorder": 1 }, 0, 12, 0)
	var stash := Stash.new()
	assert_bool(sort.launch(stash, BitPool.new())).is_true()
	assert_int(stash.count_of("flight_recorder")).is_equal(1)


func test_pod_recycle_pays_recycle_value_times_rate() -> void:
	var sort: PodSort = _sort({ "gyro_core": 3, "scrap_plating": 10 })
	sort.def.recycle_rate = 0.5
	sort.select_all(PodSort.POD)
	sort.move_selected(PodSort.POD)
	var expected: int = roundi(20 * 3 * 0.5) + roundi(2 * 10 * 0.5)
	assert_int(sort.recycle_value()).is_equal(expected)
	assert_int(sort.recycle()).is_equal(expected)
	assert_array(sort.in_place(PodSort.RECYCLER)).is_empty()
	assert_int(sort.bits_recycled).is_equal(expected)


func test_pod_recycler_pays_a_quarter_and_a_shop_pays_it_all() -> void:
	var stash := Stash.new()
	stash.store(_sort({ "gyro_core": 3 }).slots)
	var pod: PodSort = _sort({ "gyro_core": 3 })
	var home: PodSort = PodSort.of_stash(stash, _catalog, PodDef.new())
	assert_int(pod.value_of(pod.slots[0])).is_equal(15)
	assert_int(home.value_of(home.slots[0])).is_equal(60)


func test_pod_recycle_empty_recycler_pays_nothing() -> void:
	assert_int(_sort({ "smg": 1 }).recycle()).is_equal(0)


func test_pod_launch_refused_with_items_left_in_the_recycler() -> void:
	var sort: PodSort = _sort({ "smg": 1 })
	sort.send(sort.slots[0].uid)
	assert_bool(sort.launch(Stash.new(), BitPool.new())).is_false()


func test_stash_and_bit_pool_are_separate_on_launch() -> void:
	var sort: PodSort = _sort({ "gyro_core": 2, "smg": 1 }, 148)
	var smg: PodSlot = sort.in_place(PodSort.POD).filter(
		func(s: PodSlot) -> bool:
			return s.item_id == "smg",
	)[0]
	sort.send(smg.uid)
	var gained: int = sort.recycle()
	var stash := Stash.new()
	var pool := BitPool.new()
	assert_bool(sort.launch(stash, pool)).is_true()
	assert_int(stash.used()).is_equal(1)
	assert_int(stash.count_of("gyro_core")).is_equal(2)
	assert_int(pool.bits).is_equal(148 + gained)


func test_pod_moving_frees_the_limit_for_launch() -> void:
	var sort: PodSort = _sort({ "scrap_plating": 120 }, 0, 2)
	sort.send(sort.in_place(PodSort.POD)[2].uid)
	sort.recycle()
	assert_bool(sort.can_launch()).is_true()
