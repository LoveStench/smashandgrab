extends GdUnitTestSuite

const POD := Vector2(500, 500)


func _run() -> RaidRun:
	var def := RaidDef.new()
	def.threat_start = 80.0
	def.threat_angered = 90.0
	def.pod_seconds = 2.0
	var pods: Array[Vector2] = [POD]
	return RaidRun.new(def, pods, 1)


func test_kill_adds_enemy_threat_weight_and_counts() -> void:
	var run: RaidRun = _run()
	run.on_kill(TestDefs.enemy({ "threat": 3.0 }))
	assert_float(run.threat.value).is_equal(83.0)
	assert_int(run.kills).is_equal(1)


func test_kill_threat_scaled_by_kill_scale() -> void:
	var run: RaidRun = _run()
	run.def.threat_kill_scale = 0.5
	run.on_kill(TestDefs.enemy({ "threat": 3.0 }))
	assert_float(run.threat.value).is_equal(81.5)


func test_kill_threat_zero_scale_adds_nothing() -> void:
	var run: RaidRun = _run()
	run.def.threat_kill_scale = 0.0
	run.on_kill(TestDefs.enemy({ "threat": 3.0 }))
	assert_float(run.threat.value).is_equal(80.0)
	assert_int(run.kills).is_equal(1)


func test_horde_due_zero_until_angered() -> void:
	var run: RaidRun = _run()
	assert_int(run.horde_due(5.0)).is_equal(0)
	run.threat.add(20.0)
	assert_int(run.horde_due(5.0)).is_greater(0)


func test_standing_in_pod_extracts() -> void:
	var run: RaidRun = _run()
	for i: int in 130:
		run.tick(1.0 / 60.0, POD)
	assert_str(run.outcome).is_equal("extracted")


func test_died_records_cause_once() -> void:
	var run: RaidRun = _run()
	run.died("oxygen")
	run.died("swarm")
	assert_str(run.outcome).is_equal("died")
	assert_str(run.cause).is_equal("oxygen")


func test_agro_scale_widens_while_alarm_sounds() -> void:
	var run: RaidRun = _run()
	assert_float(run.agro_scale()).is_equal(1.0)
	run.tick(0.1, POD)
	assert_float(run.agro_scale()).is_equal(run.def.alarm_agro_scale)


func test_log_row_has_every_column() -> void:
	var row: Dictionary = _run().log_row()
	for column: String in RunLog.COLUMNS:
		assert_bool(row.has(column)).is_true()


func test_tick_after_outcome_deals_no_oxygen_damage() -> void:
	var run: RaidRun = _run()
	run.oxygen.seconds_left = 0.0
	run.died("swarm")
	assert_float(run.tick(1.0, Vector2.ZERO)).is_equal(0.0)


func _draining_run() -> RaidRun:
	var run: RaidRun = _run()
	run.def.threat_quiet_seconds = 1.0
	run.def.threat_drain_per_second = 2.0
	run.def.threat_angered_drain_per_second = 10.0
	var pods: Array[Vector2] = [POD]
	return RaidRun.new(run.def, pods, 1)


func test_tick_drains_threat_when_quiet() -> void:
	var run: RaidRun = _draining_run()
	run.threat.add(5.0)
	for i: int in 180:
		run.tick(1.0 / 60.0, Vector2(-999, -999))
	assert_float(run.threat.value).is_between(80.9, 81.1)


func test_horde_stops_and_ramp_resets_once_calmed() -> void:
	var run: RaidRun = _draining_run()
	run.threat.add(20.0)
	run.horde_due(10.0)
	assert_float(run.horde.elapsed).is_greater(0.0)
	for i: int in 130:
		run.tick(1.0 / 60.0, Vector2(-999, -999))
	assert_bool(run.threat.is_angered()).is_false()
	assert_float(run.horde.elapsed).is_equal(0.0)
	assert_int(run.horde_due(5.0)).is_equal(0)


func test_horde_due_stops_at_awake_cap() -> void:
	var run: RaidRun = _run()
	run.def.horde_max_awake = 10
	run.threat.add(20.0)
	assert_int(run.horde_due(5.0, 10)).is_equal(0)


func test_horde_due_fills_only_up_to_awake_cap() -> void:
	var run: RaidRun = _run()
	run.def.horde_max_awake = 10
	run.threat.add(20.0)
	assert_int(run.horde_due(5.0, 7)).is_equal(3)


func test_horde_due_uncapped_at_zero() -> void:
	var run: RaidRun = _run()
	run.def.horde_max_awake = 0
	run.threat.add(20.0)
	assert_int(run.horde_due(5.0, 600)).is_greater(3)


func test_kill_threat_scaled_by_style_rank() -> void:
	var run: RaidRun = _run()
	run.def.threat_kill_scale = 1.0
	run.threat.value = 0.0
	for k: int in 9:
		run.on_kill(TestDefs.enemy({ "threat": 1.0 }))
	assert_float(run.threat.value).is_equal(9.0)
	run.on_kill(TestDefs.enemy({ "threat": 1.0 }))
	assert_float(run.threat.value).is_equal(10.25)


func test_nest_kill_gives_oxygen_and_others_do_not() -> void:
	var run: RaidRun = _run()
	run.oxygen.seconds_left = 50.0
	assert_float(run.on_kill(TestDefs.enemy({ }))).is_equal(0.0)
	assert_float(run.on_kill(GameData.enemy("nest"))).is_equal(20.0)
	assert_float(run.oxygen.seconds_left).is_equal(70.0)


## Draft 37 (owner): extracting alerts the horde.
func test_pod_alarm_pours_the_horde_without_changing_threat() -> void:
	var run: RaidRun = _run()
	run.tick(0.1, POD)
	assert_bool(run.horde_out()).is_true()
	assert_bool(run.threat.is_angered()).is_false()
	assert_int(run.horde_due(5.0)).is_greater(0)
	assert_float(run.threat.value).is_equal(80.0)


func test_pod_alarm_ending_stops_the_horde_and_resets_the_ramp() -> void:
	var run: RaidRun = _run()
	run.tick(0.1, POD)
	run.horde_due(5.0)
	for i: int in 50:
		run.tick(0.1, Vector2.ZERO)
	assert_bool(run.horde_out()).is_false()
	assert_float(run.horde.elapsed).is_equal(0.0)
	assert_int(run.horde_due(5.0)).is_equal(0)


func test_pod_alarm_at_zero_scale_sends_no_horde() -> void:
	var run: RaidRun = _run()
	run.def.alarm_horde_scale = 0.0
	run.tick(0.1, POD)
	assert_bool(run.horde_out()).is_false()
	assert_int(run.horde_due(5.0)).is_equal(0)
