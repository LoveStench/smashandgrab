extends GdUnitTestSuite
## Two weapons, no ammo (Draft 40): rates, volleys and swapping.


func _two() -> Armament:
	return Armament.new(
		TestDefs.weapon({ "id": "main", "fire_rate": 10.0 }),
		TestDefs.weapon({ "id": "other", "fire_rate": 2.0 }),
	)


## Draft 36: the quad launcher. Ten shots a second in a volley of four, then
## half a second more.
func _volley_gun() -> Armament:
	return Armament.new(
		TestDefs.weapon({ "id": "main", "fire_rate": 10.0, "volley": 4, "volley_pause": 0.5 }),
		TestDefs.weapon({ "id": "other", "fire_rate": 2.0 }),
	)


## Shots fired in `seconds`, holding fire (the first shot is at time 0).
func _shots_in(arms: Armament, seconds: float) -> int:
	var shots: int = 0
	for i: int in roundi(seconds * 60.0):
		if arms.try_fire() != null:
			shots += 1
		arms.tick(1.0 / 60.0)
	return shots


func test_try_fire_uses_the_first_weapon() -> void:
	assert_str(_two().try_fire().id).is_equal("main")


func test_try_fire_during_cooldown_returns_null() -> void:
	var arms: Armament = _two()
	arms.try_fire()
	assert_object(arms.try_fire()).is_null()


func test_try_fire_held_for_one_second_fires_at_fire_rate() -> void:
	assert_int(_shots_in(_two(), 1.0)).is_between(9, 10)


func test_armament_never_runs_dry() -> void:
	assert_int(_shots_in(_two(), 120.0)).is_between(1190, 1201)


func test_armament_select_takes_the_other_weapon() -> void:
	var arms: Armament = _two()
	assert_bool(arms.select(1)).is_true()
	assert_str(arms.try_fire().id).is_equal("other")


func test_armament_select_the_one_in_hand_is_refused() -> void:
	assert_bool(_two().select(0)).is_false()


func test_armament_select_an_empty_slot_is_refused() -> void:
	var arms := Armament.new(TestDefs.weapon({ "id": "main" }))
	assert_bool(arms.select(1)).is_false()
	assert_int(arms.active).is_equal(0)
	assert_str(arms.current().id).is_equal("main")


func test_armament_swapping_leaves_the_other_ready_to_fire() -> void:
	var arms: Armament = _two()
	arms.try_fire()
	arms.select(1)
	assert_object(arms.try_fire()).is_not_null()


func test_armament_swapping_does_not_skip_a_cooldown() -> void:
	var arms: Armament = _two()
	arms.select(1)
	arms.try_fire()
	arms.select(0)
	arms.select(1)
	assert_object(arms.try_fire()).is_null()


func test_armament_cooldown_runs_down_while_holstered() -> void:
	var arms: Armament = _two()
	arms.select(1)
	arms.try_fire()
	arms.select(0)
	arms.tick(0.5)
	arms.select(1)
	assert_object(arms.try_fire()).is_not_null()


func test_armament_set_weapon_replaces_it_ready_to_fire() -> void:
	var arms: Armament = _two()
	arms.try_fire()
	arms.set_weapon(0, TestDefs.weapon({ "id": "new" }))
	assert_str(arms.try_fire().id).is_equal("new")


func test_armament_set_weapon_null_never_empties_the_first_slot() -> void:
	var arms: Armament = _two()
	arms.set_weapon(0, null)
	assert_str(arms.current().id).is_equal("main")


func test_armament_emptying_the_slot_in_hand_goes_back_to_the_first() -> void:
	var arms: Armament = _two()
	arms.select(1)
	arms.set_weapon(1, null)
	assert_str(arms.current().id).is_equal("main")
	assert_object(arms.weapon_in(1)).is_null()


func test_armament_reset_takes_the_first_weapon_ready() -> void:
	var arms: Armament = _two()
	arms.try_fire()
	arms.select(1)
	arms.reset()
	assert_int(arms.active).is_equal(0)
	assert_object(arms.try_fire()).is_not_null()


func test_try_fire_records_last_fired_for_noise() -> void:
	var arms: Armament = _two()
	assert_object(arms.last_fired).is_null()
	arms.try_fire()
	assert_str(arms.last_fired.id).is_equal("main")


func test_try_fire_in_cooldown_leaves_last_fired_alone() -> void:
	var arms: Armament = _two()
	arms.try_fire()
	arms.last_fired = null
	arms.try_fire()
	assert_object(arms.last_fired).is_null()


## Stage 6: the fire-rate buff shortens every cooldown.
func test_armament_fire_rate_scale_fires_faster() -> void:
	var arms: Armament = _two()
	arms.fire_rate_scale = 2.0
	assert_int(_shots_in(arms, 1.0)).is_between(19, 21)


func test_armament_volley_fires_four_then_pauses() -> void:
	assert_int(_shots_in(_volley_gun(), 0.8)).is_equal(4)


func test_armament_volley_starts_again_after_the_pause() -> void:
	assert_int(_shots_in(_volley_gun(), 1.5)).is_equal(8)


func test_armament_is_mid_volley_until_the_last_shot() -> void:
	var arms: Armament = _volley_gun()
	var states: Array[bool] = [arms.is_mid_volley()]
	for k: int in 4:
		arms.try_fire()
		states.append(arms.is_mid_volley())
		arms.tick(1.0)
	assert_array(states).is_equal([false, true, true, true, false])


func test_armament_swapping_mid_volley_ends_it() -> void:
	var arms: Armament = _volley_gun()
	arms.try_fire()
	arms.select(1)
	assert_bool(arms.is_mid_volley()).is_false()


## One rocket out, then swapped away and back: its pause still has to run.
func test_armament_swapping_mid_volley_starts_the_pause() -> void:
	var arms: Armament = _volley_gun()
	arms.try_fire()
	arms.select(1)
	arms.select(0)
	arms.tick(0.4)
	assert_object(arms.try_fire()).is_null()
	arms.tick(0.25)
	assert_object(arms.try_fire()).is_not_null()


func test_armament_set_weapon_drops_the_volley() -> void:
	var arms: Armament = _volley_gun()
	arms.try_fire()
	arms.set_weapon(0, TestDefs.weapon())
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_reset_drops_the_volley() -> void:
	var arms: Armament = _volley_gun()
	arms.try_fire()
	arms.reset()
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_single_shot_gun_is_never_mid_volley() -> void:
	var arms: Armament = _two()
	arms.try_fire()
	assert_bool(arms.is_mid_volley()).is_false()


func test_armament_fire_rate_scale_shortens_the_volley_pause() -> void:
	var arms: Armament = _volley_gun()
	arms.fire_rate_scale = 2.0
	assert_int(_shots_in(arms, 0.8)).is_equal(8)

# --- Mods and pairs (Draft 58) ---


func test_armament_pair_takes_turns_and_fires_faster() -> void:
	var gun: WeaponDef = TestDefs.weapon({ "id": "main", "fire_rate": 10.0 })
	var arms := Armament.new(gun)
	arms.pair_rate = 1.28
	arms.set_weapon(0, gun, TestDefs.weapon({ "id": "main", "fire_rate": 10.0 }))
	arms.try_fire()
	var first: int = arms.last_hand
	arms.tick(1.0)
	arms.try_fire()
	assert_int(arms.last_hand).is_not_equal(first)
	assert_int(_shots_in(arms, 10.0)).is_between(125, 130)


func test_armament_every_fifth_shot_is_a_crit() -> void:
	var arms := Armament.new(
		TestDefs.weapon({ "damage": 10.0, "crit_every": 5, "crit_scale": 2.0 })
	)
	var damage: Array[float] = []
	for k: int in 5:
		damage.append(arms.try_fire().damage)
		arms.tick(1.0)
	assert_array(damage).is_equal([10.0, 10.0, 10.0, 10.0, 20.0])


func test_armament_rush_speeds_up_on_kills_then_runs_out() -> void:
	var gun: WeaponDef = TestDefs.weapon(
		{ "id": "main", "rush_bonus": 0.1, "rush_max": 0.2, "rush_seconds": 1.0 }
	)
	var arms := Armament.new(gun)
	for k: int in 5:
		arms.on_kill(gun)
	assert_float(arms._speed()).is_equal_approx(1.2, 0.001)
	arms.tick(1.1)
	assert_float(arms._speed()).is_equal_approx(1.0, 0.001)


func test_armament_spin_keep_holds_the_spin_then_lets_go() -> void:
	var arms := Armament.new(TestDefs.weapon({ "spin_seconds": 0.5, "spin_keep": 1.0 }))
	arms.hold(1.0, true)
	arms.hold(0.5, false)
	assert_float(arms.spin).is_equal(1.0)
	arms.hold(0.6, false)
	arms.hold(0.6, false)
	assert_float(arms.spin).is_equal(0.0)
