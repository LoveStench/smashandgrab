extends GdUnitTestSuite


func test_game_data_player_loads_typed_values() -> void:
	var def: PlayerDef = GameData.player()
	assert_float(def.max_health).is_greater(0.0)
	assert_int(typeof(def.starting_ammo)).is_equal(TYPE_INT)


func test_game_data_player_references_resolve() -> void:
	var def: PlayerDef = GameData.player()
	assert_str(GameData.weapon(def.primary_weapon).id).is_equal(def.primary_weapon)
	assert_str(GameData.weapon(def.sidearm).id).is_equal(def.sidearm)
	assert_str(GameData.melee(def.melee).id).is_equal(def.melee)


func test_game_data_sidearm_never_runs_out() -> void:
	assert_int(GameData.weapon(GameData.player().sidearm).ammo_per_shot).is_equal(0)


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


func test_game_data_player_starts_within_the_ammo_cap() -> void:
	var def: PlayerDef = GameData.player()
	assert_int(def.ammo_cap).is_greater(0)
	assert_int(def.starting_ammo).is_less_equal(def.ammo_cap)


func test_game_data_every_gun_is_louder_than_agro() -> void:
	for id: String in ["rifle", "smg", "shotgun", "rpg", "revolver"]:
		assert_float(GameData.weapon(id).noise).is_greater(GameData.raid().agro_radius)


func test_game_data_brute_smashes_containers_swarmer_does_not() -> void:
	assert_float(GameData.enemy("brute").container_bash).is_greater(0.0)
	assert_float(GameData.enemy("swarmer").container_bash).is_equal(0.0)


## Draft 36 (owner playtest): threat no longer drains when it is quiet.
## Draft 39: an angered horde is a wave with a cool-off after it.
func test_game_data_raid_threat_never_drains_and_the_horde_has_a_cool_off() -> void:
	var raid: RaidDef = GameData.raid()
	assert_float(raid.threat_drain_per_second).is_equal(0.0)
	assert_int(raid.horde_size).is_between(50, 1000)
	assert_float(raid.horde_cool_seconds).is_greater(0.0)
	assert_float(raid.wake_chain_radius).is_greater(0.0)


func test_game_data_feel_has_damage_feedback() -> void:
	var feel: FeelDef = GameData.feel()
	assert_float(feel.hurt_flash_alpha).is_greater(0.0)
	assert_float(feel.low_health_fraction).is_between(0.05, 0.5)
	assert_float(feel.hitstop_hurt).is_greater(0.0)


func test_game_data_horde_cap_within_swarm_budget() -> void:
	assert_int(GameData.raid().horde_max_awake).is_between(1, 300)


## Draft 29: every blueprint is prismatic, so they are the rarest drops.
func test_game_data_blueprints_are_prismatic() -> void:
	for id: String in ["rifle_blueprint", "smg_blueprint", "shotgun_blueprint"]:
		assert_int(GameData.catalog().item(id).tier).override_failure_message(id).is_equal(
			Rarity.PRISMATIC
		)


func test_game_data_prismatic_rolls_are_under_two_percent() -> void:
	for id: String in ["small_creature", "medium_creature", "brute", "nest", "crate", "locker"]:
		var table: LootTableDef = GameData.catalog().table(id)
		assert_float(LootRoller.share_at_least(table, 100.0, Rarity.PRISMATIC)) \
				.override_failure_message(id) \
				.is_less(0.02)


## Draft 30 prices; Draft 36 raised the ammo amounts.
func test_game_data_mothership_matches_draft_36() -> void:
	var def: MothershipDef = GameData.mothership()
	assert_array(
		[def.free_ammo, def.ammo_lot, def.ammo_lot_price, def.stim_price, def.grenade_price]
	).is_equal([200, 60, 15, 40, 40])
	assert_array([def.freebie_weapon, def.freebie_ammo, def.freebie_stims, def.freebie_grenades]).is_equal(
		["smg", 250, 1, 1]
	)


func test_game_data_free_ration_plus_five_lots_fills_the_ammo_cap() -> void:
	var def: MothershipDef = GameData.mothership()
	assert_int(def.free_ammo + 5 * def.ammo_lot).is_equal(GameData.player().ammo_cap)


func test_mothership_cross_check_freebie_over_a_cap() -> void:
	var problems: PackedStringArray = MothershipDef.cross_check(
		{ "freebie_ammo": 400, "freebie_stims": 1, "freebie_grenades": 9, "free_ammo": 100 },
		{ "ammo_cap": 350, "stim_cap": 5, "grenade_cap": 5 },
	)
	assert_int(problems.size()).is_equal(2)


func test_mothership_cross_check_clean_data_passes() -> void:
	var problems: PackedStringArray = MothershipDef.cross_check(
		{ "freebie_ammo": 150, "freebie_stims": 1, "freebie_grenades": 1, "free_ammo": 100 },
		{ "ammo_cap": 350, "stim_cap": 5, "grenade_cap": 5 },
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
	var text: String = FileAccess.get_file_as_string("res://data/loot/crate.json")
	assert_str(text).contains("\"item\": \"rpg\"")


func test_game_data_every_item_has_flavour() -> void:
	for path: String in DirAccess.get_files_at("res://data/items"):
		var def: ItemDef = GameData.catalog().item(path.get_basename())
		assert_str(def.flavour).override_failure_message(path).is_not_empty()


## Stage 6: the entry's content loads and hangs together.
func test_game_data_entry_foes_are_the_four_hulk_creatures() -> void:
	var ids: Array[String] = []
	for foe: EntryFoeDef in GameData.entry_foes():
		ids.append(foe.id)
	assert_array(ids).is_equal(["brood_mother", "drifter", "gullet", "spore_pod"])


func test_game_data_entry_foes_draw_from_raid_creature_atlases() -> void:
	for foe: EntryFoeDef in GameData.entry_foes():
		assert_bool(FileAccess.file_exists("res://data/enemies/%s.json" % foe.sprite)) \
				.override_failure_message(foe.id).is_true()


func test_game_data_buffs_cover_the_six_starter_stats() -> void:
	var stats: Array[String] = []
	for buff: BuffDef in GameData.buffs():
		stats.append(buff.stat)
	stats.sort()
	var expected: Array[String] = BuffDef.STATS.duplicate()
	expected.sort()
	assert_array(stats).is_equal(expected)


func test_game_data_entry_waves_fit_inside_the_shmup() -> void:
	var def: EntryDef = GameData.entry()
	var length: float = def.shmup_seconds
	for spawn: EntrySpawn in GameData.entry_waves().spawns(def.density(100) - 1.0, 1, 100):
		assert_float(spawn.at).is_less(length)


func test_game_data_entry_waves_have_set_carriers() -> void:
	var carriers: int = 0
	for spawn: EntrySpawn in GameData.entry_waves().spawns(0.0, 1):
		if spawn.carrier:
			carriers += 1
	assert_int(carriers).is_greater_equal(GameData.entry().buff_slots)


func test_game_data_entry_cues_are_all_in_the_cue_table() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	for id: String in [
		"entry_spread",
		"entry_laser",
		"entry_foe_hit",
		"entry_foe_pop",
		"entry_foe_shot",
		"defence_pulse",
		"ship_hit",
		"buff_lost",
		"power_up",
		"buff_replaced",
		"entry_flight",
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


## Draft 36: every gun gets at least eight seconds of held fire from a full pool.
func test_game_data_full_pool_lasts_every_gun_eight_seconds() -> void:
	for id: String in ["rifle", "smg", "shotgun", "rpg"]:
		var gun: WeaponDef = GameData.weapon(id)
		var cycle: float = gun.volley / gun.fire_rate + gun.volley_pause
		var rounds_a_second: float = gun.volley * gun.ammo_per_shot / cycle
		assert_float(GameData.player().ammo_cap / rounds_a_second) \
				.override_failure_message(id) \
				.is_greater(8.0)


## Draft 36: the fight at 69% is clearly bigger than at 27%. Counts bullets
## fired over the whole shmup with nobody shooting back.
func test_game_data_entry_at_69_fires_twice_the_bullets_of_27() -> void:
	assert_int(_entry_bullets(69)).is_greater(_entry_bullets(27) * 2)


func _entry_bullets(threat: int) -> int:
	var run := EntryRun.new(
		GameData.entry(),
		GameData.entry_foes(),
		GameData.entry_waves(),
		GameData.buffs(),
		threat,
		5,
	)
	var fired: int = 0
	var before: int = 0
	while not run.finished:
		run.ship.guard = 1.0
		run.step(1.0 / 30.0, Vector2.ZERO, false, false)
		fired += maxi(run.bullets.count - before, 0)
		before = run.bullets.count
	return fired


## Draft 37 (owner): the entry is engaging from the start, not a loading
## screen. Even on the calmest hulk, with the player holding fire, bullets are
## in the air within a second and the field never goes quiet for long.
func test_game_data_entry_opens_with_a_fight_at_the_lowest_threat() -> void:
	var run := EntryRun.new(
		GameData.entry(),
		GameData.entry_foes(),
		GameData.entry_waves(),
		GameData.buffs(),
		0,
		5,
	)
	var first_bullet: float = INF
	var quiet: float = 0.0
	var longest_quiet: float = 0.0
	while not run.finished:
		run.ship.guard = 1.0
		run.step(1.0 / 60.0, Vector2(sin(run.clock * 2.0), 0.0), true, false)
		if run.bullets.count > 0:
			first_bullet = minf(first_bullet, run.clock)
		quiet = 0.0 if run.bullets.count >= 10 else quiet + 1.0 / 60.0
		longest_quiet = maxf(longest_quiet, quiet)
	assert_float(first_bullet).is_less(0.75)
	assert_float(longest_quiet).is_less(1.5)
