extends GdUnitTestSuite


func _full() -> Profile:
	var profile: Profile = Profile.new_game(
		1,
		PackedStringArray(["recover_flight_recorder"]),
		48211,
	)
	var kept: Array[PodSlot] = [
		PodSlot.make(41, "scrap_plating", 5),
		PodSlot.make(42, "rifle_blueprint", 1),
	]
	profile.stash.store(kept)
	profile.guns[0] = PodSlot.make(7, "rifle", 1)
	profile.claims.append(PodSlot.make(9, "smg", 1))
	profile.bit_pool.bits = 1240
	profile.unlocks["extra_pod_slot"] = 1
	profile.runs = 12
	profile.extracted = 9
	profile.died = 3
	profile.lost_at_close = 1
	profile.next_uid = 212
	profile.launches = 13
	profile.offer_window = 990001
	profile.offer_rerolls = 2
	profile.event_window = 247500
	profile.run_in_progress = true
	return profile


func _codec() -> SaveCodec:
	return SaveCodec.new(GameData.catalog())


func test_codec_round_trip_keeps_everything() -> void:
	var back: Profile = _codec().decode(SaveCodec.encode(_full()))
	assert_object(back).is_not_null()
	assert_int(back.stash.used()).is_equal(2)
	assert_int(back.stash.count_of("scrap_plating")).is_equal(5)
	assert_int(back.stash.slots[0].uid).is_equal(41)
	assert_str(back.guns[0].item_id).is_equal("rifle")
	assert_str(back.claims[0].item_id).is_equal("smg")
	assert_int(back.bit_pool.bits).is_equal(1240)
	assert_int(back.unlocks["extra_pod_slot"]).is_equal(1)
	assert_str(back.quests["recover_flight_recorder"]).is_equal("available")
	assert_array([back.runs, back.extracted, back.died, back.lost_at_close]).is_equal([12, 9, 3, 1])
	assert_array([back.next_uid, back.offer_seed, back.launches]).is_equal([212, 48211, 13])
	assert_array([back.offer_window, back.offer_rerolls, back.event_window]).is_equal(
		[990001, 2, 247500]
	)
	assert_bool(back.run_in_progress).is_true()


func test_codec_round_trip_survives_json_text() -> void:
	var text: String = JSON.stringify(SaveCodec.encode(_full()))
	var back: Profile = _codec().decode(JSON.parse_string(text))
	assert_int(back.stash.count_of("scrap_plating")).is_equal(5)
	assert_int(back.next_uid).is_equal(212)


func test_codec_writes_the_current_version() -> void:
	assert_int(SaveCodec.encode(Profile.new())["version"]).is_equal(SaveCodec.VERSION)


func test_codec_items_and_unlocks_are_separate_sections() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	assert_bool((data["items"] as Dictionary).has("extra_pod_slot")).is_false()
	assert_bool((data["unlocks"] as Dictionary).has("scrap_plating")).is_false()


func test_save_items_and_unlocks_never_mixed_item_in_unlocks_fails() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["unlocks"]["scrap_plating"] = 1
	var codec: SaveCodec = _codec()
	assert_object(codec.decode(data)).is_null()
	assert_str(codec.error).contains("never mix")


func test_save_items_and_unlocks_never_mixed_unknown_id_in_items_fails() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["items"]["stash"].append({ "uid": 99, "id": "extra_pod_slot", "count": 1 })
	var codec: SaveCodec = _codec()
	assert_object(codec.decode(data)).is_null()
	assert_str(codec.error).contains("unknown item")


func test_codec_missing_items_section_fails() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data.erase("items")
	assert_object(_codec().decode(data)).is_null()


func test_codec_stack_with_zero_count_fails() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["items"]["stash"][0]["count"] = 0
	assert_object(_codec().decode(data)).is_null()


func test_codec_unknown_quest_state_fails() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["quests"]["recover_flight_recorder"] = "half"
	assert_object(_codec().decode(data)).is_null()


func test_codec_negative_bit_pool_reads_as_zero() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["bit_pool"] = -50
	assert_int(_codec().decode(data).bit_pool.bits).is_equal(0)


func test_save_newer_version_refused() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["version"] = SaveCodec.VERSION + 1
	var codec: SaveCodec = _codec()
	assert_object(codec.decode(data)).is_null()
	assert_bool(codec.too_new).is_true()


## Fixture: version 0 (the 3b session shape, bits and stash at the top).
func _v0() -> Dictionary:
	return {
		"version": 0,
		"slot": 3,
		"stash": [{ "uid": 5, "id": "scrap_plating", "count": 4 }],
		"bits": 90,
		"unlocks": { },
		"quests": { },
	}


func test_save_upgrade_chain_runs_once() -> void:
	var codec: SaveCodec = _codec()
	var upgraded: Dictionary = codec.upgrade(_v0())
	assert_int(upgraded["version"]).is_equal(SaveCodec.VERSION)
	assert_bool(upgraded.has("stash")).is_false()
	assert_int(upgraded["bit_pool"]).is_equal(90)
	# A second pass leaves a current save alone.
	assert_dict(codec.upgrade(upgraded)).is_equal(upgraded)


func test_save_upgrade_chain_v0_loads() -> void:
	var back: Profile = _codec().decode(_v0())
	assert_int(back.stash.count_of("scrap_plating")).is_equal(4)
	assert_int(back.bit_pool.bits).is_equal(90)
	assert_int(back.slot).is_equal(3)


func test_codec_upgrade_leaves_the_input_untouched() -> void:
	var data: Dictionary = _v0()
	_codec().upgrade(data)
	assert_int(data["version"]).is_equal(0)
	assert_bool(data.has("stash")).is_true()


func test_save_codec_run_section_round_trips() -> void:
	var profile := Profile.new()
	profile.run_in_progress = true
	profile.run_guns = PackedStringArray(["rifle"])
	profile.run_freebie = false
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(SaveCodec.encode(profile))
	assert_array([back.run_in_progress, Array(back.run_guns), back.run_freebie]).is_equal(
		[true, ["rifle"], false]
	)


func test_save_codec_missing_run_section_reads_empty() -> void:
	var data: Dictionary = SaveCodec.encode(Profile.new())
	data.erase("run")
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(data)
	assert_array([Array(back.run_guns), back.run_freebie]).is_equal([[], false])


func test_save_codec_run_gun_never_in_items() -> void:
	var profile := Profile.new()
	profile.run_guns = PackedStringArray(["rifle"])
	var data: Dictionary = SaveCodec.encode(profile)
	assert_str(JSON.stringify(data["items"])).not_contains("rifle")


## Stage 6 (D7): finished entries are kept, so the skip stays unlocked.
func test_save_codec_entries_finished_round_trips() -> void:
	var profile: Profile = _full()
	profile.entries_finished = 4
	var back: Profile = _codec().decode(SaveCodec.encode(profile))
	assert_int(back.entries_finished).is_equal(4)


func test_save_codec_missing_entries_finished_reads_zero() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["stats"].erase("entries_finished")
	assert_int(_codec().decode(data).entries_finished).is_equal(0)


## Bug (owner, 2026-12-12): saves made before the fix hold shared uids; they
## are repaired on load and nothing is lost.
func test_codec_shared_uids_are_repaired_on_load() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	var kept: Array[PodSlot] = [
		PodSlot.make(1, "shotgun", 1),
		PodSlot.make(1, "smg", 1),
		PodSlot.make(2, "gyro_core", 1),
	]
	profile.stash.store(kept)
	profile.guns[0] = PodSlot.make(2, "rifle", 1)
	var back: Profile = _codec().decode(SaveCodec.encode(profile))
	var uids: Dictionary[int, bool] = { back.guns[0].uid: true }
	for slot: PodSlot in back.stash.slots:
		uids[slot.uid] = true
	assert_int(uids.size()).is_equal(4)
	assert_int(back.stash.used()).is_equal(3)


func test_codec_recycling_one_item_after_repair_keeps_the_other() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	var kept: Array[PodSlot] = [PodSlot.make(1, "shotgun", 1), PodSlot.make(1, "smg", 1)]
	profile.stash.store(kept)
	var back: Profile = _codec().decode(SaveCodec.encode(profile))
	var sort: PodSort = PodSort.of_stash(back.stash, GameData.catalog(), GameData.pod())
	sort.send(back.stash.slots[0].uid)
	sort.recycle()
	sort.remove_recycled(back.stash)
	assert_int(back.stash.used()).is_equal(1)
	assert_str(back.stash.slots[0].item_id).is_equal("smg")


func test_save_codec_second_gun_round_trips() -> void:
	var profile := Profile.new()
	profile.guns = [PodSlot.make(1, "rifle", 1), PodSlot.make(2, "revolver", 1)]
	var back: Profile = _codec().decode(SaveCodec.encode(profile))
	assert_str(back.guns[0].item_id).is_equal("rifle")
	assert_str(back.guns[1].item_id).is_equal("revolver")


func test_save_codec_empty_second_slot_stays_empty() -> void:
	var profile := Profile.new()
	profile.guns[0] = PodSlot.make(1, "rifle", 1)
	assert_object(_codec().decode(SaveCodec.encode(profile)).guns[1]).is_null()
