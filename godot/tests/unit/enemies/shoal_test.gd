extends GdUnitTestSuite
## Her and the Shoal (Stage 16): the pounce, the grab and both ways out of it,
## what her hide and a Tug's shell stop, and the pack's holds and throws.

const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _fields: FieldPair
var _swarm: SwarmSim
var _shoal: Shoal
var _types: Dictionary[String, int] = { }


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_swarm = SwarmSim.new(GameData.enemy("swarmer"), 64, _grid.size_pixels())
	for id: String in ["her", "tug", "gaffer", "netter", "lantern"]:
		_types[id] = _swarm.add_type(GameData.enemy(id))
	_fields = FieldPair.new(_grid, GameData.raid().field_box())
	_shoal = Shoal.new(GameData.shoal(), _swarm, _grid, _fields.ground, 5)
	_swarm.guard = _shoal.through
	_shoal.prey.at = Vector2(900, 600)
	_fields.build_now(RoomGrid.world_to_cell(_shoal.prey.at))


func _add(kind: String, at: Vector2) -> ShoalBody:
	var i: int = _swarm.spawn(at, _types[kind], true)
	_shoal.join(i, kind)
	return _shoal.her.body if kind == "her" else _shoal.pack.bodies.back()


func _run(seconds: float) -> void:
	for k: int in roundi(seconds / TICK):
		_shoal.step(TICK)
		_swarm.step(TICK, _grid, _fields.ground, _shoal.prey.at, 9.0)
		_shoal.on_deaths()
		_swarm.clear_deaths()


## Puts her in the air, about to come down `off` the player.
func _drop_her(off: Vector2) -> void:
	_add("her", _shoal.prey.at + Vector2(-200, 0))
	_shoal.her.target = _shoal.prey.at + off
	_shoal.her.state = ShoalHer.State.LEAP
	_shoal.her.left = TICK * 0.5
	_shoal.step(TICK)


func test_she_walks_to_the_player_and_pounces() -> void:
	_add("her", Vector2(300, 600))
	_run(12.0)
	assert_array(_shoal.cues).contains([&"her_crouch", &"her_leap", &"her_land"])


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


func test_her_hide_stops_most_of_a_shot_and_her_mouth_does_not() -> void:
	var body: ShoalBody = _add("her", Vector2(300, 600))
	var full: float = _swarm.health[body.i]
	_swarm.damage(body.i, 100.0, Vector2.RIGHT)
	assert_float(full - _swarm.health[body.i]).is_equal_approx(100.0 * _shoal.def.hide_scale, 0.1)
	_shoal.her.state = ShoalHer.State.OPEN
	full = _swarm.health[body.i]
	_swarm.damage(body.i, 100.0, Vector2.RIGHT)
	assert_float(full - _swarm.health[body.i]).is_equal_approx(100.0 * _shoal.def.open_scale, 0.1)


func test_no_hit_takes_more_than_a_third_of_her_at_once() -> void:
	var body: ShoalBody = _add("her", Vector2(300, 600))
	var most: float = _swarm.def_of(body.i).max_health
	_swarm.damage(body.i, 99999.0, Vector2.RIGHT)
	assert_float(_swarm.health[body.i]).is_equal_approx(most * 2.0 / 3.0, 0.1)
	_shoal.step(TICK)
	assert_int(_shoal.her.tier).is_equal(1)
	assert_int(_shoal.her.state).is_equal(ShoalHer.State.SHRIEK)


func test_a_tug_shell_stops_shots_from_in_front_only() -> void:
	_add("her", Vector2(300, 600))
	var tug: ShoalBody = _add("tug", Vector2(800, 600))
	_swarm.facings[tug.i] = 0.0
	_swarm.damage(tug.i, 10.0, Vector2.LEFT)
	assert_float(_swarm.health[tug.i]).is_equal_approx(110.0 - 10.0 * _shoal.def.shell_scale, 0.01)
	_swarm.health[tug.i] = 110.0
	_swarm.damage(tug.i, 10.0, Vector2.RIGHT)
	assert_float(_swarm.health[tug.i]).is_equal_approx(100.0, 0.01)


func test_a_tug_thrown_into_her_as_she_crouches_goes_down_her_throat() -> void:
	_add("her", _shoal.prey.at + Vector2(120, 0))
	_add("tug", _shoal.prey.at + Vector2(25, 0))
	_shoal.her.state = ShoalHer.State.CROUCH
	_shoal.her.full = 2.0
	_shoal.her.left = 1.2
	_shoal.step(TICK)
	_shoal.slashed(Vector2.RIGHT, 1.0)
	_run(0.4)
	assert_array(_shoal.cues).contains([&"her_fed"])
	assert_int(_shoal.her.state).is_equal(ShoalHer.State.OPEN)
	assert_array(_shoal.pack.bodies).is_empty()


func test_a_dash_breaks_a_gaffers_line() -> void:
	_add("her", Vector2(300, 600))
	var gaffer: ShoalBody = _add("gaffer", _shoal.prey.at + Vector2(100, 0))
	gaffer.set_to(ShoalBody.State.HOOK, 2.0)
	_shoal.pack.hook = gaffer
	_shoal.step(TICK)
	assert_float(_shoal.prey.drag).is_less(1.0)
	_shoal.prey.dashing = true
	_shoal.step(TICK)
	assert_object(_shoal.pack.hook).is_null()
	assert_float(gaffer.daze).is_greater(0.0)


func test_a_dead_lantern_blinds_its_friends() -> void:
	_add("her", Vector2(300, 600))
	var tug: ShoalBody = _add("tug", Vector2(800, 600))
	var lantern: ShoalBody = _add("lantern", Vector2(840, 600))
	_swarm.damage(lantern.i, 99.0, Vector2.RIGHT)
	_run(TICK)
	assert_bool(tug.blind).is_true()


func test_her_death_scatters_the_pack_and_lets_the_player_go() -> void:
	var body: ShoalBody = _add("her", Vector2(300, 600))
	_add("tug", Vector2(800, 600))
	_shoal.her.tier = 2
	_shoal.prey.gripped = true
	_swarm.damage(body.i, 99999.0, Vector2.RIGHT)
	_run(TICK)
	assert_object(_shoal.her).is_null()
	assert_bool(_shoal.prey.gripped).is_false()
	assert_bool(_shoal.holds_the_horde()).is_true()
	assert_float(_shoal.scatter).is_greater(0.0)


func test_the_pack_asks_for_the_kind_it_misses_most() -> void:
	assert_str(_shoal.pack.wanted(0)).is_empty()
	assert_str(_shoal.pack.wanted(12)).is_equal("tug")
	_add("tug", Vector2(800, 600))
	assert_str(_shoal.pack.wanted(12)).is_equal("netter")
	assert_str(_shoal.pack.wanted(1)).is_empty()


func test_a_pounce_crosses_a_gap_but_not_a_wall() -> void:
	_grid.set_gap(Vector2i(20, 10), true)
	assert_bool(_shoal.ground.lane(Vector2(560, 336), Vector2(760, 336))).is_true()
	_grid.set_solid(Vector2i(20, 10), true)
	assert_bool(_shoal.ground.lane(Vector2(560, 336), Vector2(760, 336))).is_false()
