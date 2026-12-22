extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const SPOT := Vector2(320, 192)

var _grid: RoomGrid
var _loot: RaidLoot


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_loot = RaidLoot.new(GameData.catalog(), GameData.loot_rules(), 1)
	_loot.consumables = Consumables.new(2, 2)


func _pick(item_id: String, amount: int) -> void:
	_loot.ground.add_piece(SPOT, item_id, amount)
	for k: int in 60:
		_loot.step(TICK, _grid, SPOT)


func test_raid_loot_bits_go_to_the_haul() -> void:
	_pick("bits", 7)
	assert_int(_loot.haul.bits).is_equal(7)
	# Bits are pixels now (Draft 23): they arrive over a few ticks, with at most
	# one pickup event per tick, so never more events than pixels.
	assert_int(_loot.picked_bits.size()).is_between(1, 7)


func test_raid_loot_grenades_fill_the_kit_not_the_haul() -> void:
	_pick("grenade", 1)
	assert_int(_loot.consumables.grenades).is_equal(1)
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


## A RaidLoot whose catalog has the real items plus a test table `t`.
func _with_table(overrides: Dictionary) -> RaidLoot:
	var catalog := ItemCatalog.new()
	catalog.items = GameData.catalog().items
	var data := {
		"id": "t",
		"bits_chance": 1.0,
		"bits_min": 2.0,
		"bits_max": 2.0,
		"rolls": 1.0,
		"roll_chance": 1.0,
		"rarity_low": { "common": 1.0 },
		"rarity_high": { "common": 1.0 },
		"entries": [{ "item": "scrap_plating", "weight": 1.0, "min": 1.0, "max": 1.0 }],
	}
	data.merge(overrides, true)
	catalog.tables["t"] = LootTableDef.from_dict(data)
	return RaidLoot.new(catalog, GameData.loot_rules(), 1)


func test_raid_loot_bits_only_drop_raises_no_burst() -> void:
	var loot: RaidLoot = _with_table({ "roll_chance": 0.0 })
	var drop: LootDrop = loot.drop_from("t", SPOT, 0.0)
	assert_int(drop.bits).is_equal(2)
	# Bits land as pixels, one per bit (Draft 23).
	assert_int(loot.ground.grains.count).is_equal(2)
	assert_int(loot.bursts.size()).is_equal(0)


func test_raid_loot_drop_with_an_item_raises_a_burst() -> void:
	var loot: RaidLoot = _with_table({ })
	loot.drop_from("t", SPOT, 0.0)
	assert_int(loot.bursts.size()).is_equal(1)
	assert_vector(loot.bursts[0]).is_equal(SPOT)


func test_raid_loot_table_without_burst_cue_raises_none() -> void:
	_loot.drop_from("crate", SPOT, 50.0)
	assert_int(_loot.burst_cues.size()).is_equal(0)


func test_raid_loot_nest_drop_raises_the_jackpot_cue_where_it_burst() -> void:
	_loot.drop_from("nest", SPOT, 50.0)
	assert_array(_loot.burst_cues).is_equal([&"loot_jackpot"])
	assert_vector(_loot.burst_cue_at[0]).is_equal(SPOT)


func test_raid_loot_nest_drop_comes_out_in_waves() -> void:
	_loot.drop_from("nest", SPOT, 50.0)
	assert_int(_loot.ground.pending_count()).is_greater(0)
	for k: int in 60:
		_loot.step(TICK, _grid, Vector2(1200, 64))
	assert_int(_loot.ground.pending_count()).is_equal(0)


func test_raid_loot_clear_events_empties_burst_cues() -> void:
	_loot.drop_from("nest", SPOT, 50.0)
	_loot.clear_events()
	assert_int(_loot.burst_cues.size() + _loot.burst_cue_at.size()).is_equal(0)


func test_raid_haul_spend_bits_spends_and_refuses_when_short() -> void:
	var haul := RaidHaul.new()
	haul.add_bits(30)
	assert_bool(haul.spend_bits(20)).is_true()
	assert_int(haul.bits).is_equal(10)
	assert_bool(haul.spend_bits(11)).is_false()
	assert_int(haul.bits).is_equal(10)


func test_raid_haul_spend_bits_zero_or_negative_is_refused() -> void:
	var haul := RaidHaul.new()
	haul.add_bits(5)
	assert_bool(haul.spend_bits(0)).is_false()
	assert_bool(haul.spend_bits(-3)).is_false()
	assert_int(haul.bits).is_equal(5)


func test_raid_loot_buy_spends_the_price_and_applies_the_item() -> void:
	_loot.haul.add_bits(50)
	assert_str(String(_loot.buy("grenade", 20))).is_equal(String(RaidLoot.BOUGHT))
	assert_int(_loot.haul.bits).is_equal(30)
	assert_int(_loot.consumables.grenades).is_equal(1)
	assert_int(_loot.bits_spent).is_equal(20)


func test_raid_loot_buy_short_of_bits_spends_nothing() -> void:
	_loot.haul.add_bits(39)
	assert_str(String(_loot.buy("grenade", 40))).is_equal(String(RaidLoot.SHORT))
	assert_int(_loot.haul.bits).is_equal(39)
	assert_int(_loot.consumables.grenades).is_equal(0)
	assert_int(_loot.bits_spent).is_equal(0)


func test_raid_loot_buy_exact_price_leaves_zero() -> void:
	_loot.haul.add_bits(40)
	assert_str(String(_loot.buy("stim", 40))).is_equal(String(RaidLoot.BOUGHT))
	assert_int(_loot.haul.bits).is_equal(0)
	assert_int(_loot.consumables.stims).is_equal(1)


func test_raid_loot_buy_at_the_cap_is_refused_and_spends_nothing() -> void:
	_loot.haul.add_bits(500)
	_loot.consumables.add_stims(5)
	assert_str(String(_loot.buy("stim", 40))).is_equal(String(RaidLoot.FULL))
	assert_int(_loot.haul.bits).is_equal(500)


func test_raid_loot_buy_take_home_or_unknown_item_is_refused() -> void:
	_loot.haul.add_bits(500)
	assert_str(String(_loot.buy("gyro_core", 10))).is_equal(String(RaidLoot.FULL))
	assert_str(String(_loot.buy("no_such_item", 10))).is_equal(String(RaidLoot.FULL))
	assert_str(String(_loot.buy("bits", 10))).is_equal(String(RaidLoot.FULL))
	assert_int(_loot.haul.bits).is_equal(500)


func _fill_stims() -> void:
	_loot.consumables.add_stims(2)


func _steps(count: int) -> void:
	for k: int in count:
		_loot.step(TICK, _grid, SPOT)


func test_raid_loot_stim_stays_on_the_ground_while_full() -> void:
	_fill_stims()
	_pick("stim", 1)
	assert_int(_loot.ground.count).is_equal(1)
	assert_int(_loot.picked_power.size()).is_equal(0)


func test_raid_loot_stim_is_taken_once_there_is_room() -> void:
	_fill_stims()
	_pick("stim", 1)
	_loot.consumables.use_stim()
	_steps(60)
	assert_int(_loot.ground.count).is_equal(0)
	assert_int(_loot.consumables.stims).is_equal(2)


func test_raid_loot_full_stims_still_take_grenades_and_other_loot() -> void:
	_fill_stims()
	_pick("scrap_plating", 2)
	_pick("grenade", 1)
	assert_int(_loot.haul.items["scrap_plating"]).is_equal(2)
	assert_int(_loot.consumables.grenades).is_equal(1)


func test_raid_haul_item_value_leaves_bits_out() -> void:
	_loot.haul.add_bits(10)
	_loot.haul.add_item("gyro_core", 2)
	var items: int = _loot.catalog.item("gyro_core").recycle_bits * 2
	assert_int(_loot.haul.item_value(_loot.catalog)).is_equal(items)
	assert_int(_loot.haul_value()).is_equal(10 + items)


func test_raid_haul_item_value_of_bits_only_is_zero() -> void:
	_loot.haul.add_bits(25)
	assert_int(_loot.haul.item_value(_loot.catalog)).is_equal(0)

# Draft 29: blueprints are prismatic and never dupes.


func _blueprint_table() -> RaidLoot:
	return _with_table(
		{
			"rarity_low": { "common": 1.0, "prismatic": 1000.0 },
			"rarity_high": { "common": 1.0, "prismatic": 1000.0 },
			"entries": [
				{ "item": "rifle_blueprint", "weight": 1.0, "min": 1.0, "max": 1.0 },
				{ "item": "scrap_plating", "weight": 1.0, "min": 1.0, "max": 1.0 },
			],
		}
	)


func test_raid_loot_blueprint_drops_once_per_raid() -> void:
	var loot: RaidLoot = _blueprint_table()
	var blueprints: int = 0
	for k: int in 20:
		blueprints += loot.drop_from("t", SPOT, 50.0).count_of("rifle_blueprint")
	assert_int(blueprints).is_equal(1)


func test_raid_loot_blueprint_in_stash_never_drops() -> void:
	var loot: RaidLoot = _blueprint_table()
	var stash := Stash.new()
	var kept: Array[PodSlot] = [PodSlot.make(1, "rifle_blueprint", 1)]
	stash.store(kept)
	loot.exclude_owned(stash)
	for k: int in 20:
		assert_int(loot.drop_from("t", SPOT, 50.0).count_of("rifle_blueprint")).is_equal(0)


func test_raid_loot_other_stash_items_still_drop() -> void:
	var loot: RaidLoot = _blueprint_table()
	var stash := Stash.new()
	var kept: Array[PodSlot] = [PodSlot.make(1, "scrap_plating", 1)]
	stash.store(kept)
	loot.exclude_owned(stash)
	assert_int(loot.drop_from("t", SPOT, 50.0).count_of("rifle_blueprint")).is_equal(1)


func test_raid_loot_lucky_drop_raises_its_event_and_clears() -> void:
	_loot.limit_to(DifficultyDef.from_dict({ "top_rarity": "common", "lucky_chance": 1.0 }))
	while _loot.lucky_at.is_empty():
		_loot.clear_events()
		_loot.drop_from("crate", SPOT, 100.0)
	assert_vector(_loot.lucky_at[0]).is_equal(SPOT)
	_loot.clear_events()
	assert_int(_loot.lucky_at.size()).is_equal(0)


func test_exclude_flesh_keeps_flesh_blueprints_out_but_not_the_guns() -> void:
	var loot := RaidLoot.new(GameData.catalog(), GameData.loot_rules(), 1)
	loot.exclude_flesh(
		func(gun: String) -> bool:
			return GameData.weapon(gun).flesh,
	)
	assert_bool(loot.roller.excluded.has("maw_blueprint")).is_true()
	assert_bool(loot.roller.excluded.has("maw")).is_false()
	assert_bool(loot.roller.excluded.has("minigun_blueprint")).is_false()


func test_bits_scale_carries_the_fraction() -> void:
	var loot := RaidLoot.new(GameData.catalog(), GameData.loot_rules(), 1)
	loot.bits_scale = 1.25
	for k: int in 8:
		loot._find_bits(1)
	assert_int(loot.haul.bits).is_equal(10)
