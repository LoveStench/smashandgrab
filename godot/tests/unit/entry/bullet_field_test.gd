extends GdUnitTestSuite
## BulletField (Stage 6): the entry's pooled bullets.


func _field(cap: int = 4) -> BulletField:
	return BulletField.new(cap, Vector2(400, 500))


func test_bullet_field_spawn_adds_one() -> void:
	var field: BulletField = _field()
	assert_bool(field.spawn(Vector2(10, 10), Vector2(0, 100))).is_true()
	assert_int(field.count).is_equal(1)


func test_bullet_field_full_refuses_and_counts() -> void:
	var field: BulletField = _field(2)
	field.spawn(Vector2.ZERO, Vector2.DOWN)
	field.spawn(Vector2.ZERO, Vector2.DOWN)
	assert_bool(field.spawn(Vector2.ZERO, Vector2.DOWN)).is_false()
	assert_int(field.count).is_equal(2)
	assert_int(field.refused).is_equal(1)


func test_bullet_field_step_moves_by_velocity() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2(100, 100), Vector2(0, 50))
	field.step(0.5)
	assert_vector(field.positions[0]).is_equal(Vector2(100, 125))


func test_bullet_field_step_culls_bullets_leaving_the_field() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2(100, 490), Vector2(0, 1000))
	field.spawn(Vector2(100, 100), Vector2(0, 10))
	field.step(0.1)
	assert_int(field.count).is_equal(1)
	assert_vector(field.positions[0]).is_equal(Vector2(100, 101))


func test_bullet_field_keeps_bullets_inside_the_margin() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2(100, 495), Vector2(0, 100))
	field.step(0.1)
	assert_int(field.count).is_equal(1)


func test_bullet_field_first_within_finds_a_bullet_in_reach() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2(0, 0), Vector2.ZERO)
	field.spawn(Vector2(50, 50), Vector2.ZERO)
	assert_int(field.first_within(Vector2(53, 54), 5.0)).is_equal(1)


func test_bullet_field_first_within_none_out_of_reach() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2(50, 50), Vector2.ZERO)
	assert_int(field.first_within(Vector2(60, 50), 5.0)).is_equal(-1)


func test_bullet_field_remove_swaps_the_last_in() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2(1, 1), Vector2.ZERO)
	field.spawn(Vector2(2, 2), Vector2.ZERO)
	field.spawn(Vector2(3, 3), Vector2.ZERO)
	field.remove(0)
	assert_int(field.count).is_equal(2)
	assert_vector(field.positions[0]).is_equal(Vector2(3, 3))


func test_bullet_field_clear_returns_how_many() -> void:
	var field: BulletField = _field()
	field.spawn(Vector2.ZERO, Vector2.ZERO)
	field.spawn(Vector2.ZERO, Vector2.ZERO)
	assert_int(field.clear()).is_equal(2)
	assert_int(field.count).is_equal(0)
