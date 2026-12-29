extends GdUnitTestSuite
## The captain of a rank S wave (Draft 87).

var _swarm: SwarmSim
var _captain: Captain


func before_test() -> void:
	_swarm = SwarmSim.new(TestDefs.enemy(), 20, Vector2(640, 640))
	_captain = Captain.new()
	for k: int in 3:
		_swarm.spawn(Vector2(100 + k * 60, 100))
	_captain.placed(_swarm, 1)


## One tick in which everyone at no health dies.
func _tick() -> void:
	var grid: RoomGrid = TestDefs.open_grid(20, 20)
	var field := FlowField.new(grid, false, Vector2i(20, 20))
	field.build(Vector2i(18, 18))
	_swarm.reindex()
	_swarm.step(1.0 / 60.0, grid, field, Vector2(600, 600), 8.0, null)


func test_captain_def_is_bigger_and_still_counts_as_its_kind() -> void:
	var brute: EnemyDef = GameData.enemy("brute")
	var def: EnemyDef = Captain.def_of(brute, 800.0, 1.5)
	assert_float(def.max_health).is_equal(800.0)
	assert_float(def.draw_scale).is_equal(1.5)
	assert_float(def.radius).is_less_equal(EnemyDef.SCHEMA["radius"]["max"])
	assert_str(def.kill_id()).is_equal("brute")


func test_captain_is_followed_when_its_index_moves() -> void:
	_swarm.damage(0, 9999.0)
	_tick()
	_captain.follow(_swarm)
	assert_bool(_captain.is_alive()).is_true()
	assert_float(_captain.at.distance_to(Vector2(160, 100))).is_less(20.0)


func test_captain_killed_says_where_and_counts() -> void:
	_swarm.damage(1, 9999.0)
	_tick()
	assert_float(_captain.fell(_swarm).distance_to(Vector2(160, 100))).is_less(20.0)
	assert_int(_captain.kills).is_equal(1)
	assert_bool(_captain.is_alive()).is_false()


func test_captain_other_deaths_pay_nothing() -> void:
	_swarm.damage(2, 9999.0)
	_tick()
	assert_bool(_captain.fell(_swarm) == Vector2.INF).is_true()
	assert_bool(_captain.is_alive()).is_true()


func test_captain_that_bursts_on_the_player_pays_nothing() -> void:
	_swarm.damage(1, 9999.0)
	_tick()
	_swarm.own_bursts.append(_captain.id)
	assert_bool(_captain.fell(_swarm) == Vector2.INF).is_true()
	assert_int(_captain.kills).is_equal(0)
	assert_bool(_captain.is_alive()).is_false()


func test_captain_every_difficulty_names_a_creature_it_holds() -> void:
	for def: DifficultyDef in GameData.level_content().difficulties:
		assert_bool(def.sleeper_kinds.is_empty() or def.sleeper_kinds.has(def.captain)).is_true()


func test_captain_crown_stays_on_the_screen() -> void:
	for turn: int in 16:
		var spot: Vector2 = CaptainView.edge_spot(Vector2.from_angle(TAU * turn / 16) * 2000.0)
		assert_bool(CaptainView.EDGE.grow(1.0).has_point(spot)).is_true()
