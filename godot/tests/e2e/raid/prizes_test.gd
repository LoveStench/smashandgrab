extends GdUnitTestSuite
## The one prize on a hulk, in the raid (Draft 68).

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
	"##########.#########",
	"#..................#",
	"#..................#",
	"####################",
]
const PRIZE := Vector2i(10, 4)
const GATE := Vector2i(10, 8)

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


func _start(prize: String) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(ROWS)
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	_level.prize_override = prize
	_level.prize_cell_override = PRIZE
	scene_runner(_level)
	await _ticks(2)
	if _level.prize != null:
		_level.prize.gates = [GATE]
		_level.player.position = _level.prize.at + Vector2(0, 36)


func _press_interact() -> void:
	_level._interact()
	await _ticks(2)


func test_prize_none_on_a_level_without_one() -> void:
	await _start("")
	assert_object(_level.prize).is_null()
	assert_bool(_level.take_prize()).is_false()
	assert_bool(_level.hud().prize_arrow().visible).is_false()


func test_prize_core_pays_and_leaves_it_dark_leaking_and_steady() -> void:
	await _start(PrizeDef.CORE)
	await _press_interact()
	assert_bool(_level.prize.is_taken()).is_true()
	assert_array(_cues).contains([&"loot_jackpot"])
	assert_float(_level.run.oxygen.rate).is_equal(_level.prize.def.air_rate)
	assert_bool(_level.run.threat.steady).is_true()
	assert_bool((_level.get_node("Gloom") as PrizeGloom).is_dark()).is_true()
	assert_array(_cues).contains([&"prize_core"])


func test_prize_taken_once_cannot_be_taken_again() -> void:
	await _start(PrizeDef.CORE)
	await _press_interact()
	assert_bool(_level.take_prize()).is_false()
	assert_int(_level.prize.used).is_equal(1)


func test_prize_out_of_reach_is_not_taken() -> void:
	await _start(PrizeDef.CORE)
	_level.player.position = _level.prize.at + Vector2(120, 0)
	await _press_interact()
	assert_int(_level.prize.used).is_equal(0)


func test_prize_vault_lets_out_a_different_elite_for_each_cell() -> void:
	await _start(PrizeDef.VAULT)
	for creature: String in _level.prize.def.creatures:
		_level.swarm.clear()
		await _press_interact()
		assert_int(_level.swarm.count).is_equal(1)
		assert_str(_level.swarm.def_of(0).id).is_equal(EnemyDef.elite_id(creature))
		assert_int(_level.swarm.awake[0]).is_equal(1)
	assert_bool(_level.prize.is_taken()).is_true()
	assert_array(_cues).contains([&"prize_cell"])


func test_prize_heart_shuts_you_in_but_not_the_swarm() -> void:
	await _start(PrizeDef.HEART)
	await _press_interact()
	assert_bool(_level.prize.is_shut).is_true()
	assert_int(_level.grid.player_mask()[GATE.y * _level.grid.width + GATE.x]).is_equal(1)
	assert_bool(_level.grid.blocks(GATE, true)).is_false()
	assert_array(_cues).contains([&"prize_heart"])


func test_prize_heart_dying_pays_and_opens_the_ways_out() -> void:
	await _start(PrizeDef.HEART)
	await _press_interact()
	var i: int = _level.swarm.index_of_id(_level.prize.heart)
	assert_str(_level.swarm.def_of(i).id).is_equal(RaidPrize.HEART_ID)
	_level.swarm.damage(i, 1000000.0)
	await _ticks(3)
	assert_array(_cues).contains([&"loot_jackpot"])
	assert_bool(_level.prize.is_shut).is_false()
	assert_int(_level.grid.player_mask()[GATE.y * _level.grid.width + GATE.x]).is_equal(0)
	assert_array(_cues).contains([&"prize_heart_dead", &"prize_gates_open"])


func test_prize_heart_ways_out_open_when_the_time_is_up() -> void:
	await _start(PrizeDef.HEART)
	await _press_interact()
	var prize: RaidPrize = _level.prize
	prize.step(prize.def.shut_seconds + 1.0, _level.run, _level.swarm, _level.grid, _level.loot)
	assert_bool(prize.is_shut).is_false()
	await _ticks(2)
	assert_bool(prize.is_shut).is_false()
	assert_int(prize.heart).is_not_equal(RaidPrize.NONE)


func test_prize_arrow_points_at_it_until_it_is_taken() -> void:
	await _start(PrizeDef.CORE)
	var arrow: PodArrow = _level.hud().prize_arrow()
	assert_str(arrow.title).is_equal("REACTOR CORE")
	arrow.point(Vector2(2000, 0), false)
	assert_bool(arrow.visible).is_true()
	await _press_interact()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(arrow.visible).is_false()


func test_prize_arrow_goes_when_the_run_ends() -> void:
	await _start(PrizeDef.CORE)
	_level.hud().prize_arrow().point(Vector2(2000, 0), false)
	_level.run.died("swarm")
	await _ticks(3)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(_level.hud().prize_arrow().visible).is_false()


func test_prize_run_log_names_it() -> void:
	await _start(PrizeDef.CORE)
	await _press_interact()
	_level.run.died("swarm")
	await _ticks(3)
	assert_str(_level.log_row_now()["prize"]).is_equal(PrizeDef.CORE)
	assert_int(_level.log_row_now()["prize_taken"]).is_equal(1)
