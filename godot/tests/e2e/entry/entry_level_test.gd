extends GdUnitTestSuite
## The entry scene (Stage 6, DESIGN §2-§3, Draft 34) on its own: the
## sequence from the flash to the impact, the spread killing foes, the skip
## (D7), the pause menu's GO IN NOW (D9), the side panels and the cues.
## Timings are shortened after _ready (the run and sequence share the def).

const ENTRY := preload("res://scenes/entry/entry_level.tscn")

var _runner: GdUnitSceneRunner
var _entry: EntryLevel
var _cues: Array[StringName] = []
var _finished: Array = []


func before_test() -> void:
	_cues.clear()
	_finished.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	get_tree().paused = false
	for action: String in ["entry_spread", "entry_laser", "entry_skip"]:
		Input.action_release(action)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## An entry with a short sequence: `shmup` seconds of shooting.
func _open(shmup: float = 0.5, skip_allowed: bool = false) -> EntryLevel:
	_entry = auto_free(ENTRY.instantiate())
	_entry.skip_allowed = skip_allowed
	_entry.finished.connect(
		func(buffs: RunBuffs, completed: bool) -> void:
			_finished.append([buffs, completed]),
	)
	_runner = scene_runner(_entry)
	var def: EntryDef = _entry.def
	def.flash_seconds = 0.05
	def.flight_seconds = 0.05
	def.shmup_seconds = shmup
	def.warning_seconds = 0.05
	def.rush_seconds = 0.05
	def.impact_seconds = 0.05
	return _entry


func _to_shmup() -> void:
	for k: int in 30:
		if _entry.sequence.phase == EntrySequence.Phase.SHMUP:
			return
		await _ticks(1)


func test_entry_sequence_runs_from_flash_to_finished() -> void:
	await _open(0.3)
	await _ticks(60)
	assert_int(_finished.size()).is_equal(1)
	assert_bool(_finished[0][1]).is_true()
	assert_array(_cues).contains([&"entry_flight", &"insertion_warning", &"hull_impact"])


func test_entry_finished_is_sent_once() -> void:
	await _open(0.2)
	await _ticks(90)
	assert_int(_finished.size()).is_equal(1)


func test_entry_spread_held_kills_foes_with_gore_and_cues() -> void:
	await _open(6.0)
	await _to_shmup()
	_runner.simulate_action_press("entry_spread")
	await _ticks(150)
	_runner.simulate_action_release("entry_spread")
	assert_int(_entry.run.kills).is_greater(0)
	assert_array(_cues).contains([&"entry_spread", &"entry_foe_pop"])


func test_entry_laser_held_plays_its_cue_and_draws() -> void:
	await _open(6.0)
	await _to_shmup()
	_runner.simulate_action_press("entry_laser")
	await _ticks(10)
	assert_float(_entry.run.laser_end_y).is_greater_equal(0.0)
	_runner.simulate_action_release("entry_laser")
	assert_array(_cues).contains([&"entry_laser"])


func test_entry_hold_space_skips_with_no_buffs() -> void:
	await _open(30.0, true)
	await _to_shmup()
	_entry.run.buffs.add("damage_up")
	_runner.simulate_action_press("entry_skip")
	await _ticks(75)
	_runner.simulate_action_release("entry_skip")
	assert_bool(_entry.skipped).is_true()
	await _ticks(30)
	assert_int(_finished.size()).is_equal(1)
	assert_bool(_finished[0][1]).is_false()
	assert_bool((_finished[0][0] as RunBuffs).is_empty()).is_true()


func test_entry_skip_needs_a_finished_entry_first() -> void:
	await _open(30.0, false)
	await _to_shmup()
	_runner.simulate_action_press("entry_skip")
	await _ticks(90)
	_runner.simulate_action_release("entry_skip")
	assert_bool(_entry.skipped).is_false()
	assert_bool(_entry.run.finished).is_false()


func test_entry_esc_opens_the_pause_menu_with_go_in_now() -> void:
	await _open(30.0)
	await _to_shmup()
	_runner.simulate_action_pressed("pause")
	await _ticks(2)
	var menu: PauseMenu = _entry.pause_menu()
	assert_bool(menu.is_open()).is_true()
	assert_str(menu.button_text(1)).contains("GO IN NOW")
	assert_str(menu.note_text()).contains("keeps your buffs")


func test_entry_go_in_now_keeps_the_buffs_with_no_confirm() -> void:
	await _open(30.0)
	await _to_shmup()
	_entry.run.buffs.add("damage_up")
	_entry.open_pause_menu()
	_runner.simulate_action_pressed("ui_down")
	await get_tree().process_frame
	_runner.simulate_action_pressed("ui_accept")
	await _ticks(2)
	assert_bool(get_tree().paused).is_false()
	assert_int(_finished.size()).is_equal(1)
	assert_float((_finished[0][0] as RunBuffs).total("damage")).is_equal_approx(0.1, 0.0001)


func test_entry_pulse_shows_on_the_panel_and_plays() -> void:
	await _open(30.0)
	await _to_shmup()
	_entry.run.bullets.spawn(_entry.run.ship.position, Vector2.ZERO)
	await _ticks(2)
	assert_str(_entry.hud().pulse_text()).is_equal("DEFENCE PULSES 2/3")
	assert_array(_cues).contains([&"defence_pulse"])


func test_entry_power_up_fills_a_buff_slot_on_the_panel() -> void:
	await _open(30.0)
	await _to_shmup()
	_entry.run.power_ups.add(_entry.run.ship.position, "magnet_up")
	await _ticks(30)
	assert_array(Array(_entry.hud().buff_lines())).is_equal(["RAID BUFFS 1/3", "MAGNET +25%"])
	assert_array(_cues).contains([&"power_up"])


func test_entry_overlay_warns_before_insertion() -> void:
	await _open(0.2)
	_entry.def.warning_seconds = 1.0
	for k: int in 60:
		if _entry.sequence.phase == EntrySequence.Phase.WARNING:
			break
		await _ticks(1)
	assert_str(_entry.overlay().banner()).is_equal("PREPARE FOR INSERTION")


func test_entry_danger_and_seed_come_from_the_hulk() -> void:
	var hulk := HulkDef.new()
	hulk.difficulty = DifficultyDef.of_danger(70)
	hulk.level_seed = 77
	_entry = auto_free(ENTRY.instantiate())
	_entry.hulk = hulk
	_runner = scene_runner(_entry)
	assert_float(_entry.run.boost).is_equal_approx(0.5, 0.0001)


## Owner playtest (Draft 35): the shmup's stars move as fast as the flight's.
func test_entry_starfield_as_fast_in_the_shmup_as_in_the_flight() -> void:
	await _open(6.0)
	await _to_shmup()
	var before: float = _entry.backdrop().scroll
	await _ticks(6)
	# About 0.1 s at 2600 px a second; the old shmup speed moved under 1 px.
	assert_float(_entry.backdrop().scroll - before).is_greater(100.0)
	assert_float(_entry.backdrop().speed()).is_equal(EntryBackdrop.FLIGHT_SPEED)


## Owner playtest (Draft 35): foes left when the clock runs out are blasted.
func test_entry_end_blast_clears_the_foes_left_with_a_ring() -> void:
	await _open(30.0)
	await _to_shmup()
	_empty_field()
	_entry.run.foes.add(_spawn(0.5))
	_entry.run.foes.add(_spawn(0.3))
	_entry.def.shmup_seconds = _entry.run.clock + 0.05
	await _ticks(8)
	assert_int(_entry.run.foes.count).is_equal(0)
	assert_int(_entry.run.cleared).is_equal(2)
	assert_array(_cues).contains([&"defence_pulse", &"entry_foe_pop"])
	assert_int(_entry.run.ship.pulses).is_equal(_entry.def.pulses)


## No foes or bullets and no waves to come (the fight starts at once now).
func _empty_field() -> void:
	_entry.run._spawns.clear()
	_entry.run._next_spawn = 0
	_entry.run.foes.count = 0
	_entry.run.bullets.clear()


func _spawn(x: float) -> EntrySpawn:
	var spawn := EntrySpawn.new()
	spawn.foe = "brood_mother"
	spawn.x = x
	spawn.path = "hover"
	spawn.stop_y = 0.25
	spawn.hold = 10.0
	return spawn


## Owner playtest (Draft 36): each buff shows its stacks as filled symbols out
## of the maximum.
func test_entry_buff_panel_fills_one_symbol_per_stack() -> void:
	await _open(30.0)
	await _to_shmup()
	assert_array(_entry.hud().filled_pips()).is_equal([0, 0, 0])
	for id: String in ["damage_up", "damage_up", "magnet_up"]:
		_entry.run.buffs.add(id)
	assert_array(_entry.hud().filled_pips()).is_equal([2, 1, 0])


## Owner playtest (Draft 36): every cut lands zoomed in and snaps back, but
## never while you are dodging.
func test_entry_cuts_punch_in_but_not_in_the_shmup() -> void:
	await _open(30.0)
	_entry.sequence.phase = EntrySequence.Phase.IMPACT
	_entry.sequence.time_in = 0.0
	assert_float(_entry.punch_zoom()).is_equal_approx(EntryLevel.PUNCH_ZOOM, 0.0001)
	_entry.sequence.time_in = EntryLevel.PUNCH_SECONDS
	assert_float(_entry.punch_zoom()).is_equal(0.0)
	_entry.sequence.phase = EntrySequence.Phase.SHMUP
	_entry.sequence.time_in = 0.0
	assert_float(_entry.punch_zoom()).is_equal(0.0)
