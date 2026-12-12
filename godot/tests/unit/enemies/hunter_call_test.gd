extends GdUnitTestSuite
## Hunters (Draft 29): after a quiet spell the nearest off-screen sleepers
## are sent at the player.

const PLAYER := Vector2(100, 200)
## Only the player's corner is on screen.
const SCREEN := Rect2(0, 100, 200, 200)

var _grid: RoomGrid


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 14)


func _def() -> RaidDef:
	var def := RaidDef.new()
	def.hunter_quiet_seconds = 2.0
	def.hunter_check_radius = 300.0
	def.hunter_max_distance = 900.0
	def.hunters_at_zero = 2
	def.hunters_at_hundred = 6
	return def


func _swarm(overrides: Dictionary = { }) -> SwarmSim:
	var swarm := SwarmSim.new(TestDefs.enemy(overrides), 32, _grid.size_pixels())
	return swarm


func _threat(value: float = 0.0) -> ThreatMeter:
	var meter := ThreatMeter.new(RaidDef.new())
	meter.add(value)
	return meter


func _run(call: HunterCall, swarm: SwarmSim, seconds: float, threat: ThreatMeter = null) -> int:
	var meter: ThreatMeter = threat if threat != null else _threat()
	var sent: int = 0
	for i: int in roundi(seconds * 60.0):
		swarm.reindex()
		sent += call.tick(1.0 / 60.0, swarm, PLAYER, SCREEN, meter)
	return sent


func _asleep_at(swarm: SwarmSim, xs: Array) -> void:
	for x: int in xs:
		swarm.spawn(Vector2(x, 200), 0, false)


func test_hunters_wait_for_the_quiet_spell() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [400, 500, 600])
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 1.5)).is_equal(0)


func test_hunters_send_the_nearest_off_screen_group() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [700, 400, 500, 600])
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 2.5)).is_equal(2)
	assert_int(swarm.awake[1]).is_equal(1)
	assert_int(swarm.awake[2]).is_equal(1)
	assert_int(swarm.awake[0]).is_equal(0)
	assert_int(call.called_from.size()).is_equal(1)


func test_hunters_skip_sleepers_on_screen() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [150])
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 2.5)).is_equal(0)


func test_hunters_skip_sleepers_too_far() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [1100])
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 2.5)).is_equal(0)


func test_hunters_never_send_creatures_that_cannot_move() -> void:
	var swarm: SwarmSim = _swarm({ "move_speed": 0.0 })
	_asleep_at(swarm, [400])
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 2.5)).is_equal(0)


func test_hunters_wait_while_an_enemy_is_awake_nearby() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [400, 500])
	swarm.spawn(PLAYER + Vector2(0, 50), 0, true)
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 4.0)).is_equal(0)


func test_hunters_never_called_while_angered() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [400, 500])
	var threat: ThreatMeter = _threat(85.0)
	threat.lock()
	var call := HunterCall.new(_def())
	assert_int(_run(call, swarm, 4.0, threat)).is_equal(0)


func test_hunters_off_at_zero_quiet_seconds() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [400])
	var def: RaidDef = _def()
	def.hunter_quiet_seconds = 0.0
	assert_int(_run(HunterCall.new(def), swarm, 4.0)).is_equal(0)


func test_hunter_group_grows_with_threat() -> void:
	var call := HunterCall.new(_def())
	assert_int(call.group_size(0.0)).is_equal(2)
	assert_int(call.group_size(50.0)).is_equal(4)
	assert_int(call.group_size(100.0)).is_equal(6)
	assert_int(call.group_size(250.0)).is_equal(6)


func test_hunters_do_not_start_wake_chains() -> void:
	var swarm: SwarmSim = _swarm()
	swarm.chain_radius = 200.0
	_asleep_at(swarm, [400, 410, 420, 430])
	var call := HunterCall.new(_def())
	_run(call, swarm, 2.5)
	assert_int(swarm.chain_pending()).is_equal(0)
	assert_int(swarm.awake_count()).is_equal(2)


func test_hunters_come_again_after_another_quiet_spell() -> void:
	var swarm: SwarmSim = _swarm()
	_asleep_at(swarm, [1000, 1050, 1100, 1150])
	var def: RaidDef = _def()
	def.hunter_max_distance = 1200.0
	var call := HunterCall.new(def)
	assert_int(_run(call, swarm, 2.5)).is_equal(2)
	assert_int(_run(call, swarm, 2.5)).is_equal(2)


func test_hunters_never_send_a_walled_off_sleeper() -> void:
	var grid := RoomGrid.from_rows(
		PackedStringArray(
			[
				"####################",
				"#.......#..........#",
				"#.......#..........#",
				"#.......#..........#",
				"####################",
			]
		)
	)
	var swarm := SwarmSim.new(TestDefs.enemy(), 8, grid.size_pixels())
	var player: Vector2 = RoomGrid.cell_center(Vector2i(2, 2))
	swarm.spawn(RoomGrid.cell_center(Vector2i(14, 2)), 0, false)
	var field := FlowField.new(grid)
	field.build(Vector2i(2, 2))
	var call := HunterCall.new(_def())
	var sent: int = 0
	for i: int in 180:
		swarm.reindex()
		sent += call.tick(1.0 / 60.0, swarm, player, Rect2(0, 0, 100, 100), _threat(), field)
	assert_int(sent).is_equal(0)
