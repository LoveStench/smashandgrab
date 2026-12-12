extends GdUnitTestSuite
## SlotActions (Draft 31): new game, continue (settling a lost run once) and
## delete, against a scratch folder.

var _root: String
var _store: SaveStore


func before_test() -> void:
	_root = SaveScratch.make()
	_store = SaveStore.new(_root, GameData.catalog())


func after_test() -> void:
	SaveScratch.remove(_root)


func _garble(slot: int) -> void:
	var handle: FileAccess = FileAccess.open(_store.path(slot), FileAccess.WRITE)
	handle.store_string("not a save")
	handle.close()


func test_slot_new_game_written_empty_with_quests() -> void:
	var profile: Profile = SlotActions.new_game(
		_store,
		2,
		PackedStringArray(["recover_flight_recorder"]),
		9,
	)
	var disk: Profile = _store.load_profile(2)
	assert_object(profile).is_not_null()
	assert_array([disk.slot, disk.bit_pool.bits, disk.stash.used(), disk.runs]).is_equal(
		[2, 0, 0, 0]
	)
	assert_object(disk.guns[0]).is_null()
	assert_str(disk.quests["recover_flight_recorder"]).is_equal("available")


func test_slot_new_game_on_damaged_needs_force() -> void:
	_garble(1)
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	assert_object(SlotActions.new_game(_store, 1, PackedStringArray(), 1)).is_null()
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()
	assert_object(SlotActions.new_game(_store, 1, PackedStringArray(), 1, true)).is_not_null()
	assert_int(_store.state(1)).is_equal(SaveStore.State.OK)


func test_slot_continue_loads_the_slot() -> void:
	var profile: Profile = Profile.new_game(3, PackedStringArray(), 1)
	profile.bit_pool.bits = 77
	_store.write(profile)
	assert_int(SlotActions.continue_slot(_store, 3).bit_pool.bits).is_equal(77)


func test_slot_continue_with_run_flag_counts_loss_once() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	profile.run_in_progress = true
	profile.run_guns = PackedStringArray(["rifle"])
	_store.write(profile)
	var first: Profile = SlotActions.continue_slot(_store, 1)
	var second: Profile = SlotActions.continue_slot(_store, 1)
	assert_array([first.died, first.lost_at_close, first.run_in_progress]).is_equal([1, 1, false])
	assert_array([second.died, second.lost_at_close]).is_equal([1, 1])
	assert_array(Array(_store.load_profile(1).run_guns)).is_empty()


func test_slot_continue_empty_is_null() -> void:
	assert_object(SlotActions.continue_slot(_store, 1)).is_null()


func test_slot_delete_only_that_slot() -> void:
	for slot: int in [1, 2, 3]:
		_store.write(Profile.new_game(slot, PackedStringArray(), slot))
	var other: PackedByteArray = SaveScratch.bytes(_store.path(2))
	SlotActions.delete(_store, 1)
	assert_int(_store.state(1)).is_equal(SaveStore.State.EMPTY)
	assert_bool(SaveScratch.bytes(_store.path(2)) == other).is_true()
	assert_int(_store.state(3)).is_equal(SaveStore.State.OK)


func test_slot_starting_quests_are_the_active_ones() -> void:
	var content: LevelContent = GameData.level_content()
	var ids: PackedStringArray = SlotActions.starting_quests(content)
	assert_int(ids.size()).is_equal(content.active_quests().size())


func test_slot_starting_quests_ignore_quests_done_in_another_save() -> void:
	var content: LevelContent = GameData.level_content()
	content.done_quests["recover_flight_recorder"] = true
	var ids: PackedStringArray = SlotActions.starting_quests(content)
	assert_bool(ids.has("recover_flight_recorder")).is_true()
