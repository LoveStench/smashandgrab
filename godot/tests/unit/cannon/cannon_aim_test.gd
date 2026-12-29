extends GdUnitTestSuite
## CannonAim (DESIGN §2, Drafts 43-45): the layout, the aim, the hover, and
## the hold to fire with its lock and reset.


func _def() -> CannonDef:
	var def := CannonDef.new()
	def.field_radius = 1000.0
	def.keyhole_radius = 200.0
	def.hold_seconds = 2.0
	def.lock_speed = 10.0
	def.event_radius = 100.0
	def.small_radius = 50.0
	return def


func _hulks() -> Array[HulkDef]:
	var easy := DifficultyDef.new()
	var hulks: Array[HulkDef] = []
	for k: int in 4:
		var hulk: HulkDef = HulkDef.make(
			"H%d" % k,
			PackedStringArray(["flesh"]),
			Vector2i(5, 4),
			easy,
			100 + k,
		)
		hulk.is_event = k == 0
		hulks.append(hulk)
	return hulks


func _aim() -> CannonAim:
	return CannonAim.new(_def(), _hulks())


func test_cannon_layout_puts_the_event_hulk_in_the_centre() -> void:
	assert_vector(_aim().positions[0]).is_equal(Vector2.ZERO)


func test_cannon_layout_small_hulks_sit_in_their_orbit() -> void:
	var aim: CannonAim = _aim()
	for k: int in range(1, 4):
		var reach: float = aim.positions[k].length() / 1000.0
		assert_float(reach).is_between(_def().small_orbit_min, _def().small_orbit_max)


func test_cannon_layout_same_offer_same_places() -> void:
	assert_array(_aim().positions).is_equal(_aim().positions)


func test_cannon_layout_small_hulks_do_not_overlap() -> void:
	var aim: CannonAim = _aim()
	for a: int in range(1, 4):
		for b: int in range(a + 1, 4):
			assert_float(aim.positions[a].distance_to(aim.positions[b])).is_greater(100.0)


func test_cannon_move_follows_the_mouse() -> void:
	var aim: CannonAim = _aim()
	aim.move(Vector2(30, -20))
	assert_vector(aim.aim).is_equal(Vector2(30, -20))


func test_cannon_move_stays_inside_the_field() -> void:
	var aim: CannonAim = _aim()
	aim.move(Vector2(5000, 0))
	assert_float(aim.aim.length()).is_equal_approx(1000.0, 0.001)


func test_cannon_hovered_is_the_hulk_under_the_reticle() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[2] + Vector2(10, 0)
	assert_int(aim.hovered()).is_equal(2)


func test_cannon_hovered_in_empty_space_is_none() -> void:
	var aim: CannonAim = _aim()
	aim.aim = Vector2(0, 160)
	assert_int(aim.hovered()).is_equal(-1)


func test_cannon_hovered_above_a_long_hulk_is_none() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[2] + Vector2(0, 40)
	assert_int(aim.hovered()).is_equal(-1)


func test_cannon_hovered_at_the_end_of_a_long_hulk_is_the_hulk() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[2] + Vector2(45, 0)
	assert_int(aim.hovered()).is_equal(2)


func test_cannon_press_on_a_hulk_locks_onto_it() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[1] + Vector2(20, 0)
	aim.press()
	assert_int(aim.locked).is_equal(1)


func test_cannon_while_locked_the_mouse_does_not_move_the_aim() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[1]
	aim.press()
	aim.move(Vector2(300, 0))
	assert_vector(aim.aim).is_equal(aim.positions[1])


func test_cannon_holding_pulls_the_aim_to_the_hulk_centre() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[1] + Vector2(40, 0)
	aim.press()
	for k: int in 30:
		aim.step(1.0 / 60.0)
	assert_float(aim.aim.distance_to(aim.positions[1])).is_less(2.0)


func test_cannon_holding_the_whole_time_fires_at_the_hulk() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[3]
	aim.press()
	var fired: bool = false
	for k: int in 121:
		fired = aim.step(1.0 / 60.0) or fired
	assert_bool(fired).is_true()
	assert_int(aim.fired_at).is_equal(3)


func test_cannon_letting_go_early_empties_the_charge_and_keeps_the_aim() -> void:
	var aim: CannonAim = _aim()
	aim.aim = aim.positions[1]
	aim.press()
	aim.step(0.5)
	var held_at: Vector2 = aim.aim
	assert_bool(aim.release()).is_true()
	assert_float(aim.charge).is_equal(0.0)
	assert_int(aim.locked).is_equal(-1)
	assert_vector(aim.aim).is_equal(held_at)


func test_cannon_letting_go_with_no_charge_reports_none() -> void:
	var aim: CannonAim = _aim()
	aim.press()
	assert_bool(aim.release()).is_false()


func test_cannon_holding_in_empty_space_never_charges() -> void:
	var aim: CannonAim = _aim()
	aim.aim = Vector2(0, 160)
	aim.press()
	assert_bool(aim.step(5.0)).is_false()
	assert_float(aim.charge_fraction()).is_equal(0.0)


func test_cannon_charge_fraction_is_capped_at_one() -> void:
	var aim: CannonAim = _aim()
	aim.charge = 10.0
	assert_float(aim.charge_fraction()).is_equal(1.0)


func test_cannon_out_of_view_lists_hulks_past_the_keyhole() -> void:
	var aim: CannonAim = _aim()
	assert_array(Array(aim.out_of_view())).contains_exactly([1, 2, 3])


func test_cannon_def_lint_reports_orbit_the_wrong_way_round() -> void:
	var problems: PackedStringArray = CannonDef.cross_check(
		{ "small_orbit_min": 0.9, "small_orbit_max": 0.5 }
	)
	assert_str("\n".join(problems)).contains("small_orbit_min must not be above small_orbit_max")
