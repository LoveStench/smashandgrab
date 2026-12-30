extends GdUnitTestSuite


func test_screen_shake_add_accumulates_trauma() -> void:
	var shake := ScreenShake.new()
	shake.add(0.2)
	shake.add(0.3)
	assert_float(shake.trauma).is_equal_approx(0.5, 0.0001)


func test_screen_shake_add_clamps_at_one() -> void:
	var shake := ScreenShake.new()
	shake.add(5.0)
	assert_float(shake.trauma).is_equal(1.0)


func test_screen_shake_add_negative_is_ignored() -> void:
	var shake := ScreenShake.new()
	shake.add(0.4)
	shake.add(-1.0)
	assert_float(shake.trauma).is_equal_approx(0.4, 0.0001)


func test_screen_shake_tick_decays_to_zero_not_below() -> void:
	var shake := ScreenShake.new()
	shake.add(0.5)
	shake.tick(0.1, 2.0)
	assert_float(shake.trauma).is_equal_approx(0.3, 0.0001)
	shake.tick(10.0, 2.0)
	assert_float(shake.trauma).is_equal(0.0)


func test_screen_shake_offset_zero_trauma_is_zero() -> void:
	assert_vector(ScreenShake.new().offset(10.0)).is_equal(Vector2.ZERO)


func test_screen_shake_offset_full_trauma_is_whole_pixels_within_max() -> void:
	var shake := ScreenShake.new(7)
	shake.add(1.0)
	var moved: bool = false
	for i: int in 50:
		var offset: Vector2 = shake.offset(6.0)
		assert_float(absf(offset.x)).is_less_equal(6.0)
		assert_float(absf(offset.y)).is_less_equal(6.0)
		assert_vector(offset).is_equal(offset.round())
		moved = moved or offset != Vector2.ZERO
	assert_bool(moved).is_true()


func test_screen_shake_same_seed_same_offsets() -> void:
	var a := ScreenShake.new(3)
	var b := ScreenShake.new(3)
	a.add(1.0)
	b.add(1.0)
	assert_vector(a.offset(8.0)).is_equal(b.offset(8.0))


## Playtest 2026-12-30: at full rev, with kills on top, it sat at full shake.
func test_screen_shake_minigun_at_full_rev_stays_calm() -> void:
	var feel: FeelDef = GameData.feel()
	var gun: WeaponDef = GameData.weapon("minigun")
	var shake := ScreenShake.new()
	var kills_a_second: float = 25.0
	for _tick: int in 180:
		shake.add(feel.shake_fire * gun.punch * gun.fire_rate / 60.0)
		shake.add(feel.shake_kill * kills_a_second / 60.0)
		shake.tick(1.0 / 60.0, feel.shake_decay)
	assert_float(shake.trauma).is_less(0.3)
