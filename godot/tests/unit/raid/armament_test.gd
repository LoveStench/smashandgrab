extends GdUnitTestSuite


func _armament(ammo: int) -> Armament:
	return Armament.new(
		TestDefs.weapon({ "id": "main", "fire_rate": 10.0 }),
		TestDefs.weapon({ "id": "side", "ammo_per_shot": 0, "fire_rate": 2.0 }),
		ammo,
	)


func test_try_fire_uses_primary_and_spends_ammo() -> void:
	var arms: Armament = _armament(5)
	assert_str(arms.try_fire().id).is_equal("main")
	assert_int(arms.ammo).is_equal(4)


func test_try_fire_during_cooldown_returns_null() -> void:
	var arms: Armament = _armament(5)
	arms.try_fire()
	assert_object(arms.try_fire()).is_null()


func test_try_fire_held_for_one_second_fires_at_fire_rate() -> void:
	var arms: Armament = _armament(100)
	var shots: int = 0
	for i: int in 60:
		if arms.try_fire() != null:
			shots += 1
		arms.tick(1.0 / 60.0)
	assert_int(shots).is_between(9, 10)


func test_try_fire_last_round_switches_to_sidearm_and_flags_once() -> void:
	var arms: Armament = _armament(1)
	arms.try_fire()
	assert_bool(arms.just_emptied).is_true()
	assert_bool(arms.is_on_sidearm()).is_true()
	arms.tick(1.0)
	assert_str(arms.try_fire().id).is_equal("side")
	assert_bool(arms.just_emptied).is_false()


func test_try_fire_sidearm_never_spends_ammo() -> void:
	var arms: Armament = _armament(0)
	arms.try_fire()
	assert_int(arms.ammo).is_equal(0)


func test_add_ammo_returns_to_primary() -> void:
	var arms: Armament = _armament(0)
	arms.add_ammo(3)
	assert_bool(arms.is_on_sidearm()).is_false()


func test_add_ammo_negative_is_ignored() -> void:
	var arms: Armament = _armament(2)
	arms.add_ammo(-5)
	assert_int(arms.ammo).is_equal(2)


func test_new_negative_starting_ammo_is_zero() -> void:
	assert_int(_armament(-4).ammo).is_equal(0)


func test_armament_infinite_never_spends_ammo() -> void:
	var armament := Armament.new(TestDefs.weapon(), TestDefs.weapon({ "id": "side" }), 10)
	armament.infinite = true
	for i: int in 50:
		armament.tick(1.0)
		armament.try_fire()
	assert_int(armament.ammo).is_equal(10)
	assert_bool(armament.is_on_sidearm()).is_false()


func test_armament_set_primary_swaps_and_keeps_pool() -> void:
	var armament := Armament.new(
		TestDefs.weapon(),
		TestDefs.weapon({ "id": "side", "ammo_per_shot": 0 }),
		50,
	)
	var other := TestDefs.weapon({ "id": "other" })
	armament.set_primary(other)
	assert_object(armament.primary).is_same(other)
	assert_int(armament.ammo).is_equal(50)


func test_armament_set_primary_null_is_ignored() -> void:
	var first := TestDefs.weapon()
	var armament := Armament.new(first, TestDefs.weapon({ "id": "side", "ammo_per_shot": 0 }), 50)
	armament.set_primary(null)
	assert_object(armament.primary).is_same(first)


func test_armament_counts_rounds_spent_and_found() -> void:
	var armament: Armament = _armament(5)
	armament.try_fire()
	armament.tick(1.0)
	armament.try_fire()
	armament.add_ammo(60)
	assert_int(armament.ammo_spent).is_equal(2)
	assert_int(armament.ammo_found).is_equal(60)


func test_armament_infinite_and_sidearm_count_nothing_spent() -> void:
	var armament: Armament = _armament(0)
	armament.try_fire()
	assert_int(armament.ammo_spent).is_equal(0)
	armament.infinite = true
	armament.add_ammo(1)
	armament.tick(1.0)
	armament.try_fire()
	assert_int(armament.ammo_spent).is_equal(0)


func test_armament_negative_add_counts_nothing_found() -> void:
	var armament: Armament = _armament(5)
	armament.add_ammo(-10)
	assert_int(armament.ammo_found).is_equal(0)


func test_armament_reset_restores_pool_and_clears_counters() -> void:
	var armament: Armament = _armament(5)
	armament.try_fire()
	armament.add_ammo(60)
	armament.reset(450)
	assert_int(armament.ammo).is_equal(450)
	assert_int(armament.ammo_spent + armament.ammo_found).is_equal(0)


func _capped(ammo: int, cap: int) -> Armament:
	return Armament.new(
		TestDefs.weapon({ "id": "main", "fire_rate": 10.0 }),
		TestDefs.weapon({ "id": "side", "ammo_per_shot": 0, "fire_rate": 2.0 }),
		ammo,
		cap,
	)


func test_armament_add_ammo_stops_at_the_cap() -> void:
	var armament: Armament = _capped(300, 350)
	armament.add_ammo(60)
	assert_int(armament.ammo).is_equal(350)


func test_armament_add_ammo_counts_only_rounds_that_fit() -> void:
	var armament: Armament = _capped(320, 350)
	armament.add_ammo(60)
	assert_int(armament.ammo_found).is_equal(30)


func test_armament_add_ammo_when_full_adds_and_counts_nothing() -> void:
	var armament: Armament = _capped(350, 350)
	armament.add_ammo(60)
	assert_int(armament.ammo).is_equal(350)
	assert_int(armament.ammo_found).is_equal(0)


func test_armament_starting_ammo_above_the_cap_is_clamped() -> void:
	assert_int(_capped(450, 350).ammo).is_equal(350)


func test_armament_reset_above_the_cap_is_clamped() -> void:
	var armament: Armament = _capped(10, 350)
	armament.reset(450)
	assert_int(armament.ammo).is_equal(350)


func test_armament_is_full_only_at_the_cap() -> void:
	var armament: Armament = _capped(350, 350)
	assert_bool(armament.is_full()).is_true()
	armament.try_fire()
	assert_bool(armament.is_full()).is_false()


func test_armament_zero_cap_is_never_full_and_unlimited() -> void:
	var armament: Armament = _capped(10, 0)
	armament.add_ammo(5000)
	assert_int(armament.ammo).is_equal(5010)
	assert_bool(armament.is_full()).is_false()


func test_try_fire_records_last_fired_for_noise() -> void:
	var arms: Armament = _armament(5)
	assert_object(arms.last_fired).is_null()
	arms.try_fire()
	assert_str(arms.last_fired.id).is_equal("main")


func test_try_fire_in_cooldown_leaves_last_fired_alone() -> void:
	var arms: Armament = _armament(5)
	arms.try_fire()
	arms.last_fired = null
	arms.try_fire()
	assert_object(arms.last_fired).is_null()


## Stage 6: the fire-rate buff shortens every cooldown.
func test_armament_fire_rate_scale_fires_faster() -> void:
	var arms: Armament = _armament(100)
	arms.fire_rate_scale = 2.0
	var shots: int = 0
	for i: int in 60:
		if arms.try_fire() != null:
			shots += 1
		arms.tick(1.0 / 60.0)
	assert_int(shots).is_between(19, 21)


## Draft 36: the quad launcher. Ten shots a second in a volley of four, then
## half a second more.
func _volley_gun(ammo: int) -> Armament:
	return Armament.new(
		TestDefs.weapon({ "id": "main", "fire_rate": 10.0, "volley": 4, "volley_pause": 0.5 }),
		TestDefs.weapon({ "id": "side", "ammo_per_shot": 0, "fire_rate": 2.0 }),
		ammo,
	)


## Shots fired in `seconds`, holding fire (the first shot is at time 0).
func _shots_in(arms: Armament, seconds: float) -> int:
	var shots: int = 0
	for i: int in roundi(seconds * 60.0):
		if arms.try_fire() != null:
			shots += 1
		arms.tick(1.0 / 60.0)
	return shots


func test_armament_volley_fires_four_then_pauses() -> void:
	var arms: Armament = _volley_gun(100)
	assert_int(_shots_in(arms, 0.8)).is_equal(4)


func test_armament_volley_starts_again_after_the_pause() -> void:
	var arms: Armament = _volley_gun(100)
	assert_int(_shots_in(arms, 1.5)).is_equal(8)


func test_armament_is_mid_volley_until_the_last_shot() -> void:
	var arms: Armament = _volley_gun(100)
	var states: Array[bool] = [arms.is_mid_volley()]
	for k: int in 4:
		arms.try_fire()
		states.append(arms.is_mid_volley())
		arms.tick(1.0)
	assert_array(states).is_equal([false, true, true, true, false])


func test_armament_volley_ends_when_the_ammo_does() -> void:
	var arms: Armament = _volley_gun(2)
	arms.try_fire()
	arms.tick(1.0)
	arms.try_fire()
	assert_bool(arms.just_emptied).is_true()
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_set_primary_drops_the_volley() -> void:
	var arms: Armament = _volley_gun(100)
	arms.try_fire()
	arms.set_primary(TestDefs.weapon())
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_reset_drops_the_volley() -> void:
	var arms: Armament = _volley_gun(100)
	arms.try_fire()
	arms.reset(100)
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_single_shot_gun_is_never_mid_volley() -> void:
	var arms: Armament = _armament(5)
	arms.try_fire()
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_fire_rate_scale_shortens_the_volley_pause() -> void:
	var arms: Armament = _volley_gun(100)
	arms.fire_rate_scale = 2.0
	assert_int(_shots_in(arms, 0.8)).is_equal(8)
