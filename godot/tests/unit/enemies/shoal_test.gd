extends GdUnitTestSuite
## Her (Stage 16): the entrance, the pounce, the grab and both ways out of it, what her
## hide stops, and being pushed back and returning.

const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _fields: FieldPair
var _swarm: SwarmSim
var _shoal: Shoal
var _her_type: int = 0


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_swarm = SwarmSim.new(GameData.enemy("swarmer"), 64, _grid.size_pixels())
	_her_type = _swarm.add_type(GameData.enemy("her"))
	_fields = FieldPair.new(_grid, GameData.raid().field_box())
	_shoal = Shoal.new(GameData.shoal(), _swarm, _grid, _fields.ground, 5)
	_swarm.guard = _shoal.through
	_shoal.prey.at = Vector2(900, 600)
	_fields.build_now(RoomGrid.world_to_cell(_shoal.prey.at))


## Her, here and past her entrance.
func _add(at: Vector2) -> ShoalHer:
	_shoal.join(_swarm.spawn(at, _her_type, true))
	_shoal.her._charge_next = false
	_shoal.her._enter(ShoalHer.State.STALK, _shoal.def.rest_seconds)
	return _shoal.her


func _run(seconds: float) -> void:
	for k: int in roundi(seconds / TICK):
		_shoal.step(TICK)
		_swarm.step(TICK, _grid, _fields.ground, _shoal.prey.at, 9.0)
		_shoal.on_deaths()
		_swarm.clear_deaths()


## Puts her in the air, about to come down `off` the player.
func _drop_her(off: Vector2) -> void:
	_add(_shoal.prey.at + Vector2(-200, 0))
	_shoal.her.target = _shoal.prey.at + off
	_shoal.her.state = ShoalHer.State.LEAP
	_shoal.her.left = TICK * 0.5
	_shoal.step(TICK)


func test_landing_on_the_player_grabs_and_never_kills() -> void:
	_shoal.prey.health = 10.0
	_drop_her(Vector2.ZERO)
	assert_bool(_shoal.prey.gripped).is_true()
	assert_float(_shoal.prey.pain).is_equal_approx(9.0, 0.01)


func test_a_miss_leaves_her_open() -> void:
	_drop_her(Vector2(0, 90))
	assert_bool(_shoal.prey.gripped).is_false()
	assert_int(_shoal.her.state).is_equal(ShoalHer.State.OPEN)


func test_firing_in_her_mouth_breaks_free_before_the_bite() -> void:
	_drop_her(Vector2.ZERO)
	_shoal.prey.firing = true
	_run(_shoal.def.free_seconds + 0.1)
	assert_bool(_shoal.prey.gripped).is_false()
	assert_array(_shoal.cues).contains([&"her_spit"])
	assert_array(_shoal.cues).not_contains([&"her_bite"])


func test_not_firing_in_her_mouth_ends_in_a_bite() -> void:
	_drop_her(Vector2.ZERO)
	_run(_shoal.def.hold_seconds + 0.1)
	assert_array(_shoal.cues).contains([&"her_bite"])


func test_a_near_dodge_with_no_dash_left_gives_it_back() -> void:
	_shoal.prey.spent = true
	_drop_her(Vector2(0, 90))
	assert_bool(_shoal.prey.dash_back).is_true()


func test_a_pounce_crosses_a_gap_but_not_a_wall() -> void:
	_grid.set_gap(Vector2i(20, 10), true)
	assert_bool(_shoal.ground.lane(Vector2(560, 336), Vector2(760, 336))).is_true()
	_grid.set_solid(Vector2i(20, 10), true)
	assert_bool(_shoal.ground.lane(Vector2(560, 336), Vector2(760, 336))).is_false()


func test_she_screams_then_charges_then_breaks_in() -> void:
	_shoal.join(_swarm.spawn(Vector2(300, 600), _her_type, true))
	assert_bool(_shoal.screamed).is_true()
	assert_bool(_shoal.holds_the_horde()).is_true()
	_run(ShoalHer.SCREAMS + 0.1)
	assert_int(_shoal.her.state).is_equal(ShoalHer.State.CHARGE)
	_run(2.0)
	assert_bool(_shoal.broke_in).is_true()


func test_she_cannot_be_hurt_while_she_screams_her_way_in() -> void:
	_shoal.join(_swarm.spawn(Vector2(300, 600), _her_type, true))
	_swarm.damage(_shoal.her.i, 500.0, Vector2.RIGHT)
	assert_float(_swarm.health[_shoal.her.i]).is_equal(_swarm.def_of(_shoal.her.i).max_health)


func test_she_walks_to_the_player_and_pounces() -> void:
	_add(Vector2(300, 600))
	_run(12.0)
	assert_array(_shoal.cues).contains([&"her_crouch", &"her_leap", &"her_land"])


func test_her_hide_stops_some_of_a_shot_and_her_mouth_does_not() -> void:
	var her: ShoalHer = _add(Vector2(300, 600))
	var full: float = _swarm.health[her.i]
	_swarm.damage(her.i, 100.0, Vector2.RIGHT)
	assert_float(full - _swarm.health[her.i]).is_equal_approx(100.0 * _shoal.def.hide_scale, 0.1)
	her.state = ShoalHer.State.OPEN
	full = _swarm.health[her.i]
	_swarm.damage(her.i, 100.0, Vector2.RIGHT)
	assert_float(full - _swarm.health[her.i]).is_equal_approx(100.0 * _shoal.def.open_scale, 0.1)


func test_no_hit_takes_more_than_a_third_of_her_at_once() -> void:
	var her: ShoalHer = _add(Vector2(300, 600))
	var most: float = _swarm.def_of(her.i).max_health
	_swarm.damage(her.i, 99999.0, Vector2.RIGHT)
	assert_float(_swarm.health[her.i]).is_equal_approx(most * 2.0 / 3.0, 0.1)
	_shoal.step(TICK)
	assert_int(her.tier).is_equal(1)
	assert_int(her.state).is_equal(ShoalHer.State.SHRIEK)


func test_a_third_of_her_health_sends_her_off_and_the_horde_back() -> void:
	var her: ShoalHer = _add(Vector2(300, 200))
	her.left = 99.0
	_run(ShoalHer.TOO_SOON + 0.1)
	_swarm.damage(her.i, 99999.0, Vector2.RIGHT)
	assert_bool(_shoal.holds_the_horde()).is_true()
	_run(1.2)
	assert_int(her.state).is_equal(ShoalHer.State.LEAVE)
	assert_bool(_shoal.holds_the_horde()).is_false()


func test_she_never_tires_of_hunting() -> void:
	_add(Vector2(300, 200)).left = 9999.0
	_run(60.0)
	assert_bool(_shoal.is_hunting()).is_true()


func test_a_bite_does_not_send_her_off() -> void:
	_drop_her(Vector2.ZERO)
	_run(_shoal.def.hold_seconds + 0.1)
	assert_bool(_shoal.is_hunting()).is_true()


func test_she_comes_back_as_hurt_as_she_left_and_sooner_each_time() -> void:
	var her: ShoalHer = _add(Vector2(300, 600))
	_swarm.health[her.i] = 1234.0
	her.tier = 1
	_shoal.send_away()
	_swarm.take_away(her.i)
	assert_bool(_shoal.is_here()).is_true()
	var first: float = _shoal.back_in
	_add(Vector2(300, 600))
	assert_float(_swarm.health[_shoal.her.i]).is_equal(1234.0)
	assert_int(_shoal.her.tier).is_equal(1)
	_shoal.her.tier = 2
	_shoal.send_away()
	assert_float(_shoal.back_in).is_less(first)


func test_a_pod_set_off_brings_her_back_sooner_never_later() -> void:
	_add(Vector2(300, 600)).tier = 1
	_shoal.send_away()
	_shoal.hurry()
	assert_float(_shoal.back_in).is_equal(_shoal.def.pod_return_seconds)
	_shoal.back_in = 1.0
	_shoal.hurry()
	assert_float(_shoal.back_in).is_equal(1.0)


func test_her_death_lets_the_player_go_and_she_stays_dead() -> void:
	var her: ShoalHer = _add(Vector2(300, 600))
	her.tier = ShoalHer.PARTS - 1
	_shoal.prey.gripped = true
	_swarm.damage(her.i, 99999.0, Vector2.RIGHT)
	_shoal.on_deaths()
	assert_bool(_shoal.died).is_true()
	assert_bool(_shoal.prey.gripped).is_false()
	assert_bool(_shoal.is_here()).is_false()
