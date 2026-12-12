extends GdUnitTestSuite
## Player-facing flows in the Stage 2a test level, through input-map actions.
## Most tests use a small corridor level (no sleepers) and place what they
## need; the horde test uses the real test level.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
## Corridor: bulkhead at x = 8, pod at x = 26.
const CORRIDOR: Array[String] = [
	"#############################",
	"#.......#...................#",
	"#..P....D................O..#",
	"#.......D...................#",
	"#.......#...................#",
	"#############################",
]

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	for action: String in ["fire", "move_right", "interact"]:
		Input.action_release(action)


func _start(rows: Array[String], sleepers: bool = false) -> void:
	_level = auto_free(LEVEL.instantiate())
	if not rows.is_empty():
		_level.rows_override = PackedStringArray(rows)
	_level.place_sleepers = sleepers
	_level.invulnerable = true
	_level.write_run_log = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## process_frame fires before nodes process, so the HUD has redrawn only
## after the second.
func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _cell(x: int, y: int) -> Vector2:
	return RoomGrid.cell_center(Vector2i(x, y))


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _runner.await_input_processed()
	await _ticks(2)


func test_raid_level_test_level_places_sleepers_and_shows_raid_hud() -> void:
	await _start([], true)
	var pack_members: int = _level.layout.pack_starts.size() * _level.raid_def.pack_size
	assert_int(_level.swarm.count).is_equal(_level.layout.enemy_positions.size() + pack_members)
	assert_int(_level.swarm.count).is_greater(150)
	assert_str(_level.hud().oxygen_text()).starts_with("O2 ")
	assert_bool(_level.hud().get_node("ThreatGauge").visible).is_true()


func test_raid_level_toggle_bulkhead_closes_then_opens_with_cues() -> void:
	await _start(CORRIDOR)
	_level.player.position = _cell(6, 2)
	await _press("interact")
	assert_int(_level.bulkheads.states[0]).is_equal(Bulkheads.State.CLOSED)
	assert_bool(_level.grid.is_solid(Vector2i(8, 2))).is_true()
	assert_array(_cues).contains([&"bulkhead_close"])
	await _press("interact")
	assert_int(_level.bulkheads.states[0]).is_equal(Bulkheads.State.OPEN)
	assert_array(_cues).contains([&"bulkhead_open"])


func test_raid_level_bulkhead_bash_lands_once_per_attack() -> void:
	# Bug (found in the Stage 4 playtest fixes): the bash list was never
	# cleared, so every bash landed again on every later tick.
	await _start(CORRIDOR)
	_level.player.position = _cell(6, 2)
	await _press("interact")
	_level.player.position = _cell(3, 2)
	_level.spawn_enemy(_cell(10, 2))
	var full: float = _level.bulkheads.hp[0]
	for t: int in 240:
		await _ticks(1)
		if _level.bulkheads.hp[0] < full:
			break
	var after_first: float = _level.bulkheads.hp[0]
	assert_float(after_first).is_less(full)
	await _ticks(20)
	assert_float(_level.bulkheads.hp[0]).is_equal(after_first)


func test_raid_level_enemies_bash_closed_bulkhead_until_it_breaks() -> void:
	await _start(CORRIDOR)
	_level.player.position = _cell(6, 2)
	await _press("interact")
	_level.player.position = _cell(3, 2)
	_level.bulkheads.hp[0] = 20.0
	for y: int in [1, 2, 3, 4]:
		_level.spawn_enemy(_cell(11, y))
	await _ticks(180)
	assert_array(_cues).contains([&"bulkhead_hit", &"bulkhead_break"])
	assert_int(_level.bulkheads.states[0]).is_equal(Bulkheads.State.BROKEN)


func test_raid_level_sleeper_in_agro_range_wakes_with_cue() -> void:
	await _start(CORRIDOR)
	var near: int = _level.spawn_enemy(_cell(10, 2), "swarmer", false)
	await _ticks(3)
	assert_int(_level.swarm.awake[near]).is_equal(1)
	assert_array(_cues).contains([&"enemy_aggro"])


func test_raid_level_sleeper_out_of_range_stays_put() -> void:
	await _start(CORRIDOR)
	_level.raid_def.agro_radius = 200.0
	var at: Vector2 = _cell(24, 2)
	_level.spawn_enemy(at, "swarmer", false)
	await _ticks(30)
	assert_int(_level.swarm.awake[0]).is_equal(0)
	assert_vector(_level.swarm.positions[0]).is_equal(at)


## The spitter has no wind-up (2a playtest): it fires as soon as it has a
## line of sight in range, big fast shots, often.
func test_raid_level_spitter_fires_at_once_without_windup() -> void:
	await _start(CORRIDOR)
	_level.spawn_enemy(_cell(10, 2), "spitter")
	await _ticks(3)
	assert_array(_cues).contains([&"spitter_shot"])
	assert_array(_cues).not_contains([&"spitter_windup"])
	assert_int(_level.effects().active_of(&"spitter_shot")).is_equal(1)
	var def: EnemyDef = _level.swarm.def_of_type(_level.type_of("spitter"))
	assert_float(_level.shots.radii[0]).is_equal(def.shot_radius)
	await _ticks(ceili(def.fire_interval * 60.0) + 2)
	assert_int(_cues.count(&"spitter_shot")).is_greater_equal(2)


## D4 (Draft 20): ammo is finite in the test level (it was infinite until
## ammo drops existed).
func test_raid_level_fire_in_test_level_spends_ammo() -> void:
	await _start(CORRIDOR)
	var ammo: int = _level.player.armament.ammo
	_runner.simulate_mouse_move(
		_level.player.get_global_transform_with_canvas().origin + Vector2(100, 0)
	)
	_runner.simulate_action_press("fire")
	await _ticks(30)
	_runner.simulate_action_release("fire")
	assert_int(_level.player.armament.ammo).is_less(ammo)
	assert_str(_level.hud().get_node("Weapon").text).ends_with(str(_level.player.armament.ammo))
	assert_array(_cues).contains([&"rifle_shot"])


func test_raid_level_gaps_are_drawn_over_the_blood() -> void:
	await _start([])
	var cover: TileMapLayer = _level.get_node("GapCover")
	assert_int(cover.get_index()).is_greater(_level.get_node("GoreStains").get_index())
	var gaps: int = 0
	for cell: Vector2i in cover.get_used_cells():
		assert_bool(_level.grid.is_gap(cell)).is_true()
		gaps += 1
	var expected: int = 0
	for y: int in _level.grid.height:
		for x: int in _level.grid.width:
			expected += 1 if _level.grid.is_gap(Vector2i(x, y)) else 0
	assert_int(gaps).is_equal(expected)
	assert_int(gaps).is_greater(0)


func test_raid_level_brute_footfalls_play_on_screen() -> void:
	await _start(CORRIDOR)
	_level.spawn_enemy(_cell(14, 2), "brute")
	await _ticks(45)
	assert_array(_cues).contains([&"brute_footfall"])


func test_raid_level_drifter_draws_on_its_own_layer() -> void:
	await _start(CORRIDOR)
	_level.spawn_enemy(_cell(14, 2), "drifter")
	_level.spawn_enemy(_cell(15, 2), "swarmer")
	await _runner.simulate_frames(2)
	assert_int(_level.swarm_view().drawn(_level.type_of("drifter"))).is_equal(1)
	assert_int(_level.swarm_view().drawn(_level.type_of("swarmer"))).is_equal(1)


func test_raid_level_kill_past_angered_line_starts_horde_with_banner_and_vignette() -> void:
	await _start([])
	_level.run.threat.value = _level.raid_def.threat_angered - 0.01
	var near: int = _level.spawn_enemy(_level.player.position + Vector2(200, 0))
	_level.swarm.damage(near, 9999.0)
	await _ticks(2)
	assert_array(_cues).contains([&"horde_angered"])
	assert_bool(_level.hud().banner_visible()).is_true()
	assert_bool(_level.hud().vignette_active()).is_true()
	await _ticks(90)
	assert_int(_level.swarm.count).is_greater(1)


func test_raid_level_threat_warning_cue_plays_at_warning_line() -> void:
	await _start(CORRIDOR)
	_level.run.threat.value = _level.raid_def.threat_warning - 0.01
	var near: int = _level.spawn_enemy(_cell(12, 2))
	_level.swarm.damage(near, 9999.0)
	await _ticks(2)
	assert_array(_cues).contains([&"threat_warning"])


func test_raid_level_oxygen_runs_out_then_suffocates() -> void:
	await _start(CORRIDOR)
	_level.invulnerable = false
	_level.player.state.health = 1.0
	_level.run.oxygen.low_seconds = 0.3
	_level.run.oxygen.seconds_left = 0.4
	var ended: Array[String] = []
	_level.run_ended.connect(
		func(outcome: String) -> void:
			ended.append(outcome),
	)
	await _ticks(110)
	assert_array(_cues).contains([&"oxygen_low", &"oxygen_damage", &"player_death"])
	assert_array(ended).is_equal(["died"])
	assert_str(_level.hud().run_end_text()).starts_with("SUFFOCATED")


func test_raid_level_standing_in_pod_extracts_with_alarm_cues() -> void:
	await _start(CORRIDOR)
	_level.raid_def.pod_seconds = 1.5
	var ended: Array[String] = []
	_level.run_ended.connect(
		func(outcome: String) -> void:
			ended.append(outcome),
	)
	_level.player.position = _level.layout.pods[0]
	await _ticks(30)
	assert_str(_level.hud().pod_text()).starts_with("LAUNCH")
	assert_float(_level.swarm.agro_radius).is_equal(
		_level.raid_def.agro_radius * _level.raid_def.alarm_agro_scale
	)
	await _ticks(70)
	assert_array(_cues).contains([&"pod_alarm_start", &"pod_alarm_tick", &"extraction"])
	assert_array(ended).is_equal(["extracted"])
	assert_str(_level.hud().run_end_text()).starts_with("EXTRACTED")


## On its own (tests, probes); under Main the raid reports its result
## instead (below, and tests/e2e/flow).
func test_raid_level_interact_after_run_end_requests_restart() -> void:
	await _start(CORRIDOR)
	_level.raid_def.pod_seconds = 1.0
	_level.player.position = _level.layout.pods[0]
	await _ticks(70)
	var asked: Array[bool] = []
	_level.restart_requested.connect(
		func() -> void:
			asked.append(true),
	)
	await _press("interact")
	assert_array(asked).is_equal([true])


## One full raid: walk in through the bulkhead, shoot what wakes, extract.
func test_raid_level_full_raid_fight_then_extract() -> void:
	await _start(CORRIDOR)
	_level.raid_def.pod_seconds = 1.0
	_level.spawn_enemy(_cell(16, 2), "swarmer", false)
	_level.spawn_enemy(_cell(18, 3), "swarmer", false)
	var ended: Array[String] = []
	_level.run_ended.connect(
		func(outcome: String) -> void:
			ended.append(outcome),
	)
	var screen: Vector2 = _level.player.get_global_transform_with_canvas().origin
	_runner.simulate_mouse_move(screen + Vector2(200, 0))
	await _runner.await_input_processed()
	_runner.simulate_action_press("fire")
	_runner.simulate_action_press("move_right")
	for i: int in 600:
		await get_tree().physics_frame
		if _level.run.pods.pod_at(_level.player.position) >= 0:
			_runner.simulate_action_release("move_right")
		if not ended.is_empty():
			break
	_runner.simulate_action_release("move_right")
	_runner.simulate_action_release("fire")
	assert_int(_level.run.kills).is_equal(2)
	assert_array(_cues).contains([&"enemy_aggro", &"enemy_death"])
	assert_array(ended).is_equal(["extracted"])


func test_raid_level_dev_key_cycles_primary_with_cue() -> void:
	await _start(CORRIDOR)
	await _press("debug_cycle_weapon")
	assert_str(_level.player.armament.primary.id).is_equal("smg")
	assert_str(_level.hud().get_node("Weapon").text).starts_with("SMG")
	assert_array(_cues).contains([&"weapon_swap"])
	await _press("debug_cycle_weapon")
	await _press("debug_cycle_weapon")
	assert_str(_level.player.armament.primary.id).is_equal("rpg")
	await _press("debug_cycle_weapon")
	assert_str(_level.player.armament.primary.id).is_equal("rifle")


func test_raid_level_shotgun_fires_a_spray_of_pellets() -> void:
	await _start(CORRIDOR)
	await _press("debug_cycle_weapon")
	await _press("debug_cycle_weapon")
	_runner.simulate_mouse_move(
		_level.player.get_global_transform_with_canvas().origin + Vector2(100, 0)
	)
	_runner.simulate_action_press("fire")
	await _ticks(1)
	_runner.simulate_action_release("fire")
	assert_int(_level.projectiles.count).is_equal(_level.player.armament.primary.pellets)
	assert_array(_cues).contains([&"shotgun_shot"])


## Draft 28: gunfire is heard past the agro range, through walls.
func test_raid_level_gunfire_wakes_sleeper_past_agro_range() -> void:
	await _start(CORRIDOR)
	_level.player.position = _cell(3, 2)
	var far: int = _level.spawn_enemy(_cell(20, 3), "swarmer", false)
	var gap: float = _level.player.position.distance_to(_level.swarm.positions[far])
	assert_float(gap).is_greater(_level.raid_def.agro_radius)
	assert_float(gap).is_less(_level.player.armament.primary.noise)
	await _ticks(10)
	assert_int(_level.swarm.awake[far]).is_equal(0)
	_runner.simulate_mouse_move(
		_level.player.get_global_transform_with_canvas().origin + Vector2(0, -100)
	)
	_runner.simulate_action_press("fire")
	await _ticks(5)
	_runner.simulate_action_release("fire")
	assert_int(_level.swarm.awake[far]).is_equal(1)


## Draft 39: killing the horde's number beats it: the cue plays, the banner
## and vignette go, the horde stops and threat is locked at the base.
func test_raid_level_horde_beaten_by_kills_then_cools_off() -> void:
	await _start([])
	_level.raid_def.horde_size = 3
	await _ticks(1)
	_level.run.threat.value = _level.raid_def.threat_angered - 0.01
	_level.swarm.damage(_level.spawn_enemy(_level.player.position + Vector2(200, 0)), 9999.0)
	await _ticks(2)
	await _frames(2)
	assert_str(_level.hud().banner_text()).is_equal("HORDE ANGERED  3")
	assert_str(_level.hud().threat_label()).is_equal("HORDE")
	for k: int in 3:
		_level.swarm.damage(_level.spawn_enemy(_level.player.position + Vector2(200, 0)), 9999.0)
		await _ticks(2)
	await _frames(2)
	assert_array(_cues).contains([&"horde_calmed"])
	assert_bool(_level.hud().banner_visible()).is_false()
	assert_bool(_level.hud().vignette_active()).is_false()
	assert_str(_level.hud().message_text()).is_equal("HORDE BEATEN")
	assert_str(_level.hud().threat_label()).starts_with("CALM")
	assert_float(_level.run.threat.value).is_equal(_level.run.threat.floor_value)
	assert_int(_level.run.horde_due(5.0)).is_equal(0)


func test_raid_level_horde_enemies_are_marked_and_add_no_threat() -> void:
	await _start([])
	_level.player.position = _level.layout.pods[0]
	var before: int = _level.swarm.count
	await _ticks(60)
	assert_int(_level.swarm.count).is_greater(before)
	var last: int = _level.swarm.count - 1
	assert_int(_level.swarm.horde_born[last]).is_equal(1)
	var threat: float = _level.run.threat.value
	_level.swarm.damage(last, 9999.0)
	await _ticks(2)
	assert_float(_level.run.threat.value).is_equal(threat)


## Draft 29: a hit flashes the screen red, drops the bar and holds the lost
## chunk; low health greys the screen and plays a heartbeat.
func test_raid_level_hit_flashes_screen_and_drops_health_bar() -> void:
	await _start(CORRIDOR)
	# A long fade (through the shared, F3-live feel) so a slow first headless
	# frame cannot fade it before it is read.
	_level.feel.hurt_flash_time = 5.0
	_level.player.take_hit(30.0)
	await _frames(2)
	assert_float(_level.hud().hit_flash_alpha()).is_greater(0.0)
	assert_str(_level.hud().health_text()).is_equal("70 / 100")
	var hurt: HurtFeedback = _level.hud().hurt_feedback()
	assert_float(hurt.trail).is_greater(hurt.fraction)
	assert_array(_cues).contains([&"player_hurt"])
	_level.feel.hurt_flash_time = 0.2
	await _ticks(40)
	assert_float(_level.hud().hit_flash_alpha()).is_equal(0.0)


func test_raid_level_low_health_greys_screen_with_heartbeat() -> void:
	await _start(CORRIDOR)
	_level.player.take_hit(85.0)
	await _ticks(10)
	assert_bool(_level.hud().low_health_visible()).is_true()
	assert_array(_cues).contains([&"low_health_heartbeat"])


func test_raid_level_healthy_player_has_no_low_health_warning() -> void:
	await _start(CORRIDOR)
	_level.player.take_hit(20.0)
	await _ticks(60)
	assert_bool(_level.hud().low_health_visible()).is_false()
	assert_array(_cues).not_contains([&"low_health_heartbeat"])


## Draft 39: the thermometer is red for the whole angered wave, however
## little of it is left.
func test_raid_level_gauge_stays_red_until_horde_is_beaten() -> void:
	await _start([])
	_level.run.threat.value = _level.raid_def.threat_angered - 0.01
	_level.swarm.damage(_level.spawn_enemy(_level.player.position + Vector2(200, 0)), 9999.0)
	await _ticks(2)
	_level.run.threat.horde_left = 2
	await _frames(2)
	assert_bool(_level.hud().threat_colour() == RaidPalette.VIGNETTE).is_true()
	_level.run.threat.horde_kill()
	_level.run.threat.horde_kill()
	await _frames(2)
	assert_bool(_level.hud().threat_colour() == RaidPalette.VIGNETTE).is_false()


## Draft 29: the horde never takes the awake swarm past its cap.
func test_raid_level_horde_fills_to_awake_cap_only() -> void:
	await _start([])
	_level.raid_def.horde_max_awake = 12
	_level.run.threat.value = _level.raid_def.threat_angered - 0.01
	_level.swarm.damage(_level.spawn_enemy(_level.player.position + Vector2(200, 0)), 9999.0)
	await _ticks(120)
	assert_int(_level.swarm.awake_count()).is_equal(12)


## Draft 29: after a quiet spell the hulk sends an off-screen sleeper at
## the player, with the hunters cue.
func test_raid_level_quiet_spell_sends_hunters() -> void:
	await _start(CORRIDOR)
	_level.raid_def.hunter_quiet_seconds = 1.0
	_level.player.position = _cell(3, 2)
	var far: int = _level.spawn_enemy(_cell(25, 2), "swarmer", false)
	await _ticks(100)
	assert_int(_level.swarm.awake[far]).is_equal(1)
	assert_array(_cues).contains([&"hunters_called"])


## Draft 29: a hit nest throbs and shows its health bar.
func test_raid_level_hit_nest_throbs_and_shows_health_bar() -> void:
	await _start(CORRIDOR)
	var nest: int = _level.spawn_enemy(_cell(20, 2), "nest", false)
	await _frames(2)
	assert_int(_level.swarm_view().bars_drawn()).is_equal(0)
	_level.swarm.damage(nest, 40.0)
	await _frames(2)
	assert_int(_level.swarm_view().bars_drawn()).is_equal(1)
	var id: int = _level.swarm.ids[nest]
	assert_float(_level.swarm_view().throb.swell_of(id)).is_greater(0.0)

# Stage 5 step 2: under Main (driven) the raid reports a RaidResult instead
# of restarting or opening the pod screen.


func _finish_driven(extract: bool) -> Array[RaidResult]:
	await _start(CORRIDOR)
	_level.driven = true
	var results: Array[RaidResult] = []
	_level.finished.connect(
		func(result: RaidResult) -> void:
			results.append(result),
	)
	_level.loot.haul.add_bits(12)
	_level.loot.haul.add_item("scrap_plating", 4)
	if extract:
		_level.raid_def.pod_seconds = 1.0
		_level.player.position = _level.layout.pods[0]
		await _ticks(70)
	else:
		_level.invulnerable = false
		_level.player.take_hit(99999.0)
		await _ticks(3)
	return results


func test_raid_level_driven_extract_reports_the_haul_once() -> void:
	var results: Array[RaidResult] = await _finish_driven(true)
	assert_str(_level.hud().run_end_text()).contains("F  to the pod")
	await _press("interact")
	await _press("interact")
	assert_int(results.size()).is_equal(1)
	assert_bool(results[0].extracted()).is_true()
	assert_int(results[0].haul.bits).is_equal(12)
	assert_int(results[0].haul.items.get("scrap_plating", 0)).is_equal(4)
	assert_object(results[0].pod_def).is_same(_level.pod_def)
	assert_str(str(results[0].log_row["outcome"])).is_equal("extracted")


func test_raid_level_driven_death_reports_what_was_lost() -> void:
	var results: Array[RaidResult] = await _finish_driven(false)
	assert_str(_level.hud().run_end_text()).contains("F  to the mothership")
	await _press("interact")
	assert_int(results.size()).is_equal(1)
	assert_bool(results[0].extracted()).is_false()
	assert_bool(results[0].haul.is_empty()).is_true()
	assert_int(results[0].lost.items.get("scrap_plating", 0)).is_equal(4)


func test_raid_level_driven_never_restarts_itself() -> void:
	await _finish_driven(true)
	var asked: Array[bool] = []
	_level.restart_requested.connect(
		func() -> void:
			asked.append(true),
	)
	await _press("interact")
	assert_array(asked).is_empty()
	assert_bool(is_instance_valid(_level) and not _level.is_queued_for_deletion()).is_true()


func test_raid_level_result_is_null_before_the_end() -> void:
	await _start(CORRIDOR)
	assert_object(_level.result()).is_null()


func test_raid_level_driven_f8_asks_main_to_switch() -> void:
	await _start(CORRIDOR)
	_level.driven = true
	var asked: Array[bool] = []
	_level.switch_requested.connect(
		func(use_generated: bool) -> void:
			asked.append(use_generated),
	)
	await _press("debug_test_level")
	assert_array(asked).is_equal([true])
	assert_bool(_level.is_queued_for_deletion()).is_false()

# Stage 5 step 3: a driven raid starts from the launched kit.


func test_raid_starts_from_run_kit() -> void:
	var kit := RunKit.new()
	kit.weapon_id = "shotgun"
	kit.ammo = 120
	kit.stims = 3
	kit.grenades = 0
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(CORRIDOR)
	_level.place_sleepers = false
	_level.write_run_log = false
	_level.run_kit = kit
	_runner = scene_runner(_level)
	await _ticks(2)
	assert_str(_level.player.armament.primary.id).is_equal("shotgun")
	assert_int(_level.player.armament.ammo).is_equal(120)
	assert_array(Array(_level.kit_left())).is_equal([120, 3, 0])


func test_raid_without_a_kit_uses_player_json() -> void:
	await _start(CORRIDOR)
	var def: PlayerDef = GameData.player()
	assert_str(_level.player.armament.primary.id).is_equal(def.primary_weapon)
	assert_int(_level.consumables.stims).is_equal(def.starting_stims)


func test_raid_result_carries_what_is_left_of_the_kit() -> void:
	var results: Array[RaidResult] = await _finish_driven(true)
	await _press("interact")
	assert_array(Array(results[0].kit_left)).is_equal(Array(_level.kit_left()))


func test_raid_level_kill_chain_shows_style_rank_and_plays_its_cue() -> void:
	await _start([])
	for k: int in 10:
		_level.swarm.damage(_level.spawn_enemy(_level.player.position + Vector2(200, 0)), 9999.0)
		await _ticks(2)
	await _frames(2)
	assert_str(_level.hud().style_text()).starts_with("B x1.5")
	assert_array(_cues).contains([&"style_b"])


func test_raid_level_destroyed_nest_gives_air_with_cue_and_callout() -> void:
	await _start([])
	_level.run.oxygen.seconds_left = 100.0
	_level.swarm.damage(
		_level.spawn_enemy(_level.player.position + Vector2(200, 0), "nest"),
		9999.0,
	)
	await _ticks(2)
	assert_float(_level.run.oxygen.seconds_left).is_between(119.0, 120.0)
	assert_array(_cues).contains([&"oxygen_gain"])
	assert_str(_level.hud().message_text()).is_equal("+20 S OXYGEN")


func test_raid_level_oxygen_calls_out_halfway() -> void:
	await _start(CORRIDOR)
	_level.run.oxygen.seconds_left = _level.run.oxygen.capacity * 0.5 + 0.01
	await _ticks(3)
	assert_array(_cues).contains([&"oxygen_callout"])
	assert_str(_level.hud().message_text()).is_equal("OXYGEN 50%")


func test_raid_level_oxygen_counts_down_the_last_seconds() -> void:
	await _start(CORRIDOR)
	_level.run.oxygen.seconds_left = 10.01
	await _ticks(3)
	await _frames(2)
	assert_array(_cues).contains([&"oxygen_count"])
	assert_str(_level.hud().oxygen_count_text()).is_equal("10")


func test_raid_level_pod_alarm_alerts_the_horde() -> void:
	await _start([])
	_level.player.position = _level.layout.pods[0]
	var before: int = _level.swarm.count
	await _ticks(90)
	assert_str(_level.hud().banner_text()).is_equal("HORDE ALERTED")
	assert_bool(_level.run.threat.is_angered()).is_false()
	assert_array(_cues).contains([&"horde_angered"])
	assert_int(_level.swarm.count).is_greater(before)
