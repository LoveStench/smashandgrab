extends GdUnitTestSuite
## Draft 53: gear's rules, rolled buffs, totals, wearing it, and what the
## implants do in a raid.

var _catalog: ItemCatalog = GameData.catalog()


func _piece(id: String, uid: int = 1, buffs: PackedStringArray = []) -> PodSlot:
	var slot: PodSlot = PodSlot.make(uid, id, 1)
	slot.buffs = buffs
	return slot


func _profile(ids: Array[String]) -> Profile:
	var profile := Profile.new()
	for id: String in ids:
		profile.stash.slots.append(_piece(id, profile.take_uid()))
	return profile


func _raid(stats: Dictionary) -> RaidGear:
	var worn := GearStats.new()
	for stat: String in stats:
		worn.add(stat, stats[stat])
	return RaidGear.new(worn, GearRules.new())


func test_gear_every_type_comes_in_four_rarities_with_a_blueprint() -> void:
	var tiers: Dictionary[String, Array] = { }
	for item: ItemDef in _catalog.items.values():
		if item.kind == "gear":
			tiers.get_or_add(item.gear_type, []).append(item.tier)
			assert_str(_catalog.item(item.blueprint).unlocks).is_equal(item.id)
	assert_int(tiers.size()).is_equal(10)
	for type: String in tiers:
		tiers[type].sort()
		assert_array(tiers[type]).override_failure_message(type).is_equal([0, 1, 2, 3])


func test_roll_gives_two_different_buffs_and_never_its_own_stat() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind != "gear":
			continue
		for rng_seed: int in 25:
			var buffs: PackedStringArray = GearRolls.roll(item, _catalog.gear, rng_seed)
			assert_int(buffs.size()).is_equal(2)
			assert_str(buffs[0]).is_not_equal(buffs[1])
			assert_bool(buffs.has(item.stat)).override_failure_message(item.id).is_false()


func test_roll_damage_only_lands_on_gauntlets_and_implants() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind == "gear":
			var able: bool = _catalog.gear.buffs_for(item).has("damage")
			assert_bool(able).is_equal(item.gear_slot in ["gauntlets", "implant"])


func test_fill_same_copy_rolls_the_same_and_new_copies_differ() -> void:
	var seen: Dictionary[String, bool] = { }
	for uid: int in 30:
		var pair: Array[PodSlot] = [_piece("boots_rare", uid), _piece("boots_rare", uid)]
		GearRolls.fill(pair, _catalog, 99)
		assert_array(Array(pair[0].buffs)).is_equal(Array(pair[1].buffs))
		seen[",".join(pair[0].buffs)] = true
	assert_int(seen.size()).is_greater(5)


func test_fill_keeps_buffs_already_rolled_and_skips_other_items() -> void:
	var slots: Array[PodSlot] = [_piece("boots_rare", 1, ["bits", "stim"]), _piece("rifle", 2)]
	GearRolls.fill(slots, _catalog, 1)
	assert_array(Array(slots[0].buffs)).is_equal(["bits", "stim"])
	assert_bool(slots[1].buffs.is_empty()).is_true()


func test_craft_gear_rolls_fresh_buffs() -> void:
	var profile := Profile.new()
	QuestRules.give_items(profile, { "helmet_common": 2 }, _catalog)
	assert_int(profile.stash.slots.size()).is_equal(2)
	for slot: PodSlot in profile.stash.slots:
		assert_int(slot.buffs.size()).is_equal(2)


func test_stats_add_own_effect_and_buffs_by_rarity() -> void:
	var gear: Array[PodSlot] = [
		_piece("helmet_epic", 1, ["magnet", "bits"]),
		null,
		_piece("boots_common", 2, ["magnet"]),
	]
	var stats: GearStats = GearStats.of(gear, _catalog)
	assert_int(stats.worn).is_equal(2)
	assert_float(stats.total("oxygen")).is_equal(30.0)
	assert_float(stats.total("magnet")).is_equal_approx(0.16, 0.0001)
	assert_float(stats.total("damage")).is_equal(0.0)


func test_wear_swaps_with_the_stash() -> void:
	var profile: Profile = _profile(["helmet_common", "helmet_rare"])
	assert_bool(Wardrobe.wear(profile, 0, 1, _catalog)).is_true()
	assert_bool(Wardrobe.wear(profile, 0, 2, _catalog)).is_true()
	assert_str(profile.gear[0].item_id).is_equal("helmet_rare")
	assert_str(profile.stash.slots[0].item_id).is_equal("helmet_common")


func test_wear_refuses_the_wrong_place_and_unknown_uid() -> void:
	var profile: Profile = _profile(["helmet_common"])
	assert_bool(Wardrobe.wear(profile, 1, 1, _catalog)).is_false()
	assert_bool(Wardrobe.wear(profile, 0, 55, _catalog)).is_false()
	assert_int(profile.stash.slots.size()).is_equal(1)


func test_wear_two_implants_of_one_kind_is_refused_even_across_rarities() -> void:
	var profile: Profile = _profile(["heart_common", "heart_epic", "lure_common"])
	assert_bool(Wardrobe.wear(profile, 4, 1, _catalog)).is_true()
	assert_bool(Wardrobe.wear(profile, 5, 2, _catalog)).is_false()
	assert_bool(Wardrobe.wear(profile, 4, 2, _catalog)).is_true()
	assert_int(Wardrobe.choices(profile, 5, _catalog).size()).is_equal(1)


func test_take_off_needs_stash_room() -> void:
	var profile: Profile = _profile(["armour_common"])
	Wardrobe.wear(profile, 1, 1, _catalog)
	profile.stash.capacity = 0
	assert_bool(Wardrobe.take_off(profile, 1)).is_false()
	profile.stash.capacity = 5
	assert_bool(Wardrobe.take_off(profile, 1)).is_true()
	assert_object(profile.gear[1]).is_null()
	assert_bool(Wardrobe.take_off(profile, 1)).is_false()


func test_stash_and_sort_copies_keep_the_buffs() -> void:
	var stash := Stash.new()
	stash.store([_piece("boots_rare", 4, ["bits", "stim"])])
	var sort: PodSort = PodSort.of_stash(stash, _catalog, GameData.pod())
	assert_array(Array(sort.slots[0].buffs)).is_equal(["bits", "stim"])


func test_soften_armour_cuts_hits_but_not_oxygen_and_is_capped() -> void:
	assert_float(_raid({ "armour": 0.1 }).soften(50.0, "swarm")).is_equal_approx(45.0, 0.001)
	assert_float(_raid({ "armour": 0.1 }).soften(50.0, "oxygen")).is_equal(50.0)
	assert_float(_raid({ "armour": 5.0 }).soften(50.0, "swarm")).is_equal_approx(20.0, 0.001)


func test_adrenal_lasts_its_second_after_a_dash() -> void:
	var gear: RaidGear = _raid({ "adrenal": 0.18 })
	assert_bool(gear.tick(0.1, true)).is_true()
	assert_float(gear.damage_bonus()).is_equal(0.18)
	assert_bool(gear.tick(0.9, false)).is_false()
	assert_bool(gear.tick(0.2, false)).is_true()
	assert_float(gear.damage_bonus()).is_equal(0.0)


func test_clot_heals_every_nth_kill() -> void:
	var gear: RaidGear = _raid({ "clot": 3.0 })
	var healed := PackedFloat32Array()
	for k: int in 6:
		healed.append(gear.on_kill())
	assert_array(Array(healed)).is_equal([0.0, 0.0, 1.0, 0.0, 0.0, 1.0])
	assert_float(_raid({ }).on_kill()).is_equal(0.0)


func test_heart_works_once_and_not_for_oxygen() -> void:
	var gear: RaidGear = _raid({ "heart": 35.0 })
	assert_float(gear.spend_heart("oxygen")).is_equal(0.0)
	assert_float(gear.spend_heart("swarm")).is_equal(35.0)
	assert_float(gear.spend_heart("swarm")).is_equal(0.0)


func test_nerve_rests_between_shocks() -> void:
	var gear: RaidGear = _raid({ "nerve": 20.0 })
	gear.on_hurt("swarm")
	assert_float(gear.shock_due).is_equal(20.0)
	gear.shock_due = 0.0
	gear.on_hurt("swarm")
	assert_float(gear.shock_due).is_equal(0.0)
	gear.tick(1.1, false)
	gear.on_hurt("swarm")
	assert_float(gear.shock_due).is_equal(20.0)


func test_stat_text_reads_shares_as_percent() -> void:
	assert_str(GearRules.stat_text("armour", 0.07)).is_equal("7% less damage taken")
	assert_str(GearRules.stat_text("oxygen", 8.0)).is_equal("+8 s oxygen")


func test_rules_cross_check_catches_bad_buffs() -> void:
	var problems: String = "\n".join(
		GearRules.cross_check(
			{ "buff_count": 2, "buffs": { "luck": { "values": [1], "slots": ["hat"] } } }
		)
	)
	assert_str(problems).contains("'luck' is not a gear stat")
	assert_str(problems).contains("needs 4 values")
	assert_str(problems).contains("'hat' is not a gear slot")
	assert_str(problems).contains("too few buffs")


func test_fill_skips_empty_places() -> void:
	var worn: Array[PodSlot] = [null, _piece("boots_rare", 1)]
	GearRolls.fill(worn, _catalog, 1)
	assert_int(worn[1].buffs.size()).is_equal(2)
