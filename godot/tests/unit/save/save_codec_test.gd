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
	profile.event_window = 247500
	profile.event_level = 2
	profile.ritual_level = 3
	profile.rituals_done = 8
	profile.part_misses = 4
	profile.radiant_level["mabel_brasswell"] = 1
	profile.summons[1] = HulkSummon.make(
		77,
		"hard",
		PackedStringArray(["flesh", "science"]),
		HulkSummon.MAJOR,
	)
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
	assert_array([back.offer_window, back.event_window]).is_equal([990001, 247500])
	assert_bool(back.run_in_progress).is_true()


func test_codec_round_trip_keeps_the_debug_mark() -> void:
	var profile := Profile.new()
	profile.debug = true
	assert_bool(SaveCodec.new().decode(SaveCodec.encode(profile)).debug).is_true()


func test_codec_save_without_a_debug_mark_is_a_real_one() -> void:
	var data: Dictionary = SaveCodec.encode(Profile.new())
	data.erase("debug")
	assert_bool(SaveCodec.new().decode(data).debug).is_false()


func test_codec_round_trip_keeps_the_rituals() -> void:
	var back: Profile = _codec().decode(
		JSON.parse_string(JSON.stringify(SaveCodec.encode(_full())))
	)
	assert_array([back.ritual_level, back.rituals_done, back.part_misses]).is_equal([3, 8, 4])
	assert_array([back.event_level, back.radiant_level["mabel_brasswell"]]).is_equal([2, 1])
	assert_object(back.summons[0]).is_null()
	assert_dict(back.summons[1].to_dict()).is_equal(_full().summons[1].to_dict())


func test_codec_round_trip_keeps_the_shop_stock() -> void:
	var profile: Profile = _full()
	profile.shop_window = 991000
	profile.shop_lots = { "mabel_brasswell": ["rifle", "", "rpg"] }
	var back: Profile = _codec().decode(
		JSON.parse_string(JSON.stringify(SaveCodec.encode(profile)))
	)
	assert_int(back.shop_window).is_equal(991000)
	assert_dict(back.shop_lots).is_equal(profile.shop_lots)


## Stock is not the player's goods: an unknown item in it never refuses a save.
func test_codec_odd_shop_stock_is_dropped_not_refused() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["shops"] = {
		"window": 5,
		"lots": { "a": ["no_such_item", "", ""], "b": ["rifle"], "c": 3, "d": ["", "", ""] },
	}
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(data)
	assert_object(back).is_not_null()
	assert_array(back.shop_lots.keys()).is_equal(["d"])


func test_codec_save_from_before_the_shops_has_no_stock() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["version"] = 5
	data.erase("shops")
	assert_dict(_codec().decode(data).shop_lots).is_empty()


func test_codec_ritual_level_is_its_own_section_not_an_item_or_unlock() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	assert_int(data["rituals"]["level"]).is_equal(3)
	assert_bool((data["unlocks"] as Dictionary).has("ritual_level")).is_false()


func test_codec_save_from_before_rituals_starts_at_level_zero() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["version"] = 4
	data.erase("rituals")
	data.erase("radiant_level")
	data["offer"] = { "small_window": 990001, "rerolls": 2, "event_window": 247500 }
	var back: Profile = _codec().decode(data)
	assert_object(back).is_not_null()
	assert_array([back.ritual_level, back.event_level]).is_equal([0, 0])
	assert_array(back.summons).is_equal([null, null, null])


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


## Draft 50: the bullet hell and its skip are gone, so the finished-entry
## count is no longer kept. A save that still holds it loads, and drops it.
func test_save_codec_old_entries_finished_is_dropped() -> void:
	var data: Dictionary = SaveCodec.encode(_full())
	data["stats"]["entries_finished"] = 4
	var back: Profile = _codec().decode(data)
	assert_int(back.runs).is_equal(_full().runs)
	assert_bool(SaveCodec.encode(back)["stats"].has("entries_finished")).is_false()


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


func test_codec_round_trip_keeps_worn_gear_and_its_buffs() -> void:
	var profile := Profile.new()
	profile.gear[0] = PodSlot.make(3, "helmet_rare", 1)
	profile.gear[0].buffs = ["bits", "magnet"]
	profile.gear[7] = PodSlot.make(4, "heart_epic", 1)
	profile.run_gear = 2
	var codec := SaveCodec.new(GameData.catalog())
	var text: String = JSON.stringify(SaveCodec.encode(profile))
	var back: Profile = codec.decode(JSON.parse_string(text))
	assert_str(codec.error).is_empty()
	assert_array(Array(back.gear[0].buffs)).is_equal(["bits", "magnet"])
	assert_str(back.gear[7].item_id).is_equal("heart_epic")
	assert_object(back.gear[1]).is_null()
	assert_int(back.run_gear).is_equal(2)


func test_codec_round_trip_keeps_grades_and_an_inherited_line() -> void:
	var profile := Profile.new()
	profile.gear[0] = PodSlot.make(3, "helmet_rare", 1)
	profile.gear[0].buffs = ["bits", "riposte", "cut"]
	profile.gear[0].grades = PackedInt32Array([0, 2, 1])
	var text: String = JSON.stringify(SaveCodec.encode(profile))
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(JSON.parse_string(text))
	assert_array(Array(back.gear[0].buffs)).is_equal(["bits", "riposte", "cut"])
	assert_array(Array(back.gear[0].grades)).is_equal([0, 2, 1])


func test_codec_gear_from_before_grades_gets_new_lines() -> void:
	var data: Dictionary = SaveCodec.encode(Profile.new())
	data["items"]["stash"] = [
		{ "uid": 4, "id": "boots_rare", "count": 1, "buffs": ["melee", "stim"] },
	]
	var piece: PodSlot = SaveCodec.new(GameData.catalog()).decode(data).stash.slots[0]
	assert_int(piece.buffs.size()).is_equal(2)
	assert_int(piece.grades.size()).is_equal(2)
	assert_bool(piece.buffs.has("melee")).is_false()


## Draft 88: the fabricator's rack, and the mark on a copy.
func test_codec_rack_and_copies_round_trip() -> void:
	var profile := Profile.new()
	profile.rack[0] = TestGear.piece(profile.take_uid(), "helmet_epic", ["oxygen", "pop"], [2, 1])
	profile.gear[0] = profile.rack[0].copy()
	profile.gear[0].uid = profile.take_uid()
	profile.gear[0].is_copy = true
	var text: String = JSON.stringify(SaveCodec.encode(profile))
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(JSON.parse_string(text))
	assert_array(Array(back.rack[0].buffs)).is_equal(["oxygen", "pop"])
	assert_array(Array(back.rack[0].grades)).is_equal([2, 1])
	assert_bool(back.rack[0].is_copy).is_false()
	assert_bool(back.gear[0].is_copy).is_true()
	assert_object(back.rack[1]).is_null()


func test_codec_save_from_before_the_rack_has_an_empty_one() -> void:
	var data: Dictionary = SaveCodec.encode(Profile.new())
	data["version"] = 6
	(data["items"] as Dictionary).erase("rack")
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(data)
	assert_int(Wardrobe.worn_count(back.rack)).is_equal(0)


func test_codec_version_2_save_loads_with_no_gear() -> void:
	var data: Dictionary = SaveCodec.encode(Profile.new())
	data["version"] = 2
	var back: Profile = SaveCodec.new(GameData.catalog()).decode(data)
	assert_int(Wardrobe.worn_count(back.gear)).is_equal(0)


func test_codec_worn_gear_gets_its_own_uid() -> void:
	var profile := Profile.new()
	profile.gear[0] = PodSlot.make(1, "helmet_rare", 1)
	profile.stash.store([PodSlot.make(1, "smg", 1)])
	profile.separate_uids()
	assert_int(profile.stash.slots[0].uid).is_not_equal(profile.gear[0].uid)


func test_codec_racked_gear_gets_its_own_uid() -> void:
	var profile := Profile.new()
	profile.rack[0] = PodSlot.make(1, "helmet_rare", 1)
	profile.stash.store([PodSlot.make(1, "smg", 1)])
	profile.separate_uids()
	assert_int(profile.stash.slots[0].uid).is_not_equal(profile.rack[0].uid)


## Draft 58: a pair and every mod on both guns come back.
func test_codec_mods_and_pairs_round_trip() -> void:
	var profile := Profile.new()
	profile.guns[0] = PodSlot.make(profile.take_uid(), "smg", 1)
	profile.guns[0].set_mod(1, "quick_feed")
	profile.guns[0].off_hand = PodSlot.make(profile.take_uid(), "smg", 1)
	profile.guns[0].off_hand.set_mod(0, "scorcher")
	var text: String = JSON.stringify(SaveCodec.encode(profile))
	var back: Profile = _codec().decode(JSON.parse_string(text))
	assert_str(back.guns[0].mod_in(1)).is_equal("quick_feed")
	assert_str(back.guns[0].mod_in(0)).is_empty()
	assert_str(back.guns[0].off_hand.mod_in(0)).is_equal("scorcher")
