extends GdUnitTestSuite
## Drafts 53 and 76: gear's rules, rolled lines, totals, wearing it, and what the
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
		if item.kind == "gear" and item.gear_set.is_empty():
			tiers.get_or_add(item.gear_type, []).append(item.tier)
			assert_str(_catalog.item(item.blueprint).unlocks).is_equal(item.id)
	assert_int(tiers.size()).is_equal(10)
	for type: String in tiers:
		tiers[type].sort()
		assert_array(tiers[type]).override_failure_message(type).is_equal([0, 1, 2, 3])


func test_roll_gives_one_stat_and_one_build_line_and_never_its_own_stat() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind != "gear":
			continue
		for rng_seed: int in 25:
			var piece: PodSlot = _piece(item.id)
			GearRolls.roll(piece, item, _catalog.gear, rng_seed)
			assert_int(piece.buffs.size()).is_equal(2)
			assert_int(piece.grades.size()).is_equal(2)
			assert_str(_catalog.gear.build_of(piece.buffs[0])).is_empty()
			assert_str(_catalog.gear.build_of(piece.buffs[1])).is_not_empty()
			assert_bool(piece.buffs.has(item.stat)).override_failure_message(item.id).is_false()


func test_roll_on_a_plain_hulk_gives_two_different_stat_lines() -> void:
	for rng_seed: int in 40:
		var piece: PodSlot = _piece("boots_rare")
		GearRolls.roll(piece, _catalog.item("boots_rare"), _catalog.gear, rng_seed, true)
		assert_int(piece.buffs.size()).is_equal(2)
		assert_str(piece.buffs[0]).is_not_equal(piece.buffs[1])
		for stat: String in piece.buffs:
			assert_str(_catalog.gear.build_of(stat)).is_empty()


func test_only_easy_hulks_have_plain_gear() -> void:
	for def: DifficultyDef in Session.level_content().difficulties:
		assert_bool(def.plain_gear).override_failure_message(def.id).is_equal(def.id == "easy")


func test_roll_every_grade_comes_up_the_top_one_least() -> void:
	var seen: Array[int] = [0, 0, 0]
	for rng_seed: int in 600:
		var piece: PodSlot = _piece("boots_rare")
		GearRolls.roll(piece, _catalog.item("boots_rare"), _catalog.gear, rng_seed)
		for grade: int in piece.grades:
			seen[grade] += 1
	assert_int(seen[2]).is_greater(0)
	assert_int(seen[0]).is_greater(seen[1])
	assert_int(seen[1]).is_greater(seen[2])


func test_every_line_reads_and_gives_something_at_every_rarity_and_grade() -> void:
	for stat: String in _catalog.gear.buffs:
		assert_bool(ItemStats.GEAR.has(stat)).override_failure_message(stat).is_true()
		for tier: int in GearRules.TIERS:
			var last: float = 0.0
			for grade: int in GearRules.GRADES:
				var amount: float = _catalog.gear.buff_amount(stat, tier, grade)
				var why: String = "%s rarity %d grade %d" % [stat, tier, grade]
				assert_float(amount).override_failure_message(why).is_greater(0.0)
				assert_float(amount).override_failure_message(why).is_greater_equal(last)
				assert_float(GearRules.shown(stat, amount)).is_greater(0.0)
				last = amount


func test_stats_only_the_best_four_of_a_line_count() -> void:
	var gear: Array[PodSlot] = []
	for k: int in 5:
		var piece: PodSlot = _piece("clot_epic", k, ["cut"])
		piece.grades = PackedInt32Array([0 if k == 2 else 2])
		gear.append(piece)
	assert_float(GearStats.of(gear, _catalog).total("cut")).is_equal_approx(2.4, 0.0001)


func test_stats_any_fire_or_dash_line_gives_its_start_once() -> void:
	var gear: Array[PodSlot] = [_piece("armour_epic", 1, ["pop"]), _piece("boots_epic", 2, ["pop"])]
	var stats: GearStats = GearStats.of(gear, _catalog)
	assert_float(stats.total("light")).is_equal_approx(0.12, 0.0001)
	assert_float(stats.total("ram")).is_equal(0.0)
	stats = GearStats.of([_piece("helmet_epic", 1, ["slick", "bits", "ram"])], _catalog)
	assert_float(stats.total("ram")).is_equal(55.0)


func test_roll_damage_only_lands_on_gauntlets_and_implants() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind == "gear":
			var able: bool = _catalog.gear.buffs_for(item).has("damage")
			assert_bool(able).is_equal(item.gear_slot in ["gauntlets", "implant"])
			assert_bool(_catalog.gear.buffs_for(item, true).has("damage")).is_false()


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


func test_slipstream_and_hard_to_hold_last_a_second_after_a_dash() -> void:
	var gear: RaidGear = _raid({ "slip": 0.2, "slick": 0.1, "cut": 0.5 })
	assert_float(gear.slash_scale()).is_equal_approx(1.5, 0.0001)
	gear.tick(0.1, true)
	assert_float(gear.slash_scale()).is_equal_approx(1.8, 0.0001)
	assert_float(gear.soften(50.0, "swarm")).is_equal_approx(45.0, 0.001)
	assert_float(gear.soften(50.0, "oxygen")).is_equal(50.0)
	gear.tick(1.1, false)
	assert_float(gear.damage_bonus()).is_equal(0.0)
	assert_float(gear.soften(50.0, "swarm")).is_equal(50.0)


func test_red_mist_guards_after_a_slash_and_says_so_once() -> void:
	var gear: RaidGear = _raid({ "guard": 0.1 })
	assert_bool(gear.on_slash()).is_true()
	assert_bool(gear.on_slash()).is_false()
	assert_float(gear.soften(50.0, "swarm")).is_equal_approx(45.0, 0.001)
	gear.tick(1.1, false)
	assert_float(gear.soften(50.0, "swarm")).is_equal(50.0)


func test_blood_price_needs_three() -> void:
	var gear: RaidGear = _raid({ "drink": 0.3 })
	assert_float(gear.slash_heal(2)).is_equal(0.0)
	assert_float(gear.slash_heal(3)).is_equal_approx(0.3, 0.0001)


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
	assert_str(GearRules.stat_text("drink", 0.3)).is_equal("Slashing three or more heals 0.3")


func test_rules_cross_check_catches_bad_buffs() -> void:
	var problems: String = "\n".join(
		GearRules.cross_check(
			{ "buff_count": 2, "buffs": { "luck": { "values": [1], "slots": ["hat"] } } }
		)
	)
	assert_str(problems).contains("'luck' is not a gear stat")
	assert_str(problems).contains("needs 3 values")
	assert_str(problems).contains("'hat' is not a gear slot")
	assert_str(problems).contains("too few buffs")
	assert_str(problems).contains("no build line")


func test_fill_skips_empty_places() -> void:
	var worn: Array[PodSlot] = [null, _piece("boots_rare", 1)]
	GearRolls.fill(worn, _catalog, 1)
	assert_int(worn[1].buffs.size()).is_equal(2)


func _scorpion_set(count: int) -> Array[PodSlot]:
	var pieces: Array[PodSlot] = []
	for id: String in ["scorpion_hood", "scorpion_carapace", "scorpion_grips", "scorpion_legs"]:
		if pieces.size() < count:
			pieces.append(PodSlot.make(pieces.size() + 1, id, 1))
	return pieces


func test_set_two_pieces_barrel_and_four_charge() -> void:
	var found: Array = []
	for count: int in range(1, 5):
		var stats: GearStats = GearStats.of(_scorpion_set(count), _catalog)
		found.append([stats.total("barrel") > 0.0, stats.total("charge") > 0.0])
	assert_array(found).is_equal([[false, false], [true, false], [true, false], [true, true]])


func test_set_piece_by_itself_matches_the_epic_of_its_slot() -> void:
	for piece: PodSlot in _scorpion_set(4):
		var item: ItemDef = _catalog.item(piece.item_id)
		var epic: ItemDef = _catalog.item("%s_epic" % item.gear_slot)
		assert_str(item.stat).is_equal(epic.stat)
		assert_float(item.amount).is_equal(epic.amount)
		assert_float(GearStats.of_piece(piece, _catalog).total("barrel")).is_equal(0.0)


func test_set_lines_name_the_set_and_each_bonus() -> void:
	assert_int(_catalog.gear.set_lines(_catalog.item("scorpion_hood")).size()).is_equal(3)
	assert_array(Array(_catalog.gear.set_lines(_catalog.item("helmet_epic")))).is_empty()


func test_set_lint_reports_bad_counts_and_stats() -> void:
	var data: Dictionary = GameData.read_json("res://data/gear.json", PackedStringArray())
	data["sets"] = { "x": { "name": "X", "bonuses": { "9": { "mood": 1 } } }, "y": { } }
	var problems: String = "\n".join(GearRules.cross_check(data))
	assert_str(problems).contains("'9' is not a number of pieces")
	assert_str(problems).contains("unknown 'mood'")
	assert_str(problems).contains("set 'y' needs")
