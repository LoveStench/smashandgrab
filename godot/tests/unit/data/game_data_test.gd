extends GdUnitTestSuite


func test_game_data_player_loads_typed_values() -> void:
	var def: PlayerDef = GameData.player()
	assert_float(def.max_health).is_greater(0.0)
	assert_int(typeof(def.starting_stims)).is_equal(TYPE_INT)


func test_game_data_player_references_resolve() -> void:
	var def: PlayerDef = GameData.player()
	assert_str(GameData.weapon(def.primary_weapon).id).is_equal(def.primary_weapon)
	assert_str(GameData.weapon(def.secondary_weapon).id).is_equal(def.secondary_weapon)
	assert_str(GameData.melee(def.melee).id).is_equal(def.melee)


func test_game_data_swarmer_loads() -> void:
	assert_str(GameData.enemy("swarmer").id).is_equal("swarmer")


func test_game_data_enemy_projectile_rule_player_shots_outpace_swarm() -> void:
	var weapon: WeaponDef = GameData.weapon(GameData.player().primary_weapon)
	assert_float(weapon.projectile_speed).is_greater(GameData.enemy("swarmer").move_speed)


func test_game_data_feel_loads_typed_values() -> void:
	var def: FeelDef = GameData.feel()
	assert_float(def.shake_decay).is_greater(0.0)
	assert_int(typeof(def.gore_droplets)).is_equal(TYPE_INT)


func test_game_data_weapons_load_knockback() -> void:
	assert_float(GameData.weapon("rifle").knockback).is_greater(0.0)


func test_game_data_shotgun_fires_several_pellets() -> void:
	assert_int(GameData.weapon("shotgun").pellets).is_greater(1)


func test_game_data_weapon_without_pellets_fires_one() -> void:
	assert_int(GameData.weapon("rifle").pellets).is_equal(1)


func test_game_data_smg_shorter_range_and_wider_spread_than_rifle() -> void:
	var rifle: WeaponDef = GameData.weapon("rifle")
	var smg: WeaponDef = GameData.weapon("smg")
	assert_float(smg.max_range).is_less(rifle.max_range)
	assert_float(smg.spread_degrees).is_greater(rifle.spread_degrees)


func test_game_data_catalog_loads_items_and_tables() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	assert_object(catalog.item("scrap_plating")).is_not_null()
	assert_object(catalog.table("crate")).is_not_null()
	assert_int(catalog.max_components).is_equal(4)


func test_game_data_every_enemy_names_a_loot_table() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for id: String in RaidLevel.CREATURES:
		assert_object(catalog.table(GameData.enemy(id).loot)) \
				.override_failure_message(id) \
				.is_not_null()


func test_game_data_four_guns_are_take_home_weapons() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for id: String in ["rifle", "smg", "shotgun", "rpg"]:
		assert_str(catalog.item(id).kind).is_equal("weapon")
		assert_object(catalog.item(catalog.item(id).blueprint)).is_not_null()


func test_game_data_crate_loads_one_cell() -> void:
	var crate: ContainerDef = GameData.container("crate")
	assert_float(crate.hp).is_equal(40.0)
	assert_that(crate.footprint()).is_equal(Vector2i(1, 1))
	assert_str(crate.loot).is_equal("crate")


func test_game_data_locker_is_one_tile() -> void:
	var locker: ContainerDef = GameData.container("locker")
	assert_that(locker.footprint()).is_equal(Vector2i(1, 1))
	assert_float(locker.hp).is_greater(GameData.container("crate").hp)


func test_game_data_every_gun_is_louder_than_agro() -> void:
	for id: String in ["rifle", "smg", "shotgun", "rpg", "revolver"]:
		assert_float(GameData.weapon(id).noise).is_greater(GameData.raid().agro_radius)


func test_game_data_brute_smashes_containers_swarmer_does_not() -> void:
	assert_float(GameData.enemy("brute").container_bash).is_greater(0.0)
	assert_float(GameData.enemy("swarmer").container_bash).is_equal(0.0)


## Draft 40: threat is hard to push down: a grace, then a slow fall.
func test_game_data_raid_threat_falls_slowly_after_a_grace() -> void:
	var raid: RaidDef = GameData.raid()
	assert_float(raid.threat_grace_seconds).is_greater(1.0)
	assert_float(raid.threat_fall_per_second).is_between(0.5, 3.0)
	assert_float(raid.wake_chain_radius).is_greater(0.0)


func test_game_data_feel_has_damage_feedback() -> void:
	var feel: FeelDef = GameData.feel()
	assert_float(feel.hurt_flash_alpha).is_greater(0.0)
	assert_float(feel.low_health_fraction).is_between(0.05, 0.5)
	assert_float(feel.hitstop_hurt).is_greater(0.0)


func test_game_data_horde_cap_within_swarm_budget() -> void:
	assert_int(GameData.raid().horde_max_awake).is_between(1, 300)


## Draft 57: a blueprint has the rarity of the item it builds (was prismatic).
func test_game_data_blueprints_match_the_item_they_build() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for item: ItemDef in catalog.items.values():
		if item.kind == "blueprint":
			assert_int(item.tier).override_failure_message(item.id).is_equal(
				catalog.item(item.unlocks).tier
			)


func test_game_data_prismatic_rolls_are_under_two_percent() -> void:
	for id: String in ["small_creature", "medium_creature", "brute", "nest", "crate", "locker"]:
		var table: LootTableDef = GameData.catalog().table(id)
		assert_float(LootRoller.share_at_least(table, 100.0, Rarity.PRISMATIC)) \
				.override_failure_message(id) \
				.is_less(0.02)


## Draft 30 prices; Draft 40: no ammo.
func test_game_data_mothership_matches_draft_40() -> void:
	var def: MothershipDef = GameData.mothership()
	assert_array([def.stim_price, def.grenade_price]).is_equal([40, 40])
	assert_array([def.freebie_weapon, def.freebie_stims, def.freebie_grenades]).is_equal(
		["smg", 1, 1]
	)
	assert_array([def.own_stims, def.own_grenades]).is_equal([1, 1])


func test_mothership_cross_check_freebie_over_a_cap() -> void:
	var problems: PackedStringArray = MothershipDef.cross_check(
		{ "freebie_stims": 6, "freebie_grenades": 9 },
		{ "stim_cap": 5, "grenade_cap": 5 },
	)
	assert_int(problems.size()).is_equal(2)


func test_mothership_cross_check_own_kit_over_a_cap() -> void:
	var problems: PackedStringArray = MothershipDef.cross_check(
		{ "own_stims": 6, "own_grenades": 1 },
		{ "stim_cap": 5, "grenade_cap": 5 },
	)
	assert_int(problems.size()).is_equal(1)


func test_mothership_cross_check_clean_data_passes() -> void:
	var problems: PackedStringArray = MothershipDef.cross_check(
		{ "freebie_stims": 1, "freebie_grenades": 1 },
		{ "stim_cap": 5, "grenade_cap": 5 },
	)
	assert_int(problems.size()).is_equal(0)


## The freebie SMG is the bay's grey gun: never found, only kept by extracting
## with it (owner feedback 2026-12-11).
func test_game_data_smg_is_grey_and_in_no_loot_table() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	assert_str(catalog.item("smg").rarity).is_equal("common")
	for path: String in DirAccess.get_files_at("res://data/loot"):
		var text: String = FileAccess.get_file_as_string("res://data/loot".path_join(path))
		assert_str(text).override_failure_message(path).not_contains("\"item\": \"smg\"")


func test_game_data_rpg_is_purple_and_drops() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	assert_str(catalog.item("rpg").rarity).is_equal("epic")
	assert_array(Array(catalog.table("crate").entry_items)).contains(["rpg"])


func test_game_data_every_item_has_flavour() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	for path: String in DirAccess.get_files_at("res://data/items"):
		var def: ItemDef = catalog.item(path.get_basename())
		assert_str(def.flavour).override_failure_message(path).is_not_empty()


## Owner, Draft 50: the launch rams the hulk in 3-4 s, counting the raid's
## dock landing (InsertionIntro) after it.
func test_game_data_entry_launch_with_landing_takes_three_to_four_seconds() -> void:
	var total: float = GameData.entry().total_seconds() + InsertionIntro.HOLD_SECONDS
	assert_float(total).is_between(3.0, 4.0)


func test_game_data_buffs_cover_the_six_starter_stats() -> void:
	var stats: Array[String] = []
	for buff: BuffDef in GameData.buffs():
		stats.append(buff.stat)
	stats.sort()
	var expected: Array[String] = BuffDef.STATS.duplicate()
	expected.sort()
	assert_array(stats).is_equal(expected)


func test_game_data_buff_slots_come_from_the_raid() -> void:
	assert_int(GameData.raid().buff_slots).is_equal(3)
	assert_int(GameData.raid().buff_max_stacks).is_equal(3)


func test_game_data_entry_cues_are_all_in_the_cue_table() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in [
		"power_up",
		"power_up_drop",
		"buff_replaced",
		"entry_flight",
		"entry_overdrive",
		"afterburner",
		"insertion_warning",
		"hull_impact",
		"insertion_crash",
		"insertion_land",
	]:
		assert_bool(cues.has(id)).override_failure_message(id).is_true()


## Draft 36 (owner playtest): one punch opens any container.
func test_game_data_one_punch_breaks_every_container() -> void:
	var punch: MeleeDef = GameData.melee(GameData.player().melee)
	for path: String in DirAccess.get_files_at("res://data/containers"):
		var box: ContainerDef = GameData.container(path.get_basename())
		assert_float(punch.container_damage).override_failure_message(path).is_greater_equal(box.hp)
