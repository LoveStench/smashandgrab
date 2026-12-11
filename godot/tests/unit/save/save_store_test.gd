extends GdUnitTestSuite
## SaveStore against a scratch folder: atomic writes, recovery order, three
## independent slots, damaged and newer slots, and a run lost at close.

var _root: String
var _store: SaveStore


func before_test() -> void:
	_root = SaveScratch.make()
	_store = SaveStore.new(_root, GameData.catalog())


func after_test() -> void:
	SaveScratch.remove(_root)


func _profile(slot: int, bits: int) -> Profile:
	var profile: Profile = Profile.new_game(slot, PackedStringArray(), 1)
	profile.bit_pool.bits = bits
	var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), "scrap_plating", 3)]
	profile.stash.store(kept)
	return profile


func _garble(file: String) -> void:
	var handle: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	handle.store_string("{\"version\": 1, \"items\": {\"sta")
	handle.close()


func test_save_store_empty_slot_is_empty() -> void:
	assert_int(_store.state(1)).is_equal(SaveStore.State.EMPTY)
	assert_object(_store.load_profile(1)).is_null()


func test_save_store_write_then_load_round_trips() -> void:
	assert_bool(_store.write(_profile(1, 120))).is_true()
	var back: Profile = _store.load_profile(1)
	assert_int(back.bit_pool.bits).is_equal(120)
	assert_int(back.stash.count_of("scrap_plating")).is_equal(3)
	assert_str(_store.loaded_from).is_equal("main")
	assert_str(back.saved_at).is_not_empty()


func test_save_store_write_leaves_no_temp_file() -> void:
	_store.write(_profile(1, 1))
	_store.write(_profile(1, 2))
	assert_bool(FileAccess.file_exists(_store.path(1) + ".tmp")).is_false()


func test_save_store_bad_slot_number_refused() -> void:
	assert_bool(_store.write(_profile(0, 1))).is_false()
	assert_bool(_store.write(_profile(4, 1))).is_false()


func test_save_write_is_atomic_stop_after_temp_keeps_old_save() -> void:
	_store.write(_profile(1, 100))
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	_store.stop_after = SaveStore.Step.TEMP
	_store.write(_profile(1, 999))
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(100)


func test_save_write_is_atomic_stop_after_backup_keeps_old_save() -> void:
	_store.write(_profile(1, 100))
	_store.stop_after = SaveStore.Step.BACKUP
	_store.write(_profile(1, 999))
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(100)
	assert_str(_store.loaded_from).is_equal("main")


func test_save_write_stopped_before_the_first_rename_loads_the_temp() -> void:
	# A first-ever write that died after the temp file: no main, no backup.
	_store.stop_after = SaveStore.Step.TEMP
	_store.write(_profile(1, 55))
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(55)
	assert_str(_store.loaded_from).is_equal("temp")


func test_save_corrupt_main_uses_backup() -> void:
	_store.write(_profile(1, 100))
	_store.write(_profile(1, 200))
	_garble(_store.path(1))
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(100)
	assert_str(_store.loaded_from).is_equal("backup")


func test_save_missing_main_uses_backup() -> void:
	_store.write(_profile(1, 100))
	_store.write(_profile(1, 200))
	DirAccess.remove_absolute(_store.path(1))
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(100)


func test_save_good_main_never_loads_the_backup() -> void:
	_store.write(_profile(1, 100))
	_store.write(_profile(1, 200))
	# Even a backup that looks newer is ignored while the main file is good.
	var newer: Profile = _profile(1, 777)
	newer.runs = 50
	var handle: FileAccess = FileAccess.open(_root.path_join("slot_1.bak"), FileAccess.WRITE)
	handle.store_string(JSON.stringify(SaveCodec.encode(newer)))
	handle.close()
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(200)


func test_save_write_never_backs_up_a_corrupt_main() -> void:
	_store.write(_profile(1, 100))
	_store.write(_profile(1, 200))
	_garble(_store.path(1))
	_store.write(_profile(1, 300))
	DirAccess.remove_absolute(_store.path(1))
	# The backup is still the last good save, not the garbled one.
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(100)


func test_save_all_copies_bad_slot_damaged() -> void:
	_store.write(_profile(1, 100))
	_store.write(_profile(1, 200))
	_garble(_store.path(1))
	_garble(_root.path_join("slot_1.bak"))
	assert_int(_store.state(1)).is_equal(SaveStore.State.DAMAGED)
	assert_object(_store.load_profile(1)).is_null()


func test_save_damaged_slot_not_overwritten_without_force() -> void:
	_garble(_store.path(1))
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	assert_bool(_store.write(_profile(1, 5))).is_false()
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()


func test_save_damaged_slot_overwritten_with_force() -> void:
	_garble(_store.path(1))
	assert_bool(_store.write(_profile(1, 5), true)).is_true()
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(5)


func test_save_newer_version_slot_reports_too_new() -> void:
	var data: Dictionary = SaveCodec.encode(_profile(1, 5))
	data["version"] = SaveCodec.VERSION + 1
	var handle: FileAccess = FileAccess.open(_store.path(1), FileAccess.WRITE)
	handle.store_string(JSON.stringify(data))
	handle.close()
	assert_int(_store.state(1)).is_equal(SaveStore.State.TOO_NEW)
	assert_bool(_store.write(_profile(1, 6))).is_false()


func test_save_three_slots_independent() -> void:
	_store.write(_profile(1, 10))
	_store.write(_profile(2, 20))
	_store.write(_profile(3, 30))
	var two: PackedByteArray = SaveScratch.bytes(_store.path(2))
	var three: PackedByteArray = SaveScratch.bytes(_store.path(3))
	_store.write(_profile(1, 11))
	assert_bool(SaveScratch.bytes(_store.path(2)) == two).is_true()
	assert_bool(SaveScratch.bytes(_store.path(3)) == three).is_true()
	assert_int(_store.load_profile(1).bit_pool.bits).is_equal(11)


func test_save_delete_slot_only_that_slot() -> void:
	_store.write(_profile(1, 10))
	_store.write(_profile(1, 11))
	_store.write(_profile(2, 20))
	var two: PackedByteArray = SaveScratch.bytes(_store.path(2))
	_store.delete(1)
	assert_int(_store.state(1)).is_equal(SaveStore.State.EMPTY)
	assert_bool(FileAccess.file_exists(_root.path_join("slot_1.bak"))).is_false()
	assert_bool(SaveScratch.bytes(_store.path(2)) == two).is_true()


func test_save_load_puts_the_profile_in_the_slot_it_came_from() -> void:
	_store.write(_profile(2, 10))
	assert_int(_store.load_profile(2).slot).is_equal(2)


func test_load_with_run_flag_counts_loss() -> void:
	var profile: Profile = _profile(1, 10)
	profile.loadout_primary = null
	profile.run_in_progress = true
	_store.write(profile)
	var back: Profile = _store.load_profile(1)
	assert_bool(back.settle_lost_run()).is_true()
	_store.write(back)
	var again: Profile = _store.load_profile(1)
	assert_bool(again.run_in_progress).is_false()
	assert_int(again.lost_at_close).is_equal(1)
	assert_bool(again.settle_lost_run()).is_false()
