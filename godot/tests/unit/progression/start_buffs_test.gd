extends GdUnitTestSuite


func _rack(slots: int) -> StartBuffs:
	var picks := StartBuffs.new()
	picks.slots = slots
	picks.price = 60
	picks.stock = GameData.progression().def.stock(slots)
	return picks


func test_toggle_picks_then_puts_back() -> void:
	var picks: StartBuffs = _rack(1)
	assert_int(picks.toggle("damage_up", 60)).is_equal(StartBuffs.Pick.ADDED)
	assert_int(picks.cost()).is_equal(60)
	assert_int(picks.toggle("damage_up", 0)).is_equal(StartBuffs.Pick.REMOVED)
	assert_int(picks.cost()).is_equal(0)


func test_toggle_refuses_without_slot_stock_or_bits() -> void:
	var picks: StartBuffs = _rack(1)
	assert_int(picks.toggle("damage_up", 59)).is_equal(StartBuffs.Pick.SHORT)
	assert_int(picks.toggle("magnet_up", 999)).is_equal(StartBuffs.Pick.LOCKED)
	picks.toggle("damage_up", 999)
	assert_int(picks.toggle("max_health_up", 999)).is_equal(StartBuffs.Pick.NO_SLOT)
	assert_int(_rack(0).toggle("damage_up", 999)).is_equal(StartBuffs.Pick.LOCKED)


func test_trim_drops_the_newest_until_it_is_paid_for() -> void:
	var picks: StartBuffs = _rack(2)
	picks.toggle("damage_up", 999)
	picks.toggle("oxygen_up", 999)
	picks.trim(100)
	assert_array(picks.picked).is_equal(["damage_up"])


func test_to_run_holds_one_stack_of_each() -> void:
	var picks: StartBuffs = _rack(2)
	picks.toggle("damage_up", 999)
	picks.toggle("oxygen_up", 999)
	var buffs: RunBuffs = picks.to_run(GameData.buffs())
	assert_int(buffs.stack_count()).is_equal(2)
	assert_float(buffs.total("damage")).is_greater(0.0)


func test_launch_pays_for_supplies_and_buffs_together() -> void:
	var profile: Profile = TestProgress.profile(100)
	var mothership: MothershipDef = GameData.mothership()
	var loadout: Loadout = Loadout.default_for(profile, mothership, GameData.player())
	loadout.start_buffs = _rack(2)
	loadout.start_buffs.toggle("damage_up", 100)
	assert_int(LaunchRules.launch(profile, loadout, mothership).buff_bits).is_equal(60)
	assert_int(profile.bit_pool.bits).is_equal(40)
	loadout.start_buffs.toggle("oxygen_up", 999)
	assert_object(LaunchRules.launch(profile, loadout, mothership)).is_null()
	assert_int(profile.bit_pool.bits).is_equal(40)


func test_loadout_pool_leaves_the_cart_what_buffs_do_not_take() -> void:
	var profile: Profile = TestProgress.profile(100)
	var loadout: Loadout = Loadout.default_for(profile, GameData.mothership(), GameData.player())
	loadout.start_buffs = _rack(1)
	loadout.start_buffs.toggle("damage_up", 100)
	loadout.set_pool(100)
	assert_int(loadout.cart.bits).is_equal(40)
	loadout.set_pool(50)
	assert_array(loadout.start_buffs.picked).is_empty()


func test_freebie_guns_each_find_a_home() -> void:
	var profile: Profile = TestProgress.profile()
	var mothership: MothershipDef = GameData.mothership()
	mothership.second_issued = true
	var loadout := Loadout.new(mothership, GameData.player(), 0, true)
	var kit: RunKit = LaunchRules.launch(profile, loadout, mothership)
	assert_str(kit.weapon_ids[1]).is_equal(mothership.freebie_second_weapon)
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	assert_array(Array(ResultRules.freebie_destinations(profile, 2))).is_equal(["stash", "loadout"])
	ResultRules.extracted(profile, kit, PackedInt32Array([0, 0]), mothership)
	assert_int(profile.stash.count_of(mothership.freebie_weapon)).is_equal(1)
	assert_str(profile.guns[1].item_id).is_equal(mothership.freebie_second_weapon)
