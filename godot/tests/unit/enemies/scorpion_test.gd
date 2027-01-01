extends GdUnitTestSuite
## The Scorpion (Stage 16): the ground each attack covers, what it does to you and to
## the swarm, the pieces coming off by side, and its three hunts.

const TICK := 1.0 / 60.0
const KIND := ScorpionAttack.Kind

var _grid: RoomGrid
var _fields: FieldPair
var _swarm: SwarmSim
var _scorpion: Scorpion
var _type: int = 0


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_swarm = SwarmSim.new(GameData.enemy("swarmer"), 64, _grid.size_pixels())
	_type = _swarm.add_type(GameData.enemy("scorpion"))
	_fields = FieldPair.new(_grid, GameData.raid().field_box())
	_scorpion = Scorpion.new(GameData.scorpion(), _swarm, _grid, _fields.ground, 5)
	_swarm.guard = _scorpion.through
	_scorpion.prey.at = Vector2(900, 600)
	_fields.build_now(RoomGrid.world_to_cell(_scorpion.prey.at))


## Here, past its entrance, and facing right.
func _add(at: Vector2, tier: int = 0) -> ScorpionBody:
	_scorpion.join(_swarm.spawn(at, _type, true))
	_swarm.reindex()
	var body: ScorpionBody = _scorpion.body
	body._charge_next = false
	body.facing = 0.0
	body.tier = tier
	body._enter(ScorpionBody.State.STALK, 99.0)
	_swarm.facings[body.i] = 0.0
	_scorpion.clear_events()
	return body


func _attack(kind: ScorpionAttack.Kind, reach: float, half: float) -> ScorpionAttack:
	var made := ScorpionAttack.new()
	made.kind = kind
	made.from = _scorpion.prey.at - Vector2(60, 0)
	made.reach = reach
	made.half = half
	made.spot = _scorpion.prey.at
	return made


## Hits it from one side, as a shot travelling down (its left) or up (its right).
func _soak(body: ScorpionBody, amount: float, way: Vector2) -> float:
	var most: float = _swarm.def_of(body.i).max_health
	return body.soak(_scorpion.def, _swarm.health[body.i], most, amount, false, way)


func test_arc_touches_in_front_and_not_behind() -> void:
	var arc: ScorpionAttack = _attack(KIND.SWEEP, 100.0, 1.0)
	assert_bool(arc.touches(arc.from + Vector2(80, 0), 9.0)).is_true()
	assert_bool(arc.touches(arc.from - Vector2(80, 0), 9.0)).is_false()
	assert_bool(arc.touches(arc.from + Vector2(120, 0), 9.0)).is_false()


func test_line_touches_along_it_and_not_beside_it() -> void:
	var line: ScorpionAttack = _attack(KIND.STAB, 100.0, 11.0)
	assert_bool(line.touches(line.from + Vector2(90, 0), 9.0)).is_true()
	assert_bool(line.touches(line.from + Vector2(50, 30), 9.0)).is_false()


func test_outline_full_shape_is_all_inside_the_hit() -> void:
	for kind: ScorpionAttack.Kind in [KIND.SWEEP, KIND.CUT, KIND.STAB, KIND.THROW, KIND.RAM]:
		var attack: ScorpionAttack = _attack(kind, 90.0, 1.0)
		for point: Vector2 in attack.outline():
			assert_bool(attack.touches(point, 0.1)).is_true()


func test_land_on_the_player_hurts_and_throws() -> void:
	_add(_scorpion.prey.at - Vector2(60, 0))
	assert_bool(_scorpion.land(_attack(KIND.SWEEP, 100.0, 1.0), 22.0, 600.0)).is_true()
	assert_float(_scorpion.prey.pain).is_equal_approx(22.0, 0.01)
	assert_bool(_scorpion.prey.thrown).is_true()


func test_land_on_a_dashing_player_misses() -> void:
	_add(_scorpion.prey.at - Vector2(60, 0))
	_scorpion.prey.dashing = true
	assert_bool(_scorpion.land(_attack(KIND.STAB, 100.0, 11.0), 30.0, 0.0)).is_false()
	assert_float(_scorpion.prey.pain).is_equal(0.0)


func test_near_dodge_with_no_dash_left_gives_it_back() -> void:
	_add(_scorpion.prey.at - Vector2(60, 0))
	_scorpion.prey.dashing = true
	_scorpion.prey.spent = true
	_scorpion.land(_attack(KIND.STAB, 100.0, 11.0), 30.0, 0.0)
	assert_bool(_scorpion.prey.dash_back).is_true()


func test_land_on_the_swarm_kills_it_as_the_stalkers_own() -> void:
	_add(_scorpion.prey.at - Vector2(60, 0))
	_swarm.spawn(_scorpion.prey.at - Vector2(20, 0), 0, true)
	_scorpion.land(_attack(KIND.SWEEP, 100.0, 1.0), 22.0, 0.0)
	assert_int(_swarm.deaths.size()).is_equal(1)
	assert_int(_swarm.death_sources[0]).is_equal(SwarmSim.BY_THE_STALKER)
	assert_int(_swarm.hit_source).is_equal(0)
	assert_int(_scorpion.flung.size()).is_equal(1)


func test_shots_from_its_right_break_the_club() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600))
	_soak(body, 99999.0, Vector2.UP)
	_scorpion.step(TICK)
	assert_array(body.has).contains_exactly([false, true])
	assert_int(body.tier).is_equal(1)
	assert_int(_scorpion.lost.size()).is_equal(1)


func test_shots_from_its_left_break_the_glands() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600))
	_soak(body, 99999.0, Vector2.DOWN)
	_scorpion.step(TICK)
	assert_array(body.has).contains_exactly([true, false])


func test_a_broken_piece_never_costs_more_than_that_hunts_health() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600))
	var most: float = _swarm.def_of(body.i).max_health
	assert_float(_soak(body, 99999.0, Vector2.UP)).is_equal_approx(most / 3.0, 0.1)
	assert_float(_soak(body, 99999.0, Vector2.UP)).is_equal(0.0)


func test_hide_stops_some_and_open_lets_more_through() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600))
	assert_float(_soak(body, 10.0, Vector2.UP)).is_less(10.0)
	body.is_open = true
	assert_float(_soak(body, 10.0, Vector2.UP)).is_greater(10.0)


func test_third_hunt_hits_can_kill() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600), 2)
	body.has.fill(false)
	assert_float(_soak(body, 99999.0, Vector2.UP)).is_greater(9000.0)


func test_choices_follow_the_pieces_it_has() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600))
	assert_array(body.choices(_scorpion, 60.0)).contains_exactly([KIND.SWEEP, KIND.STAB])
	assert_array(body.choices(_scorpion, 250.0)).contains_exactly([KIND.RAM, KIND.SPRAY])
	body.has.fill(false)
	body.tier = 2
	assert_array(body.choices(_scorpion, 60.0)).contains_exactly([KIND.CUT, KIND.STAB])
	assert_array(body.choices(_scorpion, 250.0)).contains_exactly([KIND.RAM])


func test_second_hunt_throws_only_with_something_to_throw() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600), 1)
	assert_array(body.choices(_scorpion, 250.0)).not_contains([KIND.THROW])
	_swarm.spawn(Vector2(650, 600), 0, true)
	assert_array(body.choices(_scorpion, 250.0)).contains([KIND.THROW])


func test_warnings_are_never_shorter_than_is_fair() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600), 2)
	for kind: int in KIND.values():
		body._warn(_scorpion, kind, 0.1)
		assert_float(body.left).is_greater_equal(ScorpionBody.LEAST_WARNING)


func test_locked_warning_stops_following() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600))
	body._warn(_scorpion, KIND.STAB, 1.0)
	body.left = ScorpionBody.LOCK * 0.9
	var way: Vector2 = body.attack.way
	_scorpion.prey.at = Vector2(600, 900)
	_scorpion.step(TICK)
	assert_bool(body.locked).is_true()
	assert_vector(body.attack.way).is_equal(way)


func test_send_away_keeps_its_health_for_the_return() -> void:
	var body: ScorpionBody = _add(Vector2(600, 600), 1)
	_swarm.health[body.i] = 4321.0
	_scorpion.send_away()
	assert_bool(_scorpion.is_hunting()).is_false()
	assert_float(_scorpion.back_in).is_equal_approx(_scorpion.def.return_seconds, 0.01)
	_scorpion.join(_swarm.spawn(Vector2(700, 600), _type, true))
	assert_float(_swarm.health[_scorpion.body.i]).is_equal_approx(4321.0, 0.1)


func test_horde_thins_only_while_it_hunts() -> void:
	assert_float(_scorpion.horde_share()).is_equal(1.0)
	_add(Vector2(600, 600))
	assert_float(_scorpion.horde_share()).is_equal_approx(_scorpion.def.horde_share, 0.001)
