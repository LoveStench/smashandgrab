extends GdUnitTestSuite
## Raid buff drops (Draft 50: the bullet hell is cut, so buffs come from the
## raid): a destroyed nest drops a power-up that flies to you and is taken,
## an elite can drop one, the swarm never does; a taken buff changes its
## stat at once, shows on the HUD and plays its cue.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
## Where kills happen: 17 cells from the player.
const KILL_CELL := Vector2i(20, 4)
## Long enough for a power-up to hang, then cross the arena to the player.
const FLY_TICKS := 180

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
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


## A 30x9 open arena, the player at (3,4); `elites` gives the swarm elites.
func _start(elites: bool = false) -> void:
	var rows: Array[String] = []
	for y: int in 9:
		var row: String = ""
		for x: int in 30:
			if x == 0 or y == 0 or x == 29 or y == 8:
				row += "#"
			elif Vector2i(x, y) == Vector2i(3, 4):
				row += "P"
			else:
				row += "."
		rows.append(row)
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(rows)
	_level.place_sleepers = false
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	if elites:
		var difficulty := DifficultyDef.new()
		difficulty.elite_share = 0.15
		_level.difficulty_override = difficulty
	_runner = scene_runner(_level)
	await _ticks(2)


func _kill_spot() -> Vector2:
	return (Vector2(KILL_CELL) + Vector2(0.5, 0.5)) * RoomGrid.TILE


func _kill(creature: String) -> void:
	var i: int = _level.spawn_enemy(_kill_spot(), creature, false)
	_level.swarm.damage(i, 99999.0, Vector2.RIGHT)
	await _ticks(2)


func test_buff_drops_raid_starts_with_no_buffs() -> void:
	await _start()
	assert_bool(_level.buffs.is_empty()).is_true()
	assert_str(_level.hud().buffs_text()).is_empty()


func test_buff_drops_nest_drops_a_power_up_with_its_cue() -> void:
	await _start()
	await _kill("nest")
	assert_int(_level.buff_pickups.pickups.count()).is_equal(1)
	assert_array(_cues).contains([&"power_up_drop"])


func test_buff_drops_nest_power_up_flies_to_you_and_is_taken() -> void:
	await _start()
	await _kill("nest")
	await _ticks(FLY_TICKS)
	assert_int(_level.buff_pickups.pickups.count()).is_equal(0)
	assert_int(_level.buffs.stack_count()).is_equal(1)
	assert_array(_cues).contains([&"power_up"])
	assert_str(_level.hud().buffs_text()).starts_with("BUFFS  ")


func test_buff_drops_switched_off_nest_drops_nothing() -> void:
	await _start()
	_level.buff_pickups.dropping = false
	await _kill("nest")
	assert_int(_level.buff_pickups.pickups.count()).is_equal(0)
	assert_array(_cues).not_contains([&"power_up_drop"])


func test_buff_drops_swarm_kill_drops_nothing() -> void:
	await _start()
	await _kill("swarmer")
	assert_int(_level.buff_pickups.pickups.count()).is_equal(0)
	assert_array(_cues).not_contains([&"power_up_drop"])


func test_buff_drops_elite_can_drop_one() -> void:
	await _start(true)
	_level.buff_pickups.drops.elite_chance = 1.0
	await _kill(EnemyDef.elite_id("swarmer"))
	assert_int(_level.buff_pickups.pickups.count()).is_equal(1)


func test_buff_drops_taken_damage_buff_scales_shots_at_once() -> void:
	await _start()
	_level.buff_pickups.pickups.add(_kill_spot(), "damage_up")
	await _ticks(FLY_TICKS)
	assert_float(_level.projectiles.damage_scale).is_equal_approx(1.1, 0.0001)


func test_buff_drops_taken_health_buff_heals_what_it_adds() -> void:
	await _start()
	var before: float = _level.player.state.health
	_level.buff_pickups.pickups.add(_kill_spot(), "max_health_up")
	await _ticks(FLY_TICKS)
	assert_float(_level.player.state.max_health()).is_equal(
		_level.player.state.def.max_health + 15.0
	)
	assert_float(_level.player.state.health).is_equal(before + 15.0)


func test_buff_drops_taken_oxygen_buff_adds_air_once() -> void:
	await _start()
	_level.buff_pickups.pickups.add(_kill_spot(), "oxygen_up")
	var capacity: float = _level.run.oxygen.capacity
	await _ticks(FLY_TICKS)
	assert_float(_level.run.oxygen.capacity - capacity).is_equal_approx(20.0, 0.001)
	_level.buff_pickups.pickups.add(_level.player.position, "damage_up")
	await _ticks(40)
	assert_float(_level.run.oxygen.capacity - capacity).is_equal_approx(20.0, 0.001)


func test_buff_drops_full_slots_replace_the_oldest_with_its_cue() -> void:
	await _start()
	for id: String in ["damage_up", "fire_rate_up", "move_speed_up"]:
		_level.buffs.add(id)
	_level.buff_pickups.pickups.add(_kill_spot(), "magnet_up")
	await _ticks(FLY_TICKS)
	assert_array(_cues).contains([&"buff_replaced"])
	assert_bool(_level.buffs.slots.has("damage_up")).is_false()
	assert_float(_level.projectiles.damage_scale).is_equal(1.0)
