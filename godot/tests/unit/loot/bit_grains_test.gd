extends GdUnitTestSuite
## Bits as pixels (Draft 23): one pixel per bit, seeded hues, the magnet
## pulling each pixel in, value kept at the cap, never resting in walls or
## gaps, fountain waves.

const TICK := 1.0 / 60.0
const SPOT := Vector2(320, 192)
const FAR := Vector2(1000, 192)

var _grid: RoomGrid
var _rules: LootRulesDef
var _grains: BitGrains


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 12)
	_rules = LootRulesDef.new()
	_grains = BitGrains.new(_rules, 1)


func _run(seconds: float, player: Vector2 = FAR, magnet: float = 72.0) -> void:
	for k: int in roundi(seconds * 60.0):
		_grains.step(TICK, _grid, player, magnet)


func _values_sum() -> int:
	var total: int = 0
	for i: int in _grains.count:
		total += _grains.values[i]
	return total


func test_bit_grains_burst_makes_one_pixel_per_bit() -> void:
	_grains.burst(SPOT, 30)
	assert_int(_grains.count).is_equal(30)
	for i: int in _grains.count:
		assert_int(_grains.values[i]).is_equal(1)


func test_bit_grains_burst_of_zero_or_negative_makes_nothing() -> void:
	_grains.burst(SPOT, 0)
	_grains.burst(SPOT, -5)
	assert_int(_grains.count).is_equal(0)
	assert_int(_grains.total_value()).is_equal(0)


func test_bit_grains_burst_pixels_fly_outward_then_rest() -> void:
	_grains.burst(SPOT, 10)
	assert_int(_grains.moving).is_equal(10)
	_run(_rules.bounce_seconds + 0.1)
	assert_int(_grains.moving).is_equal(0)
	var spread: int = 0
	for i: int in _grains.count:
		if _grains.positions[i].distance_to(SPOT) > 5.0:
			spread += 1
	assert_int(spread).is_greater(5)


func test_bit_grains_same_seed_same_hues_and_positions() -> void:
	var other := BitGrains.new(_rules, 1)
	_grains.burst(SPOT, 20)
	other.burst(SPOT, 20)
	for k: int in 30:
		_grains.step(TICK, _grid, FAR, 72.0)
		other.step(TICK, _grid, FAR, 72.0)
	assert_array(Array(_grains.hues.slice(0, 20))).is_equal(Array(other.hues.slice(0, 20)))
	assert_array(Array(_grains.positions.slice(0, 20))).is_equal(
		Array(other.positions.slice(0, 20))
	)


func test_bit_grains_hues_stay_on_the_wheel_and_use_many() -> void:
	_grains.burst(SPOT, 200)
	var seen := { }
	for i: int in _grains.count:
		assert_int(_grains.hues[i]).is_less(_rules.grain_hues)
		seen[_grains.hues[i]] = true
	assert_int(seen.size()).is_equal(_rules.grain_hues)


func test_bit_grains_magnet_waits_for_the_bounce() -> void:
	_grains.burst(SPOT, 5)
	_run(0.2, SPOT)
	assert_int(_grains.collected_pixels).is_equal(0)


func test_bit_grains_magnet_pulls_and_collects_inside_radius() -> void:
	_grains.add(SPOT, 6)
	_run(1.0, SPOT + Vector2(60, 0))
	assert_int(_grains.count).is_equal(0)
	assert_int(_grains.collected_pixels).is_equal(6)
	assert_int(_grains.collected_value).is_equal(6)


func test_bit_grains_magnet_ignores_outside_radius() -> void:
	_grains.add(SPOT, 6)
	_run(1.0, SPOT + Vector2(90, 0))
	assert_int(_grains.count).is_equal(6)
	assert_int(_grains.collected_value).is_equal(0)


func test_bit_grains_collect_reports_the_value_and_where() -> void:
	_grains.add(SPOT, 3)
	var player: Vector2 = SPOT + Vector2(40, 0)
	_run(1.0, player)
	assert_int(_grains.collected_value).is_equal(3)
	assert_float(_grains.collected_at.distance_to(player)).is_less_equal(_rules.pickup_reach)
	_grains.clear_collected()
	assert_int(_grains.collected_value).is_equal(0)
	assert_int(_grains.collected_pixels).is_equal(0)


func test_bit_grains_pixels_arrive_one_by_one() -> void:
	_grains.burst(SPOT + Vector2(50, 0), 20)
	var ticks_with_pickups: int = 0
	for k: int in 120:
		_grains.step(TICK, _grid, SPOT, 72.0)
		if _grains.collected_pixels > 0:
			ticks_with_pickups += 1
		_grains.clear_collected()
	assert_int(ticks_with_pickups).is_greater(3)


func test_bit_grains_at_cap_keeps_the_value() -> void:
	_rules.grain_cap = 8
	_grains = BitGrains.new(_rules, 1)
	for k: int in 8:
		_grains.add(SPOT + Vector2(k * 10, 0), 1)
	_grains.add(FAR, 5)
	assert_int(_grains.count).is_equal(8)
	assert_int(_grains.total_value()).is_equal(13)


func test_bit_grains_at_cap_folds_a_resting_pixel_into_its_nearest_neighbour() -> void:
	_rules.grain_cap = 4
	_grains = BitGrains.new(_rules, 1)
	_grains.add(SPOT, 1)
	_grains.add(SPOT + Vector2(100, 0), 1)
	_grains.add(SPOT + Vector2(4, 0), 1)
	_grains.add(SPOT + Vector2(200, 0), 1)
	_grains.add(FAR, 1)
	for i: int in _grains.count:
		assert_bool(_grains.positions[i] == SPOT).is_false()
		if _grains.positions[i] == SPOT + Vector2(4, 0):
			assert_int(_grains.values[i]).is_equal(2)


func test_bit_grains_cap_of_one_keeps_every_bit() -> void:
	_rules.grain_cap = 1
	_grains = BitGrains.new(_rules, 1)
	_grains.add(SPOT, 30)
	assert_int(_grains.count).is_equal(1)
	assert_int(_grains.values[0]).is_equal(30)


func test_bit_grains_cap_with_everything_moving_keeps_every_bit() -> void:
	_rules.grain_cap = 3
	_grains = BitGrains.new(_rules, 1)
	_grains.burst(SPOT, 10)
	assert_int(_grains.count).is_equal(3)
	assert_int(_grains.total_value()).is_equal(10)


func test_bit_grains_spill_shares_the_value_over_at_most_max_pixels() -> void:
	_grains.spill(SPOT, 30, 8)
	assert_int(_grains.count).is_equal(8)
	assert_int(_grains.total_value()).is_equal(30)


func test_bit_grains_small_spill_makes_one_pixel_per_bit() -> void:
	_grains.spill(SPOT, 3, 8)
	assert_int(_grains.count).is_equal(3)
	assert_int(_values_sum()).is_equal(3)


func test_bit_grains_never_rest_in_a_wall_or_gap() -> void:
	var rows := PackedStringArray(
		["##########", "#........#", "#...~~...#", "#...~~...#", "#........#", "##########"]
	)
	_grid = RoomGrid.from_rows(rows)
	for k: int in 10:
		_grains = BitGrains.new(_rules, k + 2)
		_grains.burst(Vector2(48, 48), 30, 1, 2.0)
		_run(0.6)
		for i: int in _grains.count:
			var cell: Vector2i = RoomGrid.world_to_cell(_grains.positions[i])
			assert_bool(_grid.is_gap(cell) or _grid.is_solid(cell)).is_false()


func test_bit_grains_waves_release_one_interval_apart() -> void:
	_rules.burst_wave_interval = 0.2
	_grains.burst(SPOT, 30, 3)
	assert_int(_grains.count).is_equal(10)
	assert_int(_grains.pending_count()).is_equal(20)
	_run(13.0 / 60.0)
	assert_int(_grains.pending_count()).is_equal(10)
	_run(12.0 / 60.0)
	assert_int(_grains.pending_count()).is_equal(0)
	assert_int(_grains.total_value()).is_equal(30)


func test_bit_grains_regions_hold_through_bursts_and_pulls() -> void:
	_grains.add(SPOT + Vector2(200, 0), 5)
	_grains.burst(SPOT + Vector2(60, 0), 12)
	for k: int in 40:
		_grains.step(TICK, _grid, SPOT, 72.0)
		for i: int in _grains.count:
			var active: bool = (
				_grains.pulled[i] == 1
				or _grains.ages[i] < _rules.bounce_seconds - BitGrains.AGE_EPSILON
			)
			assert_bool(active).is_equal(i < _grains.moving)


## Draft 37: style ranks triple the bits; a nearly full ground gets fewer,
## richer pixels so the frame budget holds, and no bit is lost.
func test_bit_grains_crowded_burst_throws_fewer_pixels_of_the_same_value() -> void:
	_rules.grain_cap = 100
	_grains = BitGrains.new(_rules, 1)
	_grains.add(SPOT, 80)
	_grains.burst(SPOT, 10)
	assert_int(_grains.count).is_equal(84)
	assert_int(_grains.total_value()).is_equal(90)


func test_bit_grains_crowded_burst_of_zero_makes_nothing() -> void:
	_rules.grain_cap = 10
	_grains = BitGrains.new(_rules, 1)
	_grains.add(SPOT, 9)
	_grains.burst(SPOT, 0)
	assert_int(_grains.count).is_equal(9)


func test_bit_grains_sent_ones_fly_to_the_player_from_any_distance() -> void:
	_grains.add(SPOT, 5)
	_grains.send(SPOT, 2)
	_run(4.0, FAR)
	assert_int(_grains.collected_value).is_equal(2)
	assert_int(_values_sum()).is_equal(5)


func test_bit_grains_send_nothing_makes_nothing() -> void:
	_grains.send(SPOT, 0)
	assert_int(_grains.count).is_equal(0)
