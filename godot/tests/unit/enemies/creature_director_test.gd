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
			{ "id": "howler", "behaviour": "howl", "scream_charge": 0.5, "scream_radius": 400.0 }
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
		_director.think(TICK, player, 9.0, false, shots, VIEW)


func test_director_howler_scream_calls_a_wave_and_adds_no_threat() -> void:
	_swarm.spawn(Vector2(200, 200), _type_of["howler"])
	_think(31)
	assert_int(_director.waves_called).is_equal(1)
	assert_float(_threat.value).is_equal(20.0)
	assert_int(_swarm.count).is_equal(1)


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
	assert_int(_director.waves_called).is_equal(1)
