extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const SPOT := Vector2(320, 192)
const FAR := Vector2(1000, 192)

var _grid: RoomGrid
var _catalog: ItemCatalog
var _rules: LootRulesDef
var _loot: GroundLoot


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_catalog = ItemCatalog.new()
	_catalog.items["bits"] = ItemDef.from_dict(
		{ "id": "bits", "kind": "bits", "rarity": "common", "stack": 99999.0 }
	)
	_catalog.items["scrap"] = ItemDef.from_dict(
		{
			"id": "scrap",
			"kind": "component",
			"rarity": "common",
			"stack": 50.0,
			"recycle_bits": 2.0,
		}
	)
	_catalog.items["gun"] = ItemDef.from_dict(
		{ "id": "gun", "kind": "weapon", "rarity": "rare", "stack": 1.0 }
	)
	_rules = LootRulesDef.new()
	_rules.ground_cap = 8
	_loot = GroundLoot.new(_catalog, _rules, 1)


func _run(seconds: float, player: Vector2 = FAR, magnet: float = 72.0) -> void:
	for k: int in roundi(seconds * 60.0):
		_loot.step(TICK, _grid, player, magnet)


func _drop(bits: int, items: Dictionary = { }) -> LootDrop:
	var drop := LootDrop.new()
	drop.bits = bits
	for id: String in items:
		drop.add(id, items[id])
	return drop


## Items on the ground at their bits value, plus the bit pixels.
func _total_value() -> int:
	var total: int = _loot.grains.total_value()
	for i: int in _loot.count:
		total += _loot.bits_value(_loot.item_ids[i], _loot.counts[i])
	return total


## Item pieces plus bit pixels on the ground.
func _pieces() -> int:
	return _loot.count + _loot.grains.count


func _pending() -> int:
	return _loot.pending_count() + _loot.grains.pending_count()


func test_ground_loot_burst_makes_a_pixel_per_bit_and_a_piece_per_stack() -> void:
	_loot.burst(SPOT, _drop(10, { "scrap": 2, "gun": 1 }))
	assert_int(_loot.count).is_equal(2)
	assert_int(_loot.grains.count).is_equal(10)
	assert_int(_loot.grains.total_value()).is_equal(10)
	for i: int in _loot.count:
		assert_str(_loot.item_ids[i]).is_not_equal("bits")


func test_ground_loot_burst_pieces_fly_outward() -> void:
	_loot.burst(SPOT, _drop(0, { "gun": 1 }))
	_run(0.3)
	assert_float(_loot.positions[0].distance_to(SPOT)).is_greater(5.0)


func test_ground_loot_magnet_waits_for_the_bounce() -> void:
	_loot.burst(SPOT, _drop(0, { "gun": 1 }))
	_run(0.2, SPOT)
	assert_int(_loot.collected_ids.size()).is_equal(0)


func test_ground_loot_magnet_collects_inside_radius() -> void:
	_loot.add_piece(SPOT, "gun", 1)
	_run(1.0, SPOT + Vector2(60, 0))
	assert_array(Array(_loot.collected_ids)).is_equal(["gun"])
	assert_int(_loot.count).is_equal(0)


## Stage 3 playtest bug: pieces circled a moving player instead of arriving.
func test_ground_loot_magnet_reaches_a_strafing_player_quickly() -> void:
	_loot.add_piece(SPOT, "gun", 1)
	var player: Vector2 = SPOT + Vector2(60, 0)
	for k: int in 30:
		var around: Vector2 = (player - SPOT).orthogonal().normalized()
		player += around * 140.0 * TICK
		_loot.step(TICK, _grid, player, 72.0)
	assert_array(Array(_loot.collected_ids)).is_equal(["gun"])


func test_ground_loot_magnet_pulls_on_a_straight_line() -> void:
	_loot.add_piece(SPOT, "gun", 1)
	var player: Vector2 = SPOT + Vector2(60, 0)
	for k: int in 8:
		_loot.step(TICK, _grid, player, 72.0)
		if _loot.count > 0:
			assert_float(_loot.positions[0].y).is_equal_approx(SPOT.y, 0.01)


func test_ground_loot_magnet_ignores_outside_radius() -> void:
	_loot.add_piece(SPOT, "gun", 1)
	_run(1.0, SPOT + Vector2(90, 0))
	assert_int(_loot.collected_ids.size()).is_equal(0)


func test_ground_loot_zero_amount_adds_nothing() -> void:
	assert_int(_loot.add_piece(SPOT, "gun", 0)).is_equal(-1)
	assert_int(_loot.count).is_equal(0)


func test_ground_loot_bits_piece_becomes_pixels() -> void:
	assert_int(_loot.add_piece(SPOT, "bits", 4)).is_equal(-1)
	assert_int(_loot.count).is_equal(0)
	assert_int(_loot.grains.count).is_equal(4)


func test_ground_loot_resting_stacks_merge() -> void:
	_loot.add_piece(SPOT, "scrap", 3)
	_loot.add_piece(SPOT + Vector2(10, 0), "scrap", 4)
	assert_int(_loot.count).is_equal(1)
	assert_int(_loot.counts[0]).is_equal(7)


func test_ground_loot_single_items_never_merge() -> void:
	_loot.add_piece(SPOT, "gun", 1)
	_loot.add_piece(SPOT, "gun", 1)
	assert_int(_loot.count).is_equal(2)


func test_ground_loot_cap_holds_and_keeps_value() -> void:
	for k: int in 8:
		_loot.add_piece(SPOT + Vector2(40 * (k + 1), 0), "scrap", 1)
	var before: int = _total_value()
	_loot.add_piece(Vector2(300, 300), "gun", 1)
	assert_int(_loot.count).is_equal(_rules.ground_cap)
	assert_int(_total_value()).is_equal(before + _loot.bits_value("gun", 1))


func test_ground_loot_cap_merges_the_oldest_common_first() -> void:
	for k: int in 8:
		_loot.add_piece(SPOT + Vector2(40 * (k + 1), 0), "scrap", 1)
		_run(0.1)
	var oldest_at: Vector2 = SPOT + Vector2(40, 0)
	_loot.add_piece(Vector2(300, 300), "gun", 1)
	for i: int in _loot.count:
		assert_bool(_loot.item_ids[i] == "scrap" and _loot.positions[i] == oldest_at).is_false()


func test_ground_loot_cap_with_no_commons_drops_the_new_piece() -> void:
	for k: int in 8:
		_loot.add_piece(SPOT + Vector2(20 * k, 0), "gun", 1)
	assert_int(_loot.add_piece(SPOT, "gun", 1)).is_equal(-1)
	assert_int(_loot.count).is_equal(8)


func test_ground_loot_never_rests_on_a_gap() -> void:
	var rows := PackedStringArray(
		["##########", "#........#", "#...~~...#", "#...~~...#", "#........#", "##########"]
	)
	_grid = RoomGrid.from_rows(rows)
	for k: int in 20:
		_loot.burst(Vector2(144, 48), _drop(3))
		_run(0.6)
		for i: int in _loot.count:
			assert_bool(_grid.is_gap(RoomGrid.world_to_cell(_loot.positions[i]))).is_false()
		for i: int in _loot.grains.count:
			var cell: Vector2i = RoomGrid.world_to_cell(_loot.grains.positions[i])
			assert_bool(_grid.is_gap(cell) or _grid.is_solid(cell)).is_false()
		_loot = GroundLoot.new(_catalog, _rules, k + 2)


func test_ground_loot_clear_collected_empties_lists() -> void:
	_loot.add_piece(SPOT, "gun", 1)
	_run(1.0, SPOT)
	_loot.clear_collected()
	assert_int(_loot.collected_ids.size()).is_equal(0)


func test_loot_rules_magnet_clamps_to_limits() -> void:
	assert_float(_rules.magnet(-1000.0)).is_equal(_rules.magnet_radius_min)
	assert_float(_rules.magnet(1000.0)).is_equal(_rules.magnet_radius_max)
	assert_float(_rules.magnet()).is_equal(_rules.magnet_radius)


## Moving pieces are packed at the front: each is pulled or still bouncing.
func _assert_regions() -> void:
	for i: int in _loot.count:
		var active: bool = (
			_loot.pulled[i] == 1 or _loot.ages[i] < _rules.bounce_seconds - GroundLoot.AGE_EPSILON
		)
		assert_bool(active).override_failure_message("piece %d of %d (moving %d)"
		% [i, _loot.count, _loot.moving]).is_equal(i < _loot.moving)


func test_ground_loot_burst_pieces_are_moving() -> void:
	_loot.burst(FAR, _drop(10, { "gun": 1 }))
	assert_int(_loot.moving).is_equal(_loot.count)
	_assert_regions()


func test_ground_loot_rested_pieces_leave_the_moving_region() -> void:
	_loot.burst(SPOT, _drop(10, { "gun": 1 }))
	_run(_rules.bounce_seconds + 0.1)
	assert_int(_loot.moving).is_equal(0)
	_assert_regions()


func test_ground_loot_regions_hold_through_pulls_and_merges() -> void:
	_loot.add_piece(SPOT + Vector2(200, 0), "bits", 3)
	_loot.add_piece(SPOT + Vector2(40, 0), "scrap", 2)
	_loot.burst(SPOT + Vector2(60, 0), _drop(6, { "gun": 1 }))
	for k: int in 40:
		_loot.step(TICK, _grid, SPOT, 72.0)
		_assert_regions()


func test_ground_loot_regions_hold_at_the_cap() -> void:
	for k: int in 30:
		_loot.add_piece(FAR + Vector2(k * 20, 0), "scrap", 1, k % 2 == 0)
		_loot.step(TICK, _grid, FAR + Vector2(0, 300), 72.0)
		_assert_regions()
	assert_int(_loot.count).is_less_equal(_rules.ground_cap)


func _mean_distance(loot: GroundLoot, from: Vector2) -> float:
	var total: float = 0.0
	for i: int in loot.count:
		total += loot.positions[i].distance_to(from)
	return total / maxf(loot.count, 1.0)


func test_ground_loot_one_wave_bursts_everything_at_once() -> void:
	_loot.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 1)
	assert_int(_pieces()).is_equal(5)
	assert_int(_pending()).is_equal(0)


func test_ground_loot_waves_hold_later_pieces_back() -> void:
	# 3 pixels and 2 items in 3 waves: pixel 0 and the scrap now, pixel 1 and
	# the gun next, pixel 2 last.
	_loot.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 3)
	assert_int(_pieces()).is_equal(2)
	assert_int(_pending()).is_equal(3)


func test_ground_loot_waves_release_one_interval_apart() -> void:
	_rules.burst_wave_interval = 0.2
	_loot.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 3)
	_run(11.0 / 60.0)
	assert_int(_pending()).is_equal(3)
	_run(2.0 / 60.0)
	assert_int(_pending()).is_equal(1)
	_run(12.0 / 60.0)
	assert_int(_pending()).is_equal(0)


func test_ground_loot_waves_keep_the_whole_drop() -> void:
	var plain := GroundLoot.new(_catalog, _rules, 1)
	plain.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 1)
	_loot.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 3)
	_run(1.0)
	var expected: int = plain.grains.total_value()
	for i: int in plain.count:
		expected += plain.bits_value(plain.item_ids[i], plain.counts[i])
	assert_int(_total_value()).is_equal(expected)


func test_ground_loot_zero_waves_bursts_at_once() -> void:
	_loot.burst(SPOT, _drop(3, { "scrap": 1 }), 0)
	assert_int(_pending()).is_equal(0)
	assert_int(_pieces()).is_equal(4)


func test_ground_loot_speed_scale_flings_pieces_further() -> void:
	var near := GroundLoot.new(_catalog, _rules, 7)
	var far := GroundLoot.new(_catalog, _rules, 7)
	near.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 1, 1.0)
	far.burst(SPOT, _drop(3, { "scrap": 1, "gun": 1 }), 1, 2.0)
	for k: int in 15:
		near.step(TICK, _grid, FAR, 72.0)
		far.step(TICK, _grid, FAR, 72.0)
	assert_float(_mean_distance(far, SPOT)).is_greater(_mean_distance(near, SPOT) * 1.5)


func test_ground_loot_refused_item_is_not_pulled() -> void:
	_loot.refused = { "scrap": true }
	_loot.add_piece(SPOT, "scrap", 1)
	_run(1.0, SPOT)
	assert_int(_loot.count).is_equal(1)
	assert_int(_loot.collected_ids.size()).is_equal(0)


func test_ground_loot_refusal_leaves_other_items_pulled() -> void:
	_loot.refused = { "scrap": true }
	_loot.add_piece(SPOT, "gun", 1)
	_run(1.0, SPOT)
	assert_array(Array(_loot.collected_ids)).is_equal(["gun"])


func test_ground_loot_refused_while_pulled_drops_back_to_rest() -> void:
	_loot.add_piece(SPOT + Vector2(60, 0), "scrap", 1)
	_run(0.1, SPOT)
	assert_int(_loot.moving).is_equal(1)
	_loot.refused = { "scrap": true }
	var at: Vector2 = _loot.positions[0]
	_run(1.0, SPOT)
	assert_int(_loot.moving).is_equal(0)
	assert_int(_loot.pulled[0]).is_equal(0)
	assert_vector(_loot.positions[0]).is_equal(at)
	assert_int(_loot.collected_ids.size()).is_equal(0)


func test_ground_loot_cleared_refusal_pulls_again() -> void:
	_loot.refused = { "scrap": true }
	_loot.add_piece(SPOT, "scrap", 1)
	_run(0.5, SPOT)
	_loot.refused = { }
	_run(0.5, SPOT)
	assert_int(_loot.count).is_equal(0)
