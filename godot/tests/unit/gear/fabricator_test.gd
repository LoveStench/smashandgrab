extends GdUnitTestSuite
## Draft 88: the fabricator keeps a set safe and makes marked copies of it.

const PLACES := GearRules.WORN_SLOTS

var _catalog: ItemCatalog = GameData.catalog()


func _piece(id: String, uid: int, buffs: Array[String]) -> PodSlot:
	var slot: PodSlot = PodSlot.make(uid, id, 1)
	slot.buffs = PackedStringArray(buffs)
	slot.grades = PackedInt32Array([2, 1])
	return slot


## The fabricator open, a helmet and boots in it, and pay for one of each.
func _profile() -> Profile:
	var profile: Profile = TestProgress.profile()
	profile.ritual_level = _catalog.gear.fabricator_from_level
	profile.rack[0] = _piece("helmet_epic", profile.take_uid(), ["max_health", "light"])
	profile.rack[3] = _piece("boots_epic", profile.take_uid(), ["oxygen", "trail"])
	var both: Array[int] = [0, 3]
	profile.bit_pool.bits = Fabricator.bits_for(profile, both, _catalog)
	var parts: Dictionary = Fabricator.parts_for(profile, both, _catalog)
	for part: String in parts:
		ProfileDebug.add_item(profile, part, parts[part], _catalog)
	return profile


func test_fabricator_is_shut_below_its_ritual_level() -> void:
	var profile: Profile = _profile()
	profile.ritual_level -= 1
	assert_bool(Fabricator.is_open(profile, _catalog)).is_false()
	assert_bool(Fabricator.make(profile, [0], _catalog, PLACES)).is_false()


func test_make_rebuilds_what_is_lost_puts_it_on_and_marks_it() -> void:
	var profile: Profile = _profile()
	assert_array(Fabricator.missing(profile)).is_equal([0, 3])
	assert_bool(Fabricator.make(profile, [0, 3], _catalog, PLACES)).is_true()
	assert_array(Fabricator.missing(profile)).is_empty()
	assert_bool(Fabricator.matches(profile.gear[0], profile.rack[0])).is_true()
	assert_bool(profile.gear[0].is_copy).is_true()
	assert_bool(profile.rack[0].is_copy).is_false()
	assert_int(profile.gear[0].uid).is_not_equal(profile.rack[0].uid)
	assert_int(profile.bit_pool.bits).is_equal(0)
	assert_int(profile.stash.used()).is_equal(0)


func test_make_short_of_one_part_makes_nothing() -> void:
	var profile: Profile = _profile()
	profile.stash.take("star_pearl", 1)
	var bits: int = profile.bit_pool.bits
	assert_bool(Fabricator.make(profile, [0, 3], _catalog, PLACES)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(bits)
	assert_int(Wardrobe.worn_count(profile.gear)).is_equal(0)


func test_make_with_the_place_taken_goes_to_the_stash_then_the_claims() -> void:
	for capacity: int in [60, 0]:
		var profile: Profile = _profile()
		profile.gear[0] = _piece("helmet_rare", profile.take_uid(), ["max_health", "light"])
		profile.stash.capacity = capacity
		assert_bool(Fabricator.make(profile, [0], _catalog, PLACES)).is_true()
		assert_str(profile.gear[0].item_id).is_equal("helmet_rare")
		assert_int(profile.stash.count_of("helmet_epic")).is_equal(1 if capacity > 0 else 0)
		assert_int(profile.claims.size()).is_equal(0 if capacity > 0 else 1)
		assert_bool(Fabricator.is_lost(profile, 0)).is_false()


func test_make_never_uses_a_shut_implant_socket() -> void:
	var profile: Profile = _profile()
	profile.rack[4] = _piece("heart_epic", profile.take_uid(), ["max_health", "light"])
	ProfileDebug.add_item(profile, "scrap_plating", 1, _catalog)
	var recipe: Dictionary = _catalog.item("heart_epic").recipe
	for part: String in recipe:
		ProfileDebug.add_item(profile, part, int(recipe[part]), _catalog)
	profile.bit_pool.bits = 1000
	assert_bool(Fabricator.make(profile, [4], _catalog, GearRules.PIECES.size())).is_true()
	assert_object(profile.gear[4]).is_null()
	assert_int(profile.stash.count_of("heart_epic")).is_equal(1)


func test_tuned_copy_no_longer_counts_as_the_piece() -> void:
	var profile: Profile = _profile()
	Fabricator.make(profile, [0], _catalog, PLACES)
	profile.gear[0].grades[1] = 2
	assert_bool(Fabricator.is_lost(profile, 0)).is_true()


func test_slot_in_and_take_out_move_the_one_piece() -> void:
	var profile: Profile = _profile()
	profile.gear[1] = _piece("armour_epic", profile.take_uid(), ["max_health", "pop"])
	var uid: int = profile.gear[1].uid
	assert_bool(Fabricator.slot_in(profile, 2, uid, _catalog)).is_false()
	assert_bool(Fabricator.slot_in(profile, 1, uid, _catalog)).is_true()
	assert_object(profile.gear[1]).is_null()
	assert_int(profile.rack[1].uid).is_equal(uid)
	var room: int = profile.stash.capacity
	profile.stash.capacity = 0
	assert_bool(Fabricator.take_out(profile, 1)).is_false()
	profile.stash.capacity = room
	assert_bool(Fabricator.take_out(profile, 1)).is_true()
	assert_object(profile.rack[1]).is_null()
	assert_int(profile.stash.count_of("armour_epic")).is_equal(1)


func test_rack_never_holds_two_implants_of_one_kind() -> void:
	var profile: Profile = _profile()
	profile.rack[4] = _piece("heart_epic", profile.take_uid(), ["max_health", "light"])
	profile.stash.slots.append(_piece("heart_rare", profile.take_uid(), ["max_health", "light"]))
	assert_array(Fabricator.fitting(profile, 5, _catalog)).is_empty()


func test_lost_set_that_can_be_paid_for_shows_on_the_deck() -> void:
	var profile: Profile = _profile()
	profile.unlocks["gun_bench"] = 1
	var content: ProgressionContent = Session.progression()
	var quests: Dictionary[String, QuestDef] = { }
	var news := DeckNews.new(profile, _catalog, content, quests)
	assert_int(news.at_bench()).is_equal(1)
	profile.bit_pool.bits = 0
	assert_int(news.at_bench()).is_equal(0)


func test_save_keeps_the_rack_and_the_copy_mark() -> void:
	var profile: Profile = _profile()
	Fabricator.make(profile, [0], _catalog, PLACES)
	var raw: Variant = JSON.parse_string(JSON.stringify(SaveCodec.encode(profile)))
	var loaded: Profile = SaveCodec.new(_catalog).decode(raw)
	assert_bool(Fabricator.matches(loaded.rack[3], profile.rack[3])).is_true()
	assert_bool(loaded.rack[0].is_copy).is_false()
	assert_bool(loaded.gear[0].is_copy).is_true()


## Bug (Draft 100 merge): the rack was counted twice, so each load gave its pieces
## new uids.
func test_save_keeps_the_uid_of_a_racked_piece() -> void:
	var profile: Profile = _profile()
	var uid: int = profile.rack[0].uid
	var loaded: Profile = SaveCodec.new(_catalog).decode(SaveCodec.encode(profile))
	assert_int(loaded.rack[0].uid).is_equal(uid)


func test_save_from_before_the_fabricator_loads_with_an_empty_rack() -> void:
	var data: Dictionary = SaveCodec.encode(_profile())
	(data["items"] as Dictionary).erase("rack")
	data["version"] = 6
	var loaded: Profile = SaveCodec.new(_catalog).decode(data)
	assert_int(Wardrobe.worn_count(loaded.rack)).is_equal(0)


func test_pod_slot_copy_keeps_the_mark() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"])
	piece.is_copy = true
	assert_bool(piece.copy().is_copy).is_true()


func test_slot_in_a_taken_bay_changes_nothing() -> void:
	var profile: Profile = _profile()
	var kept: int = profile.rack[0].uid
	var spare: PodSlot = _piece("helmet_rare", profile.take_uid(), ["max_health", "light"])
	profile.stash.slots.append(spare)
	assert_bool(Fabricator.slot_in(profile, 0, spare.uid, _catalog)).is_false()
	assert_int(profile.rack[0].uid).is_equal(kept)
	assert_bool(profile.stash.slots.has(spare)).is_true()


func test_fitting_is_best_rarity_first() -> void:
	var profile: Profile = _profile()
	for id: String in ["helmet_common", "helmet_epic", "boots_epic", "helmet_rare"]:
		profile.stash.slots.append(_piece(id, profile.take_uid(), ["max_health", "light"]))
	var ids: Array = Fabricator.fitting(profile, 0, _catalog).map(
		func(piece: PodSlot) -> String:
			return piece.item_id,
	)
	assert_array(ids).is_equal(["helmet_epic", "helmet_rare", "helmet_common"])


func test_take_out_of_an_empty_bay_does_nothing() -> void:
	var profile: Profile = _profile()
	var used: int = profile.stash.used()
	assert_bool(Fabricator.take_out(profile, 1)).is_false()
	assert_int(profile.stash.used()).is_equal(used)


func test_make_nothing_or_an_empty_bay_is_refused() -> void:
	var profile: Profile = _profile()
	assert_bool(Fabricator.make(profile, [], _catalog, PLACES)).is_false()
	assert_bool(Fabricator.make(profile, [0, 1], _catalog, PLACES)).is_false()
	assert_int(Wardrobe.worn_count(profile.gear)).is_equal(0)


func test_make_needs_no_blueprint() -> void:
	var profile: Profile = _profile()
	for id: String in profile.unlocks.keys():
		assert_bool(id.begins_with(BenchRules.PREFIX)).is_false()
	assert_bool(Fabricator.make(profile, [0], _catalog, PLACES)).is_true()


func test_a_copy_never_changes_with_the_piece() -> void:
	var profile: Profile = _profile()
	Fabricator.make(profile, [0], _catalog, PLACES)
	profile.rack[0].buffs[0] = "damage"
	assert_str(profile.gear[0].buffs[0]).is_equal("max_health")


func test_matches_needs_the_same_item_lines_and_grades() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"])
	assert_bool(Fabricator.matches(piece, piece.copy())).is_true()
	assert_bool(Fabricator.matches(piece, _piece("helmet_rare", 2, ["max_health", "light"]))).is_false()
	assert_bool(Fabricator.matches(piece, _piece("helmet_epic", 2, ["max_health", "pop"]))).is_false()
	var worse: PodSlot = piece.copy()
	worse.grades[0] = 0
	assert_bool(Fabricator.matches(piece, worse)).is_false()


func test_copy_of_a_scorpion_piece_needs_nothing_it_dropped() -> void:
	var profile: Profile = _profile()
	profile.rack[1] = _piece("scorpion_carapace", profile.take_uid(), ["oxygen", "ram"])
	var parts: Dictionary = Fabricator.parts_for(profile, [1], _catalog)
	assert_array(parts.keys()).contains_exactly_in_any_order(["gyro_core", "reliquary_shard"])
	assert_int(parts["gyro_core"]).is_equal(2)
	assert_int(parts["reliquary_shard"]).is_equal(1)
	for part: String in ["merc_core", "club_plate"]:
		assert_bool(_catalog.item("scorpion_carapace").recipe.has(part)).is_true()


func test_copy_of_a_set_piece_costs_more_bits_than_an_epic() -> void:
	var profile: Profile = _profile()
	var epic: int = Fabricator.bits_for(profile, [0], _catalog)
	profile.rack[1] = _piece("scorpion_carapace", profile.take_uid(), ["oxygen", "ram"])
	assert_int(Fabricator.bits_for(profile, [1], _catalog)).is_equal(
		roundi(epic * _catalog.gear.set_copy_scale),
	)
