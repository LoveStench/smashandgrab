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


func test_take_contact_lands_and_starts_guard() -> void:
	var state: PlayerState = _state()
	assert_float(state.take_contact(5.0)).is_equal(5.0)
	assert_bool(state.is_guarded()).is_true()


func test_take_contact_during_guard_takes_nothing() -> void:
	var state: PlayerState = _state()
	state.take_contact(5.0)
	state.tick(0.2)
	assert_float(state.take_contact(5.0)).is_equal(0.0)
	assert_float(state.health).is_equal(95.0)


func test_take_contact_after_guard_lands_again() -> void:
	var state: PlayerState = _state()
	state.take_contact(5.0)
	state.tick(0.36)
	assert_bool(state.is_guarded()).is_false()
	assert_float(state.take_contact(5.0)).is_equal(5.0)


func test_take_contact_zero_does_not_start_guard() -> void:
	var state: PlayerState = _state()
	state.take_contact(0.0)
	assert_bool(state.is_guarded()).is_false()


func test_take_damage_ignores_contact_guard() -> void:
	var state: PlayerState = _state()
	state.take_contact(5.0)
	assert_float(state.take_damage(10.0)).is_equal(10.0)


func test_reset_clears_contact_guard() -> void:
	var state: PlayerState = _state()
	state.take_contact(5.0)
	state.reset()
	assert_bool(state.is_guarded()).is_false()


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


func test_guard_blink_alpha_alternates_dim_and_full() -> void:
	assert_float(RaidPlayer.guard_blink_alpha(0)).is_equal(RaidPlayer.GUARD_BLINK_ALPHA)
	assert_float(RaidPlayer.guard_blink_alpha(RaidPlayer.GUARD_BLINK_MSEC)).is_equal(1.0)
	assert_float(RaidPlayer.guard_blink_alpha(RaidPlayer.GUARD_BLINK_MSEC * 2)).is_equal(
		RaidPlayer.GUARD_BLINK_ALPHA
	)


func _tick(state: PlayerState, seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		state.tick(1.0 / 60.0)


func test_start_heal_spreads_the_amount_over_the_time() -> void:
	var state: PlayerState = _state()
	state.take_damage(60.0)
	state.start_heal(40.0, 1.0)
	_tick(state, 0.5)
	assert_float(state.health).is_equal_approx(60.0, 0.5)
	_tick(state, 0.6)
	assert_float(state.health).is_equal_approx(80.0, 0.01)
	assert_bool(state.is_healing()).is_false()


func test_start_heal_never_goes_past_max_health() -> void:
	var state: PlayerState = _state()
	state.take_damage(10.0)
	state.start_heal(40.0, 1.0)
	_tick(state, 1.2)
	assert_float(state.health).is_equal(100.0)
	assert_bool(state.is_healing()).is_false()


func test_start_heal_continues_through_damage() -> void:
	var state: PlayerState = _state()
	state.take_damage(50.0)
	state.start_heal(40.0, 1.0)
	_tick(state, 0.5)
	state.take_damage(10.0)
	assert_bool(state.is_healing()).is_true()
	_tick(state, 0.6)
	assert_float(state.health).is_equal_approx(80.0, 0.01)


func test_start_heal_when_dead_or_not_positive_is_refused() -> void:
	var state: PlayerState = _state()
	assert_bool(state.start_heal(0.0, 1.0)).is_false()
	assert_bool(state.start_heal(-5.0, 1.0)).is_false()
	state.take_damage(500.0)
	assert_bool(state.start_heal(40.0, 1.0)).is_false()


func test_death_mid_heal_stops_it() -> void:
	var state: PlayerState = _state()
	state.take_damage(50.0)
	state.start_heal(40.0, 1.0)
	state.take_damage(500.0)
	_tick(state, 0.5)
	assert_float(state.health).is_equal(0.0)
	assert_bool(state.is_healing()).is_false()


func test_reset_clears_healing() -> void:
	var state: PlayerState = _state()
	state.take_damage(50.0)
	state.start_heal(40.0, 1.0)
	state.reset()
	assert_bool(state.is_healing()).is_false()


func test_is_full_health() -> void:
	var state: PlayerState = _state()
	assert_bool(state.is_full_health()).is_true()
	state.take_damage(1.0)
	assert_bool(state.is_full_health()).is_false()


## Stage 6: the max-health buff raises the cap healing and resets reach.
func test_player_state_bonus_health_raises_max_health() -> void:
	var state: PlayerState = _state()
	state.bonus_health = 15.0
	state.reset()
	assert_float(state.max_health()).is_equal(115.0)
	assert_float(state.health).is_equal(115.0)
	assert_bool(state.is_full_health()).is_true()


func test_player_state_heal_stops_at_the_buffed_max() -> void:
	var state: PlayerState = _state()
	state.bonus_health = 15.0
	state.reset()
	state.take_damage(10.0)
	state.start_heal(100.0, 0.1)
	_tick(state, 0.5)
	assert_float(state.health).is_equal(115.0)


## Stage 6: the move-speed buff scales walking, not the dash.
func test_player_state_speed_scale_scales_walking() -> void:
	var state: PlayerState = _state()
	state.speed_scale = 1.08
	var expected: float = state.def.move_speed * 1.08
	assert_float(state.velocity(Vector2.RIGHT).x).is_equal_approx(expected, 0.001)


## Stage 8: permanent upgrades, apart from the buff bonus.
func _upgraded(effect: String, amount: float) -> PlayerState:
	var upgrades := Upgrades.new()
	upgrades.add(TestProgress.node("x", 1, effect, amount))
	var state: PlayerState = _state()
	state.set_upgrades(upgrades)
	return state


func test_player_state_upgrade_health_adds_to_the_buff_bonus() -> void:
	var state: PlayerState = _upgraded("max_health", 25.0)
	assert_float(state.health).is_equal(125.0)
	state.bonus_health = 15.0
	assert_float(state.max_health()).is_equal(140.0)


func test_player_state_dash_upgrade_shortens_the_wait() -> void:
	var state: PlayerState = _upgraded("dash_cooldown", 0.1)
	state.try_dash(Vector2.RIGHT)
	_tick(state, state.def.dash_duration + state.def.dash_cooldown - 0.08)
	assert_bool(state.try_dash(Vector2.RIGHT)).is_true()


func test_player_state_one_charge_waits_for_the_cooldown() -> void:
	var state: PlayerState = _state()
	assert_bool(state.try_dash(Vector2.RIGHT)).is_true()
	_tick(state, state.def.dash_duration + 0.05)
	assert_bool(state.try_dash(Vector2.RIGHT)).is_false()


func test_player_state_second_charge_dashes_again_then_refills_one_by_one() -> void:
	var state: PlayerState = _upgraded("dash_charges", 1.0)
	var wait: float = state.def.dash_duration + state.def.dash_cooldown
	assert_bool(state.try_dash(Vector2.RIGHT)).is_true()
	assert_bool(state.try_dash(Vector2.RIGHT)).is_false() # still dashing
	_tick(state, state.def.dash_duration + 0.02)
	assert_bool(state.try_dash(Vector2.RIGHT)).is_true()
	_tick(state, state.def.dash_duration + 0.02)
	assert_bool(state.try_dash(Vector2.RIGHT)).is_false()
	_tick(state, wait)
	assert_int(state.dashes).is_equal(1)
	_tick(state, wait)
	assert_int(state.dashes).is_equal(2)


## Holds the dash for `seconds`, or until it ends. Returns how long it went on.
func _hold(state: PlayerState, seconds: float, steer: Vector2 = Vector2.ZERO) -> float:
	var gone: float = 0.0
	while gone < seconds and state.is_dashing():
		state.hold_charge(steer, 1.0 / 60.0)
		state.tick(1.0 / 60.0)
		gone += 1.0 / 60.0
	return gone


func test_held_dash_without_the_set_ends_as_usual() -> void:
	var state: PlayerState = _state()
	state.try_dash(Vector2.RIGHT)
	assert_float(_hold(state, 3.0)).is_equal_approx(state.dash_seconds(), 0.03)


func test_held_dash_goes_on_for_the_charge_and_no_longer() -> void:
	var state: PlayerState = _state()
	state.charge_seconds = 1.0
	state.try_dash(Vector2.RIGHT)
	assert_float(_hold(state, 3.0)).is_equal_approx(1.0, 0.07)


func test_charge_let_go_ends_and_the_next_waits_in_full() -> void:
	var state: PlayerState = _state()
	state.charge_seconds = 1.0
	state.try_dash(Vector2.RIGHT)
	_hold(state, 0.6)
	assert_bool(state.is_charging()).is_true()
	state.tick(0.1)
	assert_bool(state.is_dashing()).is_false()
	assert_int(state.dashes).is_equal(0)
	state.tick(maxf(state.def.dash_cooldown - 0.2, 0.0))
	assert_int(state.dashes).is_equal(0)
	state.tick(0.3)
	assert_int(state.dashes).is_equal(1)


func test_charge_turns_towards_the_way_you_steer() -> void:
	var state: PlayerState = _state()
	state.charge_seconds = 1.0
	state.try_dash(Vector2.RIGHT)
	_hold(state, 0.8, Vector2.DOWN)
	assert_float(state.dash_direction.dot(Vector2.DOWN)).is_greater(0.9)


func test_charge_into_a_wall_goes_the_way_you_steer_at_once() -> void:
	var state: PlayerState = _state()
	state.charge_seconds = 2.0
	state.try_dash(Vector2.RIGHT)
	_hold(state, 0.5, Vector2.RIGHT)
	state.turn_charge(Vector2.DOWN)
	assert_vector(state.dash_direction).is_equal(Vector2.DOWN)
	assert_bool(state.is_charging()).is_true()


func test_charge_into_a_wall_without_steering_keeps_going() -> void:
	var state: PlayerState = _state()
	state.charge_seconds = 2.0
	state.try_dash(Vector2.RIGHT)
	_hold(state, 0.5, Vector2.RIGHT)
	state.turn_charge(Vector2.ZERO)
	assert_vector(state.dash_direction).is_equal(Vector2.RIGHT)
