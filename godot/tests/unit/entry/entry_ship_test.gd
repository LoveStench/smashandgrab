extends GdUnitTestSuite
## EntryShip (Stage 6): movement, the laser's slow, defence pulses and the
## spread's cadence.


func _ship() -> EntryShip:
	return EntryShip.new(EntryDef.new())


func test_entry_ship_starts_low_in_the_middle() -> void:
	var ship: EntryShip = _ship()
	assert_vector(ship.position).is_equal(Vector2(202.5, 459))


func test_entry_ship_moves_at_ship_speed() -> void:
	var ship: EntryShip = _ship()
	var before: Vector2 = ship.position
	ship.move(Vector2.LEFT, false, 0.1)
	assert_float(before.x - ship.position.x).is_equal_approx(23.0, 0.001)


func test_entry_ship_laser_halves_its_speed() -> void:
	var ship: EntryShip = _ship()
	var before: Vector2 = ship.position
	ship.move(Vector2.LEFT, true, 0.1)
	assert_float(before.x - ship.position.x).is_equal_approx(11.5, 0.001)


func test_entry_ship_stays_inside_the_field() -> void:
	var ship: EntryShip = _ship()
	ship.move(Vector2(-1, -1), false, 100.0)
	assert_vector(ship.position).is_equal(Vector2(12, 12))


func test_entry_ship_hit_spends_a_pulse_and_guards() -> void:
	var ship: EntryShip = _ship()
	assert_int(ship.hit()).is_equal(EntryShip.Hit.PULSE)
	assert_int(ship.pulses).is_equal(2)
	assert_bool(ship.is_guarded()).is_true()


func test_entry_ship_hit_while_guarded_does_nothing() -> void:
	var ship: EntryShip = _ship()
	ship.hit()
	assert_int(ship.hit()).is_equal(EntryShip.Hit.GUARDED)
	assert_int(ship.pulses).is_equal(2)


func test_entry_ship_hit_with_no_pulses_is_exposed_and_guarded() -> void:
	var ship: EntryShip = _ship()
	ship.pulses = 0
	assert_int(ship.hit()).is_equal(EntryShip.Hit.EXPOSED)
	assert_bool(ship.is_guarded()).is_true()


func test_entry_ship_guard_wears_off() -> void:
	var ship: EntryShip = _ship()
	ship.hit()
	ship.tick(2.0)
	assert_bool(ship.is_guarded()).is_false()


func test_entry_ship_spread_fires_at_its_rate() -> void:
	var ship: EntryShip = _ship()
	var volleys: int = 0
	for k: int in 60:
		if ship.spread_due():
			volleys += 1
		ship.tick(1.0 / 60.0)
	assert_int(volleys).is_between(11, 13)


func test_entry_ship_spread_fans_upward() -> void:
	var dirs: Array[Vector2] = _ship().spread_directions()
	assert_int(dirs.size()).is_equal(5)
	assert_vector(dirs[2]).is_equal_approx(Vector2.UP, Vector2(0.001, 0.001))
