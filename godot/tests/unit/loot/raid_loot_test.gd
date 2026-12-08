extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const SPOT := Vector2(320, 192)

var _grid: RoomGrid
var _loot: RaidLoot


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_loot = RaidLoot.new(GameData.catalog(), GameData.loot_rules(), 1)
	_loot.armament = Armament.new(
		TestDefs.weapon(),
		TestDefs.weapon({ "id": "side", "ammo_per_shot": 0 }),
		0,
	)
	_loot.consumables = Consumables.new(2, 2)


func _pick(item_id: String, amount: int) -> void:
	_loot.ground.add_piece(SPOT, item_id, amount)
	for k: int in 60:
		_loot.step(TICK, _grid, SPOT)


func test_raid_loot_bits_go_to_the_haul() -> void:
	_pick("bits", 7)
	assert_int(_loot.haul.bits).is_equal(7)
	assert_int(_loot.picked_bits.size()).is_equal(1)


func test_raid_loot_ammo_box_fills_the_pool_not_the_haul() -> void:
	_pick("ammo_box", 2)
	assert_int(_loot.armament.ammo).is_equal(roundi(_loot.catalog.item("ammo_box").power) * 2)
	assert_bool(_loot.haul.is_empty()).is_true()


func test_raid_loot_stims_respect_the_cap() -> void:
	_pick("stim", 5)
	assert_int(_loot.consumables.stims).is_equal(2)


func test_raid_loot_component_goes_to_haul() -> void:
	_pick("scrap_plating", 3)
	assert_int(_loot.haul.items["scrap_plating"]).is_equal(3)
	assert_int(_loot.picked_items.size()).is_equal(1)


func test_raid_loot_rare_item_raises_a_toast_and_sting() -> void:
	_pick("gyro_core", 1)
	assert_int(_loot.toasts.size()).is_equal(1)
	assert_int(_loot.picked_rare.size()).is_equal(1)


func test_raid_loot_haul_value_counts_bits_and_recycle_value() -> void:
	_pick("bits", 10)
	_pick("gyro_core", 2)
	assert_int(_loot.haul_value()).is_equal(10 + _loot.catalog.item("gyro_core").recycle_bits * 2)


func test_raid_loot_drop_from_bursts_on_the_ground() -> void:
	var drop: LootDrop = _loot.drop_from("nest", SPOT, 50.0)
	assert_bool(drop.is_empty()).is_false()
	assert_int(_loot.ground.count).is_greater(0)
	assert_int(_loot.bursts.size()).is_equal(1)


func test_raid_loot_unknown_table_drops_nothing() -> void:
	assert_bool(_loot.drop_from("no_such_table", SPOT, 50.0).is_empty()).is_true()
	assert_int(_loot.bursts.size()).is_equal(0)


func test_raid_loot_clear_events_empties_lists() -> void:
	_pick("gyro_core", 1)
	_loot.clear_events()
	assert_int(_loot.toasts.size() + _loot.picked_rare.size()).is_equal(0)


## CLAUDE.md loot test: death loses everything carried.
func test_raid_haul_death_loses_everything() -> void:
	_pick("bits", 10)
	_pick("gyro_core", 1)
	_loot.haul.lose()
	assert_bool(_loot.haul.is_empty()).is_true()
	assert_int(_loot.haul_value()).is_equal(0)


func test_raid_haul_ignores_zero_and_empty() -> void:
	var haul := RaidHaul.new()
	haul.add_item("", 3)
	haul.add_item("x", 0)
	haul.add_bits(-5)
	assert_bool(haul.is_empty()).is_true()


func test_raid_haul_item_count_sums_stacks() -> void:
	var haul := RaidHaul.new()
	haul.add_item("a", 2)
	haul.add_item("b", 3)
	haul.add_item("a", 1)
	assert_int(haul.item_count()).is_equal(6)


func test_consumables_use_spends_and_refuses_when_empty() -> void:
	var kit := Consumables.new(3, 3)
	kit.add_grenades(1)
	assert_bool(kit.use_grenade()).is_true()
	assert_bool(kit.use_grenade()).is_false()
	assert_bool(kit.use_stim()).is_false()


func test_consumables_negative_add_takes_nothing() -> void:
	var kit := Consumables.new(3, 3)
	assert_int(kit.add_stims(-2)).is_equal(0)
	assert_int(kit.stims).is_equal(0)


func test_loot_icons_cover_every_item_icon() -> void:
	for def: ItemDef in GameData.catalog().items.values():
		assert_bool(LootIcons.NAMES.has(def.icon)).override_failure_message(def.id).is_true()
