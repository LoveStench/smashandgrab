extends GdUnitTestSuite
## FrameBudget: how the frame probes judge sim per tick and CPU per one-tick frame.


func _ticks(values: Array) -> PackedInt32Array:
	return PackedInt32Array(values)


func test_frame_budget_record_one_tick_counts_sim_and_cpu() -> void:
	var budget := FrameBudget.new()
	budget.record(_ticks([4000]), 1500)
	assert_array(Array(budget.tick_ms)).is_equal([4.0])
	assert_array(Array(budget.one_tick_cpu_ms)).is_equal([5.5])
	assert_int(budget.multi_tick_frames).is_equal(0)


func test_frame_budget_record_two_ticks_counts_each_tick_not_cpu() -> void:
	var budget := FrameBudget.new()
	budget.record(_ticks([4000, 4200]), 1500)
	assert_int(budget.tick_ms.size()).is_equal(2)
	assert_float(budget.tick_ms[1]).is_equal_approx(4.2, 0.0001)
	assert_bool(budget.one_tick_cpu_ms.is_empty()).is_true()
	assert_int(budget.multi_tick_frames).is_equal(1)


func test_frame_budget_record_no_tick_counts_only_the_frame() -> void:
	var budget := FrameBudget.new()
	budget.record(_ticks([]), 1500)
	assert_int(budget.frames).is_equal(1)
	assert_bool(budget.tick_ms.is_empty()).is_true()
	assert_bool(budget.one_tick_cpu_ms.is_empty()).is_true()
	assert_int(budget.multi_tick_frames).is_equal(0)


func test_frame_budget_multi_tick_share_is_frames_catching_up() -> void:
	var budget := FrameBudget.new()
	for k: int in 8:
		budget.record(_ticks([1000]), 0)
	budget.record(_ticks([1000, 1000]), 0)
	budget.record(_ticks([]), 0)
	assert_float(budget.multi_tick_share()).is_equal_approx(0.1, 0.0001)


func test_frame_budget_multi_tick_share_with_no_frames_is_zero() -> void:
	assert_float(FrameBudget.new().multi_tick_share()).is_equal(0.0)


func test_frame_budget_slow_tick_in_a_catch_up_frame_still_counts() -> void:
	var budget := FrameBudget.new()
	for k: int in 10:
		budget.record(_ticks([2000, 9000]), 0)
	assert_float(budget.sim_p95()).is_equal_approx(9.0, 0.0001)


func test_frame_budget_cpu_p95_with_no_one_tick_frames_is_inf() -> void:
	var budget := FrameBudget.new()
	budget.record(_ticks([1000, 1000]), 0)
	assert_float(budget.cpu_p95()).is_equal(INF)


func test_frame_budget_percentile_picks_the_95th() -> void:
	var values := PackedFloat32Array()
	for k: int in 100:
		values.append(float(k))
	assert_float(FrameBudget.percentile(values, 0.95)).is_equal(95.0)
