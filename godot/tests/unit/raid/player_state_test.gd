extends GdUnitTestSuite


func _state() -> PlayerState:
	return PlayerState.new(TestDefs.player())


func test_take_damage_reduces_health() -> void:
	var state: PlayerState = _state()
	assert_float(state.take_damage(30.0)).is_equal(30.0)
	assert_float(state.health).is_equal(70.0)


func test_take_damage_overkill_clamps_to_zero_and_dies() -> void:
	var state: PlayerState = _state()
	assert_float(state.take_damage(500.0)).is_equal(100.0)
	assert_bool(state.is_dead()).is_true()


func test_take_damage_when_dead_takes_nothing() -> void:
	var state: PlayerState = _state()
	state.take_damage(500.0)
	assert_float(state.take_damage(10.0)).is_equal(0.0)


func test_take_damage_negative_is_ignored() -> void:
	var state: PlayerState = _state()
	assert_float(state.take_damage(-10.0)).is_equal(0.0)
	assert_float(state.health).is_equal(100.0)


func test_velocity_walking_uses_move_speed_and_clamps_input() -> void:
	assert_vector(_state().velocity(Vector2(3, 0))).is_equal(Vector2(100, 0))


func test_try_dash_uses_dash_speed_for_duration() -> void:
	var state: PlayerState = _state()
	assert_bool(state.try_dash(Vector2.UP)).is_true()
	assert_vector(state.velocity(Vector2.RIGHT)).is_equal(Vector2(0, -400))
	state.tick(0.21)
	assert_vector(state.velocity(Vector2.RIGHT)).is_equal(Vector2(100, 0))


func test_try_dash_during_cooldown_fails() -> void:
	var state: PlayerState = _state()
	state.try_dash(Vector2.UP)
	state.tick(0.3)
	assert_bool(state.try_dash(Vector2.UP)).is_false()
	state.tick(0.5)
	assert_bool(state.try_dash(Vector2.UP)).is_true()


func test_try_dash_without_direction_fails() -> void:
	assert_bool(_state().try_dash(Vector2.ZERO)).is_false()


func test_try_dash_when_dead_fails() -> void:
	var state: PlayerState = _state()
	state.take_damage(500.0)
	assert_bool(state.try_dash(Vector2.UP)).is_false()
	assert_vector(state.velocity(Vector2.RIGHT)).is_equal(Vector2.ZERO)


func test_reset_restores_health() -> void:
	var state: PlayerState = _state()
	state.take_damage(500.0)
	state.reset()
	assert_float(state.health).is_equal(100.0)
