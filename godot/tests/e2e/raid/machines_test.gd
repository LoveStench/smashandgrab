extends GdUnitTestSuite
## The hulk's machines in the raid (Draft 86).

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ROWS: Array[String] = [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#.....P............#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]

var _cues: Array[StringName] = []
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _start(id: String, box: Rect2i) -> MachineRun:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(ROWS)
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	_level.machine_override = [MachineSite.make(id, box)]
	scene_runner(_level)
	await _ticks(2)
	return _level.machines.machines[0]


## Moves its beat to `before` seconds short of turning on.
func _skip_to(run: MachineRun, before: float) -> void:
	_level.machines.seconds = run.clock.period - run.clock.on - before


func _drops() -> int:
	return _level.loot.ground.count + _level.loot.ground.grains.count + _level.loot.haul.bits


func test_machine_every_cue_fires() -> void:
	var boxes: Dictionary[String, Rect2i] = {
		MachineDef.HAULER: Rect2i(1, 6, 18, 2),
		MachineDef.FIRE_PIPE: Rect2i(8, 2, 4, 1),
		MachineDef.ARC_COIL: Rect2i(14, 2, 2, 2),
		MachineDef.MAW: Rect2i(12, 5, 3, 3),
	}
	for id: String in boxes:
		var run: MachineRun = await _start(id, boxes[id])
		_skip_to(run, run.clock.tell + 0.05)
		await _ticks(10)
		assert_array(_cues).contains([RaidMachines.CUES[id][0]])
		_skip_to(run, 0.05)
		await _ticks(10)
		assert_array(_cues).contains([RaidMachines.CUES[id][1]])


func test_hauler_costs_you_forty_and_leaves_you_beside_the_rail() -> void:
	var run: MachineRun = await _start(MachineDef.HAULER, Rect2i(1, 6, 18, 2))
	var before: float = _level.player.state.health
	_level.player.position = Vector2(8.0, 7.2) * RoomGrid.TILE
	_skip_to(run, 0.05)
	await _ticks(90)
	assert_float(before - _level.player.state.health).is_equal_approx(run.def.player_damage, 0.1)
	assert_bool(run.area.has_point(_level.player.position)).is_false()
	assert_bool(_level.grid.is_solid_at(_level.player.position)).is_false()


func test_hauler_kills_a_crowd_that_pays_loot_and_threat() -> void:
	var run: MachineRun = await _start(MachineDef.HAULER, Rect2i(1, 6, 18, 2))
	_level.invulnerable = true
	for k: int in 40: # Asleep, so they stay on the rail.
		_level.spawn_enemy(Vector2(60 + k * 13, run.middle.y), "swarmer", false)
	# A brute always drops bits; a swarmer only now and then.
	var brute: int = _level.spawn_enemy(Vector2(300, run.middle.y), "brute", false)
	_level.swarm.health[brute] = 1.0
	_level.player.position = Vector2(40, 60)
	var threat: float = _level.run.threat.value
	_skip_to(run, 0.02)
	await _ticks(120)
	assert_int(_level.machines.kills).is_greater(5)
	assert_int(_level.run.kills).is_greater_equal(_level.machines.kills)
	assert_float(_level.run.threat.value).is_greater(threat)
	assert_int(_drops()).is_greater(0)


func test_maw_swallows_with_no_blood() -> void:
	var run: MachineRun = await _start(MachineDef.MAW, Rect2i(12, 5, 3, 3))
	_level.invulnerable = true
	_level.spawn_enemy(run.middle)
	_skip_to(run, 0.02)
	await _ticks(20)
	assert_int(_level.machines.kills).is_equal(1)
	assert_int(_level.gore.stains_written).is_equal(0)
	assert_int(_level.gore.gib_count).is_equal(0)


func test_coil_cannot_be_walked_through() -> void:
	var run: MachineRun = await _start(MachineDef.ARC_COIL, Rect2i(10, 4, 2, 2))
	_level.invulnerable = true
	_level.player.position = run.middle - Vector2(60, 0)
	Input.action_press("move_right")
	await _ticks(60)
	Input.action_release("move_right")
	assert_float(_level.player.position.x).is_less(run.area.position.x)


func test_death_by_a_machine_has_its_own_line_and_is_logged() -> void:
	var run: MachineRun = await _start(MachineDef.MAW, Rect2i(12, 5, 3, 3))
	_level.player.state.health = 5.0
	_level.player.position = run.middle
	_skip_to(run, 0.02)
	await _ticks(30)
	assert_str(_level.run.cause).is_equal(MachineDef.MAW)
	assert_str(RunSummary.text(_level.run)).contains("CHEWED UP")
	var row: Dictionary = _level.log_row_now()
	assert_str(row["machines"]).is_equal("maw:1")
	assert_int(row["machine_kills"]).is_equal(0)
	assert_int(row["machine_damage"]).is_greater(0)
	for column: String in ["machines", "machine_kills", "machine_damage"]:
		assert_array(RunLog.COLUMNS).contains([column])
