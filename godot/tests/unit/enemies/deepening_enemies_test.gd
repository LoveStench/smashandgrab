extends GdUnitTestSuite
## What the Deepenings do to the swarm (Draft 59): tougher creatures, creatures
## turned elite, and a nest's answer.

var _grid: RoomGrid
var _swarm: SwarmSim
var _types: Dictionary[String, int] = { }


func before_test() -> void:
	_grid = TestDefs.open_grid(40, 24)
	_swarm = SwarmSim.new(GameData.enemy("swarmer"), 64, _grid.size_pixels())
	_types = { "swarmer": 0 }
	_types["nest"] = _swarm.add_type(GameData.enemy("nest"))
	var elite: EnemyDef = EnemyDef.elite_of(GameData.enemy("swarmer"), GameData.raid())
	_types[elite.id] = _swarm.add_type(elite)


func _pack(at: Vector2, size: int) -> PackedInt32Array:
	var ids := PackedInt32Array()
	for k: int in size:
		ids.append(_swarm.ids[_swarm.spawn(at + Vector2(k * 20, 0), 0, false)])
	return ids


func test_health_scale_makes_every_new_creature_tougher() -> void:
	var plain: float = _swarm.health[_swarm.spawn(Vector2(200, 200), 0)]
	_swarm.health_scale = 1.15
	var i: int = _swarm.spawn(Vector2(300, 200), 0)
	assert_float(_swarm.health[i]).is_equal_approx(plain * 1.15, 0.01)
	assert_float(_swarm.full_health(i)).is_equal_approx(plain * 1.15, 0.01)


func test_become_elite_keeps_the_share_of_health() -> void:
	var i: int = _swarm.spawn(Vector2(200, 200), 0)
	_swarm.health[i] *= 0.5
	_swarm.become(i, _types["elite_swarmer"])
	assert_bool(_swarm.def_of(i).elite).is_true()
	assert_float(_swarm.health[i] / _swarm.full_health(i)).is_equal_approx(0.5, 0.01)
	assert_float(_swarm.radius_of(i)).is_equal_approx(_swarm.def_of(i).radius, 0.01)


func test_elite_brute_fits_the_largest_body_the_swarm_allows() -> void:
	var elite: EnemyDef = EnemyDef.elite_of(GameData.enemy("brute"), GameData.raid())
	assert_float(elite.radius).is_equal(24.0)


func test_nest_wrath_turns_the_nearest_pack_and_adds_nobody() -> void:
	var packs := PackSet.new()
	for at: Vector2 in [Vector2(200, 200), Vector2(900, 600)]:
		var offsets := PackedVector2Array([Vector2.ZERO, Vector2(20, 0), Vector2(40, 0)])
		packs.add(_pack(at, 3), offsets, at, at)
	var before_count: int = _swarm.count
	var from: Vector2 = NestWrath.answer(_swarm, packs, _types, Vector2(800, 600), 6)
	assert_vector(from).is_equal(Vector2(900, 600))
	assert_int(_swarm.count).is_equal(before_count)
	for i: int in _swarm.count:
		var near: bool = _swarm.positions[i].x > 600.0
		assert_bool(_swarm.def_of(i).elite).is_equal(near)
		assert_int(_swarm.awake[i]).is_equal(1 if near else 0)


func test_nest_wrath_with_no_pack_left_wakes_the_nearest_sleepers() -> void:
	for k: int in 5:
		_swarm.spawn(Vector2(100 + k * 100, 200), 0, false)
	_swarm.spawn(Vector2(120, 260), _types["nest"], false)
	NestWrath.answer(_swarm, PackSet.new(), _types, Vector2(100, 200), 2)
	assert_int(_swarm.awake_count()).is_equal(2)
	assert_int(_swarm.awake[0] + _swarm.awake[1]).is_equal(2)


func test_nest_wrath_with_nobody_asleep_does_nothing() -> void:
	var from: Vector2 = NestWrath.answer(_swarm, PackSet.new(), _types, Vector2.ZERO, 6)
	assert_vector(from).is_equal(Vector2.INF)
