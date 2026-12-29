extends GdUnitTestSuite
## Stage 2b roster flows in the raid level: bloater, lasso, howler, nests,
## roaming packs and looks-only variants. Each test uses a small arena with
## the creature it needs placed as a sleeper.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	for action: String in ["fire", "move_right", "move_left", "dash"]:
		Input.action_release(action)


## A 30x9 arena with the player at (3,4); `put` maps cells to legend chars.
func _arena(put: Dictionary) -> Array[String]:
	var rows: Array[String] = []
	for y: int in 9:
		var row: String = ""
		for x: int in 30:
			var cell := Vector2i(x, y)
			if x == 0 or y == 0 or x == 29 or y == 8:
				row += "#"
			elif cell == Vector2i(3, 4):
				row += "P"
			elif cell == Vector2i(27, 7):
				row += "O"
			else:
				row += put.get(cell, ".")
		rows.append(row)
	return rows


func _start(rows: Array[String], invulnerable: bool = true) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(rows)
	_level.place_sleepers = true
	_level.invulnerable = invulnerable
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _index_of(creature: String) -> int:
	for i: int in _level.swarm.count:
		if _level.swarm.def_of(i).id == creature:
			return i
	return -1


func test_roster_bloater_reaching_player_bursts_and_hurts() -> void:
	await _start(_arena({ Vector2i(7, 4): "u" }), false)
	var before: float = _level.player.state.health
	await _ticks(180)
	assert_array(_cues).contains([&"bloater_burst"])
	assert_float(_level.player.state.health).is_less(before)
	assert_int(_index_of("bloater")).is_equal(-1)


func test_roster_bloater_blast_kills_nearby_swarmers() -> void:
	await _start(_arena({ Vector2i(20, 4): "u", Vector2i(21, 4): "w", Vector2i(20, 5): "w" }))
	_level.swarm.damage(_index_of("bloater"), 1000.0)
	await _ticks(4)
	assert_array(_cues).contains([&"bloater_burst"])
	assert_int(_level.swarm.count).is_equal(0)


func test_roster_lasso_throws_grabs_and_pulls_player() -> void:
	await _start(_arena({ Vector2i(9, 4): "l" }))
	var start: Vector2 = _level.player.position
	await _ticks(45)
	assert_array(_cues).contains([&"lasso_throw", &"lasso_grab"])
	assert_float(_level.player.position.x).is_greater(start.x + 8.0)
	assert_int(_level.lasso_view().line_count()).is_equal(1)


func test_roster_lasso_grab_breaks_on_dash() -> void:
	await _start(_arena({ Vector2i(9, 4): "l" }))
	await _ticks(45)
	assert_bool(_level.director.lasso.is_holding()).is_true()
	_runner.simulate_action_pressed("move_left")
	_runner.simulate_action_pressed("dash")
	await _runner.await_input_processed()
	await _ticks(3)
	assert_bool(_level.director.lasso.is_holding()).is_false()
	assert_array(_cues).contains([&"lasso_break"])


func test_roster_howler_on_screen_charges_then_screams_for_a_wave() -> void:
	await _start(_big_arena("h"))
	await _ticks(150)
	assert_int(_level.howler_view().shown()).is_equal(1)
	assert_int(_level.swarm.fleeing[0] + _level.swarm.holding[0]).is_equal(1)
	var threat_before: float = _level.run.threat.value
	var count_before: int = _level.swarm.count
	await _ticks(110)
	assert_array(_cues).contains([&"howler_charge", &"howler_scream", &"wave_warning"])
	assert_float(_level.run.threat.value).is_less_equal(threat_before)
	await _ticks(240)
	assert_int(_level.swarm.count).is_greater(count_before)


## Wider than the screen, so a wave has somewhere to come from.
func _big_arena(mark: String) -> Array[String]:
	var rows: Array[String] = []
	for y: int in 40:
		var row: String = "#".repeat(70)
		if y > 0 and y < 39:
			row = "#" + ".".repeat(68) + "#"
		if y == 20:
			row = "#" + ".".repeat(33) + "P" + ".".repeat(6) + mark + ".".repeat(27) + "#"
		rows.append(row)
	return rows


func test_roster_nest_in_range_wakes_and_spawns() -> void:
	await _start(_arena({ Vector2i(12, 4): "N" }))
	await _ticks(90)
	assert_array(_cues).contains([&"nest_wake", &"nest_spawn"])
	assert_int(_level.swarm.count).is_greater(1)


func test_roster_nest_destroyed_bumps_threat() -> void:
	await _start(_arena({ Vector2i(25, 4): "N" }))
	var threat_before: float = _level.run.threat.value
	_level.swarm.damage(_index_of("nest"), 10000.0)
	await _ticks(3)
	assert_array(_cues).contains([&"nest_destroyed"])
	var bump: float = GameData.enemy("nest").threat * _level.run.def.threat_kill_scale
	assert_float(bump).is_greater(0.0)
	assert_float(_level.run.threat.value).is_greater_equal(threat_before + bump)


func test_roster_nest_never_moves() -> void:
	await _start(_arena({ Vector2i(12, 4): "N" }))
	var at: Vector2 = _level.swarm.positions[_index_of("nest")]
	await _ticks(60)
	assert_vector(_level.swarm.positions[_index_of("nest")]).is_equal(at)


func test_roster_pack_patrols_while_asleep() -> void:
	await _start(_arena({ Vector2i(20, 2): "K", Vector2i(27, 2): "k" }))
	var before: Vector2 = _level.swarm.positions[0]
	await _ticks(60)
	assert_int(_level.swarm.awake[0]).is_equal(0)
	assert_float(_level.swarm.positions[0].x).is_greater(before.x + 20.0)


func test_roster_pack_hurt_member_alerts_pack_and_wakes_nest() -> void:
	await _start(_arena({ Vector2i(20, 2): "K", Vector2i(27, 2): "k", Vector2i(26, 6): "N" }))
	_level.swarm.damage(_level.swarm.index_of_id(_level.director.packs.members[0][0]), 1.0)
	await _ticks(3)
	assert_array(_cues).contains([&"pack_alert"])
	for i: int in _level.swarm.count:
		assert_int(_level.swarm.awake[i]).is_equal(1)


func test_roster_variants_reach_the_swarm_view() -> void:
	await _start(
		_arena(
			{
				Vector2i(20, 2): "w",
				Vector2i(21, 2): "w",
				Vector2i(22, 2): "w",
				Vector2i(20, 6): "w",
			}
		)
	)
	await _ticks(1)
	var view: SwarmTypeViews = _level.swarm_view()
	for t: int in _level.swarm.type_count():
		var atlas: Texture2D = view.texture_of(t)
		assert_int(atlas.get_width() / SpriteBatch.creature_frame(atlas)).is_equal(3)
		assert_int(SpriteBatch.creature_rows(atlas)).is_greater_equal(1)
	assert_int(_level.swarm.variant_seed).is_equal(_level.rng_seed)
