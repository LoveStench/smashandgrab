extends GdUnitTestSuite
## Parts join the stacks at home, and the pod counts that as room (Draft 64).

const PART := "scrap_plating"

var _catalog: ItemCatalog = GameData.catalog()
var _stack: int = GameData.catalog().item("scrap_plating").stack


func _slots(counts: Array[int], id: String = PART) -> Array[PodSlot]:
	var made: Array[PodSlot] = []
	for k: int in counts.size():
		made.append(PodSlot.make(k + 1, id, counts[k]))
	return made


func _pod(items: Dictionary[String, int], stash: Stash) -> PodSort:
	var haul := RaidHaul.new()
	haul.items = items
	var sort := PodSort.new(haul, _catalog, PodDef.new(), stash.free_slots())
	sort.join_to(stash)
	return sort


func test_stash_store_joined_fills_one_stack() -> void:
	var stash := Stash.new()
	stash.store_joined(_slots([7, 7, 7]), _catalog)
	assert_int(stash.used()).is_equal(1)
	assert_int(stash.count_of(PART)).is_equal(21)


func test_stash_store_joined_overflows_into_a_new_stack() -> void:
	var stash := Stash.new()
	stash.store_joined(_slots([_stack - 1, 3]), _catalog)
	assert_int(stash.used()).is_equal(2)
	assert_int(stash.count_of(PART)).is_equal(_stack + 2)


func test_stash_store_joined_never_joins_guns() -> void:
	var stash := Stash.new()
	stash.store_joined(_slots([1, 1], "smg"), _catalog)
	assert_int(stash.used()).is_equal(2)


func test_stash_tidy_joins_old_part_stacks() -> void:
	var stash := Stash.new()
	stash.store(_slots([7, 7, 7]))
	assert_bool(stash.tidy(_catalog)).is_true()
	assert_int(stash.used()).is_equal(1)
	assert_bool(stash.tidy(_catalog)).is_false()


func test_stash_full_still_has_room_for_what_joins() -> void:
	var stash := Stash.new()
	stash.capacity = 1
	stash.store(_slots([7]))
	assert_bool(stash.has_room_for(PodSlot.make(9, PART, 7), _catalog)).is_true()
	assert_bool(stash.has_room_for(PodSlot.make(9, PART, _stack), _catalog)).is_false()
	assert_bool(stash.has_room_for(PodSlot.make(9, "smg", 1), _catalog)).is_false()


func test_pod_limit_counts_joining_slots_and_puts_them_first() -> void:
	var stash := Stash.new()
	stash.capacity = 1
	stash.store(_slots([7]))
	var sort: PodSort = _pod({ "smg": 1, PART: 5 }, stash)
	assert_int(sort.limit()).is_equal(1)
	assert_int(sort.over_by()).is_equal(1)
	assert_str(sort.in_place(PodSort.POD)[0].item_id).is_equal(PART)


func test_pod_launch_joins_and_stays_inside_the_stash() -> void:
	var stash := Stash.new()
	stash.capacity = 1
	stash.store(_slots([7]))
	var sort: PodSort = _pod({ PART: 5 }, stash)
	assert_bool(sort.launch(stash, BitPool.new())).is_true()
	assert_int(stash.used()).is_equal(1)
	assert_int(stash.count_of(PART)).is_equal(12)


func test_claims_that_join_leave_the_queue_with_a_full_stash() -> void:
	var profile := Profile.new()
	profile.stash.capacity = 1
	profile.stash.store(_slots([7]))
	profile.claims.append(PodSlot.make(8, PART, 3))
	assert_int(ClaimRules.settle(profile, _catalog).size()).is_equal(1)
	assert_int(profile.stash.count_of(PART)).is_equal(10)
