extends GdUnitTestSuite
## RaidPowerUps (Draft 50): a dropped buff pops out, hangs, then flies to
## the player and is taken.

const TICK := 1.0 / 60.0


func _ups() -> RaidPowerUps:
	var ups := RaidPowerUps.new()
	ups.delay = 0.3
	ups.speed = 300.0
	ups.radius = 16.0
	return ups


func test_raid_power_ups_add_holds_the_kind() -> void:
	var ups: RaidPowerUps = _ups()
	assert_bool(ups.add(Vector2.ZERO, "damage_up")).is_true()
	assert_int(ups.count()).is_equal(1)
	assert_str(ups.buffs[0]).is_equal("damage_up")


func test_raid_power_ups_empty_kind_is_refused() -> void:
	assert_bool(_ups().add(Vector2.ZERO, "")).is_false()


func test_raid_power_ups_cap_refuses_extras() -> void:
	var ups: RaidPowerUps = _ups()
	for k: int in RaidPowerUps.CAP:
		ups.add(Vector2.ZERO, "damage_up")
	assert_bool(ups.add(Vector2.ZERO, "damage_up")).is_false()
	assert_int(ups.count()).is_equal(RaidPowerUps.CAP)


func test_raid_power_ups_wait_before_flying_even_on_the_player() -> void:
	var ups: RaidPowerUps = _ups()
	ups.add(Vector2.ZERO, "damage_up")
	assert_array(ups.step(TICK, Vector2.ZERO)).is_empty()
	assert_int(ups.count()).is_equal(1)


func test_raid_power_ups_fly_to_the_player_and_are_taken() -> void:
	var ups: RaidPowerUps = _ups()
	ups.add(Vector2.ZERO, "oxygen_up")
	var got: Array[String] = []
	for k: int in 120:
		got.append_array(ups.step(TICK, Vector2(200, 0)))
	assert_array(got).is_equal(["oxygen_up"])
	assert_int(ups.count()).is_equal(0)


func test_raid_power_ups_pop_upwards_during_the_wait() -> void:
	var ups: RaidPowerUps = _ups()
	ups.add(Vector2(0, 100), "damage_up")
	ups.step(0.1, Vector2(0, 1000))
	assert_float(ups.positions[0].y).is_less(100.0)


func test_raid_power_ups_taken_in_order() -> void:
	var ups: RaidPowerUps = _ups()
	ups.add(Vector2(10, 0), "a")
	ups.add(Vector2(-10, 0), "b")
	var got: Array[String] = []
	for k: int in 60:
		got.append_array(ups.step(TICK, Vector2.ZERO))
	assert_array(got).is_equal(["a", "b"])


func test_raid_power_ups_take_their_numbers_from_raid_data() -> void:
	var def: RaidDef = GameData.raid()
	var ups := RaidPowerUps.new(def)
	assert_float(ups.delay).is_equal(def.power_up_delay)
	assert_float(ups.speed).is_equal(def.power_up_speed)
	assert_float(ups.radius).is_equal(def.power_up_radius)


func test_raid_power_ups_clear_empties() -> void:
	var ups: RaidPowerUps = _ups()
	ups.add(Vector2.ZERO, "a")
	ups.clear()
	assert_int(ups.count()).is_equal(0)
