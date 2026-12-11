extends GdUnitTestSuite
## Nest hit feedback (Draft 29): hits swell an anchored creature by the
## damage dealt; it settles once the hits stop.


func test_throb_untouched_enemy_is_at_rest() -> void:
	var throb := HitThrob.new()
	throb.note(1, 100.0, 100.0)
	assert_float(throb.scale_of(1)).is_equal(1.0)


func test_throb_hit_swells_by_damage() -> void:
	var small := HitThrob.new()
	small.note(1, 100.0, 100.0)
	small.note(1, 95.0, 100.0)
	var big := HitThrob.new()
	big.note(1, 100.0, 100.0)
	big.note(1, 85.0, 100.0)
	assert_float(small.swell_of(1)).is_greater(0.0)
	assert_float(big.swell_of(1)).is_greater(small.swell_of(1))


func test_throb_swell_is_capped() -> void:
	var throb := HitThrob.new()
	throb.note(1, 100.0, 100.0)
	throb.note(1, 0.0, 100.0)
	assert_float(throb.swell_of(1)).is_equal(HitThrob.MAX_SWELL)
	assert_float(throb.scale_of(1)).is_less_equal(1.0 + HitThrob.MAX_SWELL)


func test_throb_settles_after_hits_stop() -> void:
	var throb := HitThrob.new()
	throb.note(1, 100.0, 100.0)
	throb.note(1, 90.0, 100.0)
	for i: int in 120:
		throb.note(1, 90.0, 100.0)
		throb.tick(1.0 / 60.0)
	assert_float(throb.scale_of(1)).is_equal(1.0)


func test_throb_heal_does_not_swell() -> void:
	var throb := HitThrob.new()
	throb.note(1, 50.0, 100.0)
	throb.note(1, 80.0, 100.0)
	assert_float(throb.swell_of(1)).is_equal(0.0)


func test_throb_forgets_enemies_no_longer_noted() -> void:
	var throb := HitThrob.new()
	throb.note(1, 100.0, 100.0)
	throb.note(1, 60.0, 100.0)
	throb.tick(0.01)
	throb.tick(0.01)
	assert_float(throb.swell_of(1)).is_equal(0.0)


func test_throb_zero_max_health_is_safe() -> void:
	var throb := HitThrob.new()
	throb.note(1, 10.0, 0.0)
	throb.note(1, 5.0, 0.0)
	assert_float(throb.swell_of(1)).is_greater(0.0)
