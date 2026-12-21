extends GdUnitTestSuite
## EntryDebris (Draft 50): the impact's sparks and hull shards.


func test_entry_debris_burst_adds_sparks_and_shards() -> void:
	var debris := EntryDebris.new(1)
	debris.burst(Vector2(480, 270), 10, 4)
	assert_int(debris.count()).is_equal(14)
	var shards: int = 0
	for i: int in debris.count():
		if debris.sizes[i] > 0.0:
			shards += 1
	assert_int(shards).is_equal(4)


func test_entry_debris_zero_burst_adds_nothing() -> void:
	var debris := EntryDebris.new(1)
	debris.burst(Vector2.ZERO, 0, 0)
	assert_int(debris.count()).is_equal(0)


func test_entry_debris_flies_out_from_the_breach() -> void:
	var debris := EntryDebris.new(3)
	var at := Vector2(480, 270)
	debris.burst(at, 20, 0)
	var before: float = debris.positions[0].distance_to(at)
	debris.step(0.05)
	assert_float(debris.positions[0].distance_to(at)).is_greater(before)


func test_entry_debris_is_all_gone_after_its_longest_life() -> void:
	var debris := EntryDebris.new(5)
	debris.burst(Vector2.ZERO, 30, 10)
	for k: int in 60:
		debris.step(1.0 / 60.0)
	assert_int(debris.count()).is_equal(0)


func test_entry_debris_fades_from_one_to_zero() -> void:
	var debris := EntryDebris.new(7)
	debris.burst(Vector2.ZERO, 1, 0)
	assert_float(debris.fade(0)).is_equal(1.0)
	debris.step(debris.lives[0] * 0.5)
	assert_float(debris.fade(0)).is_between(0.0, 1.0)


func test_entry_debris_same_seed_same_burst() -> void:
	var a := EntryDebris.new(9)
	var b := EntryDebris.new(9)
	a.burst(Vector2.ZERO, 5, 2)
	b.burst(Vector2.ZERO, 5, 2)
	assert_array(Array(a.velocities)).is_equal(Array(b.velocities))
