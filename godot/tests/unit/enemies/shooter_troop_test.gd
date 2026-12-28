extends GdUnitTestSuite
## The shooters at the end of a wave (Draft 68).

const PLAYER := Vector2(960, 640)
const TICK := 1.0 / 60.0

var _grid: RoomGrid
var _swarm: SwarmSim
var _shots: EnemyShotSim
var _troop: ShooterTroop


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	var types: Array[EnemyDef] = [GameData.enemy("spitter"), GameData.enemy("bloater")]
	_swarm = SwarmSim.new(types[0], 64, _grid.size_pixels())
	_swarm.add_type(types[1])
	_shots = EnemyShotSim.new(256)
	_troop = _troop_with("fan")


func _troop_with(kind: String) -> ShooterTroop:
	var def: PatternDef = GameData.patterns()
	for pattern: ShotPattern in def.patterns:
		pattern.weight = 1.0 if pattern.kind == kind else 0.0
	return ShooterTroop.new(def, 3)


func _arrive(type: int = 0) -> void:
	_troop.call_up(2, 40, 100)
	_play(_troop.def.after_seconds + 0.1)
	var ids := PackedInt32Array()
	for k: int in _troop.pattern.group:
		ids.append(_swarm.ids[_swarm.spawn(PLAYER + Vector2(-200, k * 30), type)])
	_swarm.reindex()
	_troop.placed(ids)


func _play(seconds: float) -> void:
	for k: int in roundi(seconds / TICK):
		_troop.tick(TICK, _swarm, _grid, PLAYER, _shots)
		_troop.marks.step(TICK, PLAYER)


func test_shooter_troop_below_rank_a_stays_away() -> void:
	assert_int(_troop.call_up(1, 40, 100)).is_equal(0)
	assert_bool(_troop.is_busy()).is_false()


func test_shooter_troop_no_room_stays_away() -> void:
	assert_int(_troop.call_up(2, 40, 2)).is_equal(0)


func test_shooter_troop_easy_hulk_only_gets_fans() -> void:
	var troop := ShooterTroop.new(GameData.patterns(), 3)
	for k: int in 40:
		assert_str(troop.roll(0).kind).is_equal("fan")


func test_shooter_troop_glows_before_it_fires() -> void:
	_arrive()
	_play(0.1)
	assert_int(_troop.phase).is_equal(ShooterTroop.Phase.TELL)
	assert_int(_troop.told.size()).is_equal(1)
	_play(_troop.pattern.tell_seconds - 0.2)
	assert_int(_shots.count).is_equal(0)
	_play(0.2)
	assert_int(_shots.count).is_equal(_troop.pattern.shots)


func test_shooter_troop_dead_before_it_fires_never_does() -> void:
	_arrive()
	for i: int in _swarm.count:
		_swarm.damage(i, 1000.0, Vector2.ZERO)
	TestDefs.run_swarm(_swarm, _grid, _field(), PLAYER, 1)
	_play(8.0)
	assert_int(_shots.count).is_equal(0)
	assert_bool(_troop.is_busy()).is_false()


func test_shooter_troop_ends_and_can_be_called_again() -> void:
	_arrive()
	_play(12.0)
	assert_bool(_troop.is_busy()).is_false()
	assert_int(_troop.ids.size()).is_equal(0)
	assert_int(_troop.call_up(2, 40, 100)).is_greater(0)


func test_shooter_troop_ring_bursts_on_death() -> void:
	_troop = _troop_with("ring")
	_arrive(1)
	_swarm.damage(0, 1000.0, Vector2.ZERO)
	TestDefs.run_swarm(_swarm, _grid, _field(), PLAYER, 1)
	_troop.on_deaths(_swarm, _shots)
	assert_int(_shots.count).is_equal(_troop.def.pattern("death_ring").shots)
	assert_int(_troop.rings.size()).is_equal(1)


func test_shooter_troop_mark_fires_no_bullets() -> void:
	_troop = _troop_with("mark")
	_arrive()
	_play(1.0)
	assert_int(_troop.marks.marked.size()).is_greater(0)
	assert_int(_shots.count).is_equal(0)


func test_shooter_troop_stop_lets_them_go() -> void:
	_arrive()
	_troop.stop()
	assert_bool(_troop.is_busy()).is_false()
	assert_int(_troop.ids.size()).is_equal(0)


func _field() -> FlowField:
	var field := FlowField.new(_grid, false, Vector2i(60, 40))
	field.build(RoomGrid.world_to_cell(PLAYER))
	return field
