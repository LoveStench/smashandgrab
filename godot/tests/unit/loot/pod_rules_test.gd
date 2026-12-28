extends GdUnitTestSuite
## The pod limit rule (DESIGN §9, Stage 3b plan D2, D4, D6), Stash and BitPool.


func _items(pairs: Dictionary) -> Dictionary:
	return pairs


func test_pod_limit_is_smaller_of_capacity_and_free_stash() -> void:
	assert_int(PodRules.limit(30, 3, 0)).is_equal(3)
	assert_int(PodRules.limit(12, 40, 0)).is_equal(12)


func test_pod_limit_with_no_free_stash_is_zero() -> void:
	assert_int(PodRules.limit(12, 0, 0)).is_equal(0)


func test_pod_limit_negative_free_stash_counts_as_zero() -> void:
	assert_int(PodRules.limit(12, -5, 0)).is_equal(0)


func test_pod_limit_never_below_the_quest_items_carried() -> void:
	assert_int(PodRules.limit(12, 0, 1)).is_equal(1)
	assert_int(PodRules.limit(2, 40, 3)).is_equal(3)


func test_pod_thirty_slot_pod_three_free_shows_twenty_seven_stash_full() -> void:
	var stash_full: int = 0
	for i: int in 30:
		if PodRules.state_at(i, 30, PodRules.limit(30, 3, 0)) == PodRules.SlotState.STASH_FULL:
			stash_full += 1
	assert_int(stash_full).is_equal(27)


func test_pod_slot_past_capacity_is_pod_full() -> void:
	assert_int(PodRules.state_at(12, 12, 12)).is_equal(PodRules.SlotState.POD_FULL)
	assert_int(PodRules.state_at(11, 12, 12)).is_equal(PodRules.SlotState.OK)


func test_pod_stack_over_stack_size_fills_more_slots() -> void:
	var slots: Array[PodSlot] = PodRules.slots_for({ "scrap_plating": 120 }, GameData.catalog())
	assert_array(
		slots.map(
			func(s: PodSlot) -> int:
				return s.count,
		)
	).is_equal([50, 50, 20])


func test_pod_weapons_take_a_slot_each() -> void:
	assert_int(PodRules.slots_for({ "smg": 2 }, GameData.catalog()).size()).is_equal(2)


func test_pod_run_power_takes_no_slot() -> void:
	var haul := { "stim": 1, "grenade": 1, "bits": 40 }
	assert_array(PodRules.slots_for(haul, GameData.catalog())).is_empty()


func test_pod_unknown_item_takes_no_slot() -> void:
	assert_array(PodRules.slots_for({ "nope": 1 }, GameData.catalog())).is_empty()


func test_pod_empty_haul_has_no_slots() -> void:
	assert_array(PodRules.slots_for({ }, GameData.catalog())).is_empty()


func test_pod_slots_get_unique_uids() -> void:
	var slots: Array[PodSlot] = PodRules.slots_for(
		{ "scrap_plating": 120, "smg": 1 },
		GameData.catalog(),
		5,
	)
	assert_array(
		slots.map(
			func(s: PodSlot) -> int:
				return s.uid,
		)
	).is_equal([5, 6, 7, 8])


func test_stash_free_slots_counts_down_and_stops_at_zero() -> void:
	var stash := Stash.new()
	stash.capacity = 2
	stash.store([PodSlot.make(0, "smg", 1), PodSlot.make(1, "smg", 1), PodSlot.make(2, "smg", 1)])
	assert_int(stash.free_slots()).is_equal(0)
	assert_bool(stash.is_over_capacity()).is_true()


func test_stash_counts_items_across_slots() -> void:
	var stash := Stash.new()
	stash.store([PodSlot.make(0, "scrap_plating", 50), PodSlot.make(1, "scrap_plating", 7)])
	assert_int(stash.count_of("scrap_plating")).is_equal(57)


func test_bit_pool_ignores_negative_amounts() -> void:
	var pool := BitPool.new()
	pool.add(30)
	pool.add(-10)
	assert_int(pool.bits).is_equal(30)


func test_pod_def_loads_first_pass_numbers() -> void:
	var def: PodDef = GameData.pod()
	assert_int(def.pod_capacity).is_equal(12)
	assert_int(def.stash_capacity).is_equal(60)
	assert_float(def.recycle_rate).is_equal(0.25)


func test_quest_item_without_quest_use_fails_the_lint() -> void:
	var problems: PackedStringArray = ItemDef.cross_check(
		{ "kind": "quest_story", "uses": ["unlock"], "recycle_bits": 0 }
	)
	assert_array(Array(problems)).contains(["a story quest item needs the use 'quest'"])


func test_flight_recorder_is_a_quest_item_that_cannot_be_recycled() -> void:
	var def: ItemDef = GameData.catalog().item("flight_recorder")
	assert_str(def.kind).is_equal("quest_story")
	assert_bool(def.recyclable()).is_false()


## Draft 69: said before a launch, so a full stash is no surprise in the pod.
func test_pod_room_warning_follows_the_free_space() -> void:
	assert_str(PodRules.room_warning(48, 60, 12)).is_empty()
	assert_str(PodRules.room_warning(49, 60, 12)).is_equal("Stash nearly full: room for 11")
	assert_str(PodRules.room_warning(60, 60, 12)).is_equal("Stash full, 60/60: nothing new fits")
	assert_str(PodRules.room_warning(104, 60, 12)).contains("104/60")
