extends GdUnitTestSuite
## SlotSummary (Draft 31, Stage 5 step 4): each slot state's card rows and
## buttons, the delete confirm's text, and the "Last run lost" notice.

const NOW := "2026-12-11T21:00:00"

var _root: String
var _store: SaveStore
var _catalog: ItemCatalog


func before_test() -> void:
	_root = SaveScratch.make()
	_store = SaveStore.new(_root, GameData.catalog())
	_catalog = GameData.catalog()


func after_test() -> void:
	SaveScratch.remove(_root)


func _profile(slot: int, bits: int, armed: bool) -> Profile:
	var profile: Profile = Profile.new_game(slot, PackedStringArray(), 1)
	profile.bit_pool.bits = bits
	var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), "scrap_plating", 3)]
	profile.stash.store(kept)
	if armed:
		profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.runs = 12
	profile.extracted = 9
	return profile


func _read(slot: int) -> SlotSummary:
	return SlotSummary.read(_store, slot, _catalog, 60, NOW)


func _write_raw(slot: int, text: String) -> void:
	var handle: FileAccess = FileAccess.open(_store.path(slot), FileAccess.WRITE)
	handle.store_string(text)
	handle.close()


func test_slot_summary_empty_offers_new_game() -> void:
	var summary: SlotSummary = _read(1)
	assert_int(summary.state).is_equal(SaveStore.State.EMPTY)
	assert_array(summary.actions).is_equal([SlotSummary.Action.NEW_GAME])
	assert_array(summary.rows).is_empty()


func test_slot_summary_saved_rows() -> void:
	# Writing stamps the real clock, so "now" is that stamp, not NOW.
	var profile: Profile = _profile(1, 1240, true)
	_store.write(profile)
	var summary: SlotSummary = SlotSummary.read(_store, 1, _catalog, 60, profile.saved_at)
	assert_int(summary.state).is_equal(SaveStore.State.OK)
	assert_array(summary.actions).is_equal([SlotSummary.Action.CONTINUE, SlotSummary.Action.DELETE])
	var values: Array[String] = []
	for row: PackedStringArray in summary.rows:
		values.append(row[1])
	assert_array(values.slice(0, 4)).is_equal(["1,240", "1 / 60", "RIFLE", "12 · home 9"])
	assert_str(values[4]).starts_with("today ")


func test_slot_summary_no_gun_says_freebie_kit() -> void:
	_store.write(_profile(1, 0, false))
	assert_str(_read(1).rows[2][1]).is_equal("freebie kit")


func test_slot_summary_run_flag_on_marks_lost_run() -> void:
	var profile: Profile = _profile(1, 10, false)
	profile.run_in_progress = true
	_store.write(profile)
	assert_bool(_read(1).lost_run).is_true()


func test_slot_summary_backup_loaded_slot_reads_as_saved() -> void:
	_store.write(_profile(1, 100, false))
	_store.write(_profile(1, 200, false))
	_write_raw(1, "{\"version\": 1, \"ite")
	var summary: SlotSummary = _read(1)
	assert_int(summary.state).is_equal(SaveStore.State.OK)
	assert_str(summary.rows[0][1]).is_equal("100")


func test_slot_summary_damaged_offers_new_game_here_and_delete() -> void:
	_write_raw(1, "not a save")
	var summary: SlotSummary = _read(1)
	assert_int(summary.state).is_equal(SaveStore.State.DAMAGED)
	assert_array(summary.actions).is_equal(
		[SlotSummary.Action.NEW_GAME_HERE, SlotSummary.Action.DELETE]
	)


func test_slot_summary_newer_build_offers_nothing() -> void:
	var data: Dictionary = SaveCodec.encode(_profile(1, 5, false))
	data["version"] = SaveCodec.VERSION + 1
	_write_raw(1, JSON.stringify(data))
	var summary: SlotSummary = _read(1)
	assert_int(summary.state).is_equal(SaveStore.State.TOO_NEW)
	assert_array(summary.actions).is_empty()


func test_slot_summary_reading_never_writes() -> void:
	_write_raw(1, "not a save")
	var before: PackedByteArray = SaveScratch.bytes(_store.path(1))
	_read(1)
	assert_bool(SaveScratch.bytes(_store.path(1)) == before).is_true()
	assert_bool(FileAccess.file_exists(_store.path(1) + ".tmp")).is_false()


func test_slot_summary_delete_text_names_what_goes() -> void:
	_store.write(_profile(1, 1240, true))
	assert_str(_read(1).delete_text(_catalog)).is_equal("1,240 bits, 1 stash slot and your RIFLE.")


func test_slot_summary_delete_text_without_a_gun() -> void:
	var profile: Profile = _profile(1, 0, false)
	profile.stash.slots.clear()
	_store.write(profile)
	assert_str(_read(1).delete_text(_catalog)).is_equal("0 bits and 0 stash slots.")


func test_slot_summary_lost_notice_names_the_gun() -> void:
	var profile: Profile = _profile(1, 0, false)
	profile.run_guns = PackedStringArray(["rifle"])
	assert_str(SlotSummary.lost_notice(profile, _catalog)).contains(
		"Your RIFLE and your supplies are gone"
	)


func test_slot_summary_lost_notice_freebie() -> void:
	var profile: Profile = _profile(1, 0, false)
	profile.run_guns = PackedStringArray(["smg"])
	profile.run_freebie = true
	assert_str(SlotSummary.lost_notice(profile, _catalog)).contains("The freebie kit")


func test_slot_summary_lost_notice_unknown_gun_is_generic() -> void:
	assert_str(SlotSummary.lost_notice(Profile.new(), _catalog)).contains(
		"What you carried is gone"
	)


func test_slot_summary_last_played_other_day_shows_the_date() -> void:
	assert_str(SlotSummary.last_played("2026-12-09T08:30:00", NOW)).is_equal("2026-12-09")


func test_slot_summary_last_played_today_shows_the_time() -> void:
	assert_str(SlotSummary.last_played("2026-12-11T20:14:05", NOW)).is_equal("today 20:14")


func test_slot_summary_last_played_unknown_is_blank() -> void:
	assert_str(SlotSummary.last_played("", NOW)).is_empty()


func test_slot_summary_thousands() -> void:
	assert_array(
		[
			SlotSummary.thousands(0),
			SlotSummary.thousands(999),
			SlotSummary.thousands(1000),
			SlotSummary.thousands(1234567),
			SlotSummary.thousands(-4200),
		]
	).is_equal(["0", "999", "1,000", "1,234,567", "-4,200"])
