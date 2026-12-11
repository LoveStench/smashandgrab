extends GdUnitTestSuite
## BulletPatterns (Stage 6): one volley of each foe pattern.


func _foe(pattern: String, bullets: int, spread: float = 0.0, spin: float = 0.0) -> EntryFoeDef:
	var def := EntryFoeDef.new()
	def.pattern = pattern
	def.bullets = bullets
	def.spread_degrees = spread
	def.spin_degrees = spin
	def.bullet_speed = 100.0
	return def


func test_patterns_aimed_single_bullet_flies_at_the_target() -> void:
	var dirs: Array[Vector2] = BulletPatterns.directions(
		_foe("aimed", 1),
		Vector2.ZERO,
		Vector2(0, 50),
		0.0,
	)
	assert_int(dirs.size()).is_equal(1)
	assert_vector(dirs[0]).is_equal_approx(Vector2.DOWN, Vector2(0.001, 0.001))


func test_patterns_aimed_fan_is_centred_on_the_target() -> void:
	var dirs: Array[Vector2] = BulletPatterns.directions(
		_foe("aimed", 3, 40.0),
		Vector2.ZERO,
		Vector2(50, 0),
		0.0,
	)
	assert_int(dirs.size()).is_equal(3)
	assert_float(rad_to_deg(dirs[0].angle())).is_equal_approx(-20.0, 0.01)
	assert_float(rad_to_deg(dirs[1].angle())).is_equal_approx(0.0, 0.01)
	assert_float(rad_to_deg(dirs[2].angle())).is_equal_approx(20.0, 0.01)


func test_patterns_fan_points_straight_down() -> void:
	var dirs: Array[Vector2] = BulletPatterns.directions(
		_foe("fan", 1),
		Vector2.ZERO,
		Vector2(99, -99),
		0.0,
	)
	assert_vector(dirs[0]).is_equal_approx(Vector2.DOWN, Vector2(0.001, 0.001))


func test_patterns_ring_is_evenly_spaced() -> void:
	var dirs: Array[Vector2] = BulletPatterns.directions(
		_foe("ring", 4),
		Vector2.ZERO,
		Vector2.ZERO,
		0.0,
	)
	assert_int(dirs.size()).is_equal(4)
	assert_float(dirs[0].angle_to(dirs[1])).is_equal_approx(PI / 2.0, 0.001)


func test_patterns_spiral_turns_with_age() -> void:
	var def: EntryFoeDef = _foe("spiral", 2, 360.0, 90.0)
	var early: Array[Vector2] = BulletPatterns.directions(def, Vector2.ZERO, Vector2.ZERO, 0.0)
	var later: Array[Vector2] = BulletPatterns.directions(def, Vector2.ZERO, Vector2.ZERO, 1.0)
	assert_float(early[0].angle_to(later[0])).is_equal_approx(PI / 2.0, 0.001)


func test_patterns_none_fires_nothing() -> void:
	var field := BulletField.new(10, Vector2(100, 100))
	assert_int(BulletPatterns.fire(field, _foe("none", 3), Vector2.ZERO, Vector2.ONE, 0.0)).is_equal(
		0
	)


func test_patterns_fire_scales_bullet_speed() -> void:
	var field := BulletField.new(10, Vector2(100, 100))
	BulletPatterns.fire(field, _foe("fan", 1), Vector2(50, 50), Vector2.ZERO, 0.0, 1.5)
	assert_float(field.velocities[0].length()).is_equal_approx(150.0, 0.01)


func test_patterns_fire_stops_at_a_full_pool() -> void:
	var field := BulletField.new(3, Vector2(100, 100))
	assert_int(BulletPatterns.fire(field, _foe("ring", 8), Vector2(50, 50), Vector2.ZERO, 0.0)).is_equal(
		3
	)


func test_patterns_same_inputs_give_the_same_volley() -> void:
	var def: EntryFoeDef = _foe("spiral", 5, 360.0, 33.0)
	var a: Array[Vector2] = BulletPatterns.directions(def, Vector2(3, 4), Vector2(9, 9), 1.7)
	var b: Array[Vector2] = BulletPatterns.directions(def, Vector2(3, 4), Vector2(9, 9), 1.7)
	assert_array(a).is_equal(b)
