extends GdUnitTestSuite


func test_section_profiler_off_records_nothing() -> void:
	var profiler := SectionProfiler.new()
	profiler.begin()
	profiler.lap("a")
	assert_int(profiler.samples.size()).is_equal(0)
	assert_int(profiler.report_lines().size()).is_equal(0)


func test_section_profiler_on_records_one_sample_per_lap() -> void:
	var profiler := SectionProfiler.new()
	profiler.enabled = true
	for k: int in 3:
		profiler.begin()
		profiler.lap("a")
		profiler.lap("b")
	assert_int(profiler.samples["a"].size()).is_equal(3)
	assert_int(profiler.samples["b"].size()).is_equal(3)


func test_section_profiler_lap_never_negative() -> void:
	var profiler := SectionProfiler.new()
	profiler.enabled = true
	profiler.begin()
	profiler.lap("a")
	assert_float(profiler.samples["a"][0]).is_greater_equal(0.0)


func test_section_profiler_report_has_a_line_per_section_sorted() -> void:
	var profiler := SectionProfiler.new()
	profiler.enabled = true
	profiler.begin()
	profiler.lap("zeta")
	profiler.lap("alpha")
	var lines: PackedStringArray = profiler.report_lines()
	assert_int(lines.size()).is_equal(2)
	assert_str(lines[0]).starts_with("PROF alpha")
	assert_str(lines[1]).starts_with("PROF zeta")


func test_section_profiler_clear_empties_samples() -> void:
	var profiler := SectionProfiler.new()
	profiler.enabled = true
	profiler.begin()
	profiler.lap("a")
	profiler.clear()
	assert_int(profiler.samples.size()).is_equal(0)


func test_section_profiler_percentile_nearest_rank() -> void:
	var values := PackedFloat32Array([5.0, 1.0, 4.0, 2.0, 3.0])
	assert_float(SectionProfiler.percentile(values, 0.95)).is_equal(5.0)
	assert_float(SectionProfiler.percentile(values, 0.5)).is_equal(3.0)
	assert_float(SectionProfiler.percentile(values, 0.0)).is_equal(1.0)


func test_section_profiler_stats_of_empty_are_zero() -> void:
	assert_float(SectionProfiler.mean(PackedFloat32Array())).is_equal(0.0)
	assert_float(SectionProfiler.percentile(PackedFloat32Array(), 0.95)).is_equal(0.0)


func test_section_profiler_machine_names_threads() -> void:
	assert_str(SectionProfiler.machine()).contains("threads")
