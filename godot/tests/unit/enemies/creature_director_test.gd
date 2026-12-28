extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const VIEW := Rect2(0, 0, 960, 540)

var _grid: RoomGrid
var _swarm: SwarmSim
var _director: CreatureDirector
var _threat: ThreatMeter
var _cues: Array[StringName] = []
var _type_of: Dictionary[String, int] = { }


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_swarm = SwarmSim.new(TestDefs.enemy(), 32, _grid.size_pixels())
	_type_of = { "test_enemy": 0 }
	_type_of["howler"] = _swarm.add_type(
		TestDefs.enemy(
			{
				"id": "howler",
				"behaviour": "howl",
				"scream_charge": 0.5,
				"scream_threat": 4.0,
				"scream_radius": 400.0,
			}
		)
	)
	_type_of["nest"] = _swarm.add_type(
		TestDefs.enemy(
			{
				"id": "nest",
				"behaviour": "nest",
				"nest_spawn": "test_enemy",
				"nest_spawn_interval": 1.0,
				"nest_spawn_budget": 4,
				"move_speed": 0.0,
			}
		)
	)
	_type_of["bloater"] = _swarm.add_type(
		TestDefs.enemy(
			{
				"id": "bloater",
				"behaviour": "burst",
				"burst_radius": 60.0,
				"burst_damage": 30.0,
				"burst_enemy_damage": 50.0,
			}
		)
	)
	var raid := RaidDef.new()
	raid.agro_radius = 100.0
	raid.pack_alert_radius = 400.0
	_director = CreatureDirector.new(_swarm, _grid, raid, _type_of, 3)
	_threat = ThreatMeter.new(RaidDef.new())
	_threat.add(20.0)
	_cues.clear()
	CueBus.cue.connect(_record)


func after_test() -> void:
	CueBus.cue.disconnect(_record)


func _record(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _think(ticks: int, player: Vector2 = Vector2(1500, 1000)) -> void:
	var shots := EnemyShotSim.new(8)
	for k: int in ticks:
		_director.think(TICK, player, 9.0, false, shots, VIEW, _threat)


func test_director_howler_scream_adds_threat() -> void:
	_swarm.spawn(Vector2(200, 200), _type_of["howler"])
	_think(31)
	assert_float(_threat.value).is_equal(24.0)


func test_director_howler_scream_wakes_nest_in_radius() -> void:
	_swarm.spawn(Vector2(200, 200), _type_of["howler"])
	_swarm.spawn(Vector2(500, 200), _type_of["nest"], false)
	_swarm.spawn(Vector2(900, 200), _type_of["nest"], false)
	_think(31)
	assert_int(_swarm.awake[1]).is_equal(1)
	assert_int(_swarm.awake[2]).is_equal(0)


func test_director_alerted_pack_wakes_nest_in_radius() -> void:
	var a: int = _swarm.spawn(Vector2(200, 200), 0, false)
	_swarm.spawn(Vector2(500, 200), _type_of["nest"], false)
	_director.packs.add(
		PackedInt32Array([_swarm.ids[a]]),
		PackedVector2Array([Vector2.ZERO]),
		Vector2(200, 200),
		Vector2(400, 200),
	)
	_swarm.damage(0, 1.0)
	_director.before_swarm(TICK, Vector2(1500, 1000), _threat)
	assert_int(_swarm.awake[1]).is_equal(1)


func test_director_bloater_death_bursts_and_hurts_player() -> void:
	_swarm.deaths.append(Vector2(200, 200))
	_swarm.death_types.append(_type_of["bloater"])
	assert_float(_director.on_deaths(Vector2(230, 200), 9.0)).is_equal(30.0)
	assert_int(_director.bursts.size()).is_equal(1)


func test_director_plain_death_has_no_blast() -> void:
	_swarm.deaths.append(Vector2(200, 200))
	_swarm.death_types.append(0)
	assert_float(_director.on_deaths(Vector2(210, 200), 9.0)).is_equal(0.0)
	assert_int(_director.bursts.size()).is_equal(0)


func test_director_nest_death_is_recorded() -> void:
	_swarm.deaths.append(Vector2(200, 200))
	_swarm.death_types.append(_type_of["nest"])
	_director.on_deaths(Vector2(900, 900), 9.0)
	assert_int(_director.nests_destroyed.size()).is_equal(1)


func test_director_emit_cues_plays_and_clears_events() -> void:
	_director.bursts.append(Vector2(1, 1))
	_director.nests_destroyed.append(Vector2(1, 1))
	_director.howler.screams.append(Vector2(1, 1))
	_director.lasso.grabs.append(Vector2(1, 1))
	_director.packs.alerts.append(Vector2(1, 1))
	_director.emit_cues(TICK, VIEW)
	assert_array(_cues).contains(
		[&"bloater_burst", &"nest_destroyed", &"howler_scream", &"lasso_grab", &"pack_alert"]
	)
	assert_int(_director.bursts.size()).is_equal(0)
	assert_int(_director.packs.alerts.size()).is_equal(0)


func test_director_nest_in_player_range_spawns() -> void:
	_swarm.spawn(Vector2(200, 200), _type_of["nest"], false)
	for k: int in 40:
		_director.before_swarm(TICK, Vector2(250, 200), _threat)
	assert_int(_swarm.count).is_equal(2)


func test_director_scream_counts_once_when_events_pile_up() -> void:
	_swarm.spawn(Vector2(200, 200), _type_of["howler"])
	_think(31)
	_think(5)
	assert_float(_threat.value).is_equal(24.0)


func _summoner() -> int:
	return _swarm.add_type(
		TestDefs.enemy(
			{
				"id": "summoner",
				"behaviour": "howl",
				"scream_charge": 0.5,
				"scream_threat": 3.0,
				"scream_radius": 400.0,
				"scream_summon": "test_enemy",
				"scream_summon_count": 6,
			}
		)
	)


func test_director_scream_summons_awake_creatures() -> void:
	_type_of["summoner"] = _summoner()
	_swarm.spawn(Vector2(480, 270), _type_of["summoner"])
	_think(31)
	assert_int(_swarm.count).is_equal(7)
	for i: int in range(1, _swarm.count):
		assert_int(_swarm.types[i]).is_equal(_type_of["test_enemy"])
		assert_int(_swarm.awake[i]).is_equal(1)


func test_director_scream_summons_on_floor_only() -> void:
	_type_of["summoner"] = _summoner()
	_swarm.spawn(Vector2(480, 270), _type_of["summoner"])
	_think(31)
	for i: int in range(1, _swarm.count):
		assert_bool(_grid.blocks(RoomGrid.world_to_cell(_swarm.positions[i]), true)).is_false()


func test_director_scream_near_the_awake_cap_summons_only_what_fits() -> void:
	_type_of["summoner"] = _summoner()
	_swarm.spawn(Vector2(480, 270), _type_of["summoner"])
	_director.awake_cap = _swarm.awake_count() + 5
	_director.coming = 3
	_think(35)
	assert_int(_swarm.awake_count() + _director.coming).is_equal(_director.awake_cap)


func test_director_scream_at_the_awake_cap_adds_threat_but_summons_nothing() -> void:
	_type_of["summoner"] = _summoner()
	_swarm.spawn(Vector2(480, 270), _type_of["summoner"])
	_director.awake_cap = _swarm.awake_count()
	var before: int = _swarm.count
	var threat: float = _threat.value
	_think(35)
	assert_int(_swarm.count).is_equal(before)
	assert_float(_threat.value).is_greater(threat)


func test_director_scream_without_summon_spawns_nothing() -> void:
	_swarm.spawn(Vector2(200, 200), _type_of["howler"])
	_think(31)
	assert_int(_swarm.count).is_equal(1)


func test_director_scream_summon_plays_pack_alert_cue() -> void:
	_type_of["summoner"] = _summoner()
	_swarm.spawn(Vector2(480, 270), _type_of["summoner"])
	_think(31)
	_director.emit_cues(TICK, VIEW)
	assert_array(_cues).contains([&"pack_alert"])
	assert_int(_director.summons.size()).is_equal(0)


func test_howler_summon_spots_prefer_off_view() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots: PackedVector2Array = HowlerBehaviour.summon_spots(
		_grid,
		Vector2(480, 270),
		6,
		Rect2(320, 160, 320, 220),
		rng,
	)
	assert_int(spots.size()).is_equal(6)
	for spot: Vector2 in spots:
		assert_bool(Rect2(320, 160, 320, 220).has_point(spot)).is_false()


func test_howler_summon_spots_fall_back_near_when_far_ring_walled() -> void:
	var grid: RoomGrid = TestDefs.open_grid(12, 12)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var spots: PackedVector2Array = HowlerBehaviour.summon_spots(
		grid,
		RoomGrid.cell_center(Vector2i(6, 6)),
		4,
		Rect2(),
		rng,
	)
	assert_int(spots.size()).is_equal(4)
	for spot: Vector2 in spots:
		assert_float(spot.distance_to(RoomGrid.cell_center(Vector2i(6, 6)))).is_less_equal(
			6.0 * RoomGrid.TILE
		)


func test_howler_summon_spots_zero_amount_is_empty() -> void:
	var rng := RandomNumberGenerator.new()
	assert_int(HowlerBehaviour.summon_spots(_grid, Vector2(480, 270), 0, VIEW, rng).size()).is_equal(
		0
	)


func test_howler_summon_spots_same_seed_same_spots() -> void:
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 9
	b.seed = 9
	assert_array(HowlerBehaviour.summon_spots(_grid, Vector2(480, 270), 6, VIEW, a)).is_equal(
		HowlerBehaviour.summon_spots(_grid, Vector2(480, 270), 6, VIEW, b)
	)
