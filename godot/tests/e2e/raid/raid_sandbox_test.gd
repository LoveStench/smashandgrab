extends GdUnitTestSuite
## Player-facing flows in the Stage 1 raid sandbox, driven through input-map
## actions and the mouse. Each test starts with no enemies (spawn_on_ready off)
## and places the ones it needs.

const SANDBOX := preload("res://scenes/raid/raid_sandbox.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _sandbox: RaidSandbox


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)
	_sandbox = auto_free(SANDBOX.instantiate())
	_sandbox.spawn_on_ready = false
	_sandbox.invulnerable = true
	_runner = scene_runner(_sandbox)
	await _ticks(2)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Input.action_release("fire")
	Input.action_release("melee")
	Input.action_release("move_right")


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _aim(world_offset: Vector2) -> void:
	var screen: Vector2 = _sandbox.player.get_global_transform_with_canvas().origin
	_runner.simulate_mouse_move(screen + world_offset)
	await _runner.await_input_processed()


func _player() -> RaidPlayer:
	return _sandbox.player


func test_raid_sandbox_move_right_action_moves_player_right() -> void:
	var start_x: float = _player().position.x
	_runner.simulate_action_press("move_right")
	await _ticks(20)
	_runner.simulate_action_release("move_right")
	assert_float(_player().position.x).is_greater(start_x + 20.0)


func test_raid_sandbox_fire_spends_ammo_and_plays_rifle_cue() -> void:
	await _aim(Vector2(100, 0))
	var ammo: int = _player().armament.ammo
	_runner.simulate_action_press("fire")
	await _ticks(20)
	_runner.simulate_action_release("fire")
	assert_int(_player().armament.ammo).is_less(ammo)
	assert_array(_cues).contains([&"rifle_shot"])


func test_raid_sandbox_out_of_ammo_falls_back_to_revolver_with_cue_and_message() -> void:
	await _aim(Vector2(100, 0))
	_player().armament.ammo = 1
	_runner.simulate_action_press("fire")
	await _ticks(40)
	_runner.simulate_action_release("fire")
	assert_bool(_player().armament.is_on_sidearm()).is_true()
	assert_array(_cues).contains([&"ammo_empty", &"revolver_shot"])
	assert_str(_sandbox.get_node("Hud").message_text()).contains("REVOLVER")


func test_raid_sandbox_melee_damages_and_knocks_enemy_back_with_cues() -> void:
	await _aim(Vector2(100, 0))
	var at: Vector2 = _player().position + Vector2(24, 0)
	_sandbox.spawn_enemy(at)
	_runner.simulate_action_press("melee")
	await _ticks(2)
	_runner.simulate_action_release("melee")
	await _ticks(6)
	assert_float(_sandbox.swarm.health[0]).is_less(_sandbox.swarm.enemy_def().max_health)
	assert_float(_sandbox.swarm.positions[0].x).is_greater(at.x)
	assert_array(_cues).contains([&"melee_swing", &"melee_hit"])


func test_raid_sandbox_dash_covers_more_ground_than_walking_with_cue() -> void:
	var start_x: float = _player().position.x
	_runner.simulate_action_press("move_right")
	_runner.simulate_action_press("dash")
	await _ticks(9)
	_runner.simulate_action_release("dash")
	_runner.simulate_action_release("move_right")
	var walk_distance: float = _player().state.def.move_speed * 9.0 / 60.0
	assert_float(_player().position.x - start_x).is_greater(walk_distance * 2.0)
	assert_array(_cues).contains([&"dash"])


func test_raid_sandbox_enemy_contact_hurts_player_with_cue() -> void:
	_sandbox.invulnerable = false
	_sandbox.spawn_enemy(_player().position + Vector2(18, 0))
	await _ticks(10)
	assert_float(_player().state.health).is_less(_player().state.def.max_health)
	assert_array(_cues).contains([&"player_hurt"])


func test_raid_sandbox_player_death_shows_down_then_resets() -> void:
	_sandbox.invulnerable = false
	_sandbox.reset_delay = 0.2
	_player().state.health = 1.0
	_sandbox.spawn_enemy(_player().position + Vector2(18, 0))
	await _ticks(5)
	assert_array(_cues).contains([&"player_death"])
	assert_str(_sandbox.get_node("Hud").message_text()).is_equal("DOWN")
	await _runner.await_signal("player_reset", [], 2000)
	assert_float(_player().state.health).is_equal(_player().state.def.max_health)
	assert_int(_sandbox.swarm.count).is_equal(0)


func test_raid_sandbox_shooting_kills_enemy_with_death_cue() -> void:
	await _aim(Vector2(100, 0))
	_sandbox.spawn_enemy(_player().position + Vector2(80, 0))
	_runner.simulate_action_press("fire")
	await _ticks(30)
	_runner.simulate_action_release("fire")
	await _ticks(2)
	assert_int(_sandbox.swarm.count).is_equal(0)
	assert_array(_cues).contains([&"enemy_hit", &"enemy_death"])


func test_raid_sandbox_debug_action_raises_target_population() -> void:
	var before: int = _sandbox.target_population
	_runner.simulate_action_pressed("debug_more_enemies")
	await _runner.await_input_processed()
	assert_int(_sandbox.target_population).is_equal(before + RaidSandbox.POPULATION_STEP)


func test_raid_sandbox_enemy_behind_wall_routes_round_it_to_player() -> void:
	_sandbox.set_physics_process(false)
	var enemy_at: Vector2 = RoomGrid.cell_center(Vector2i(45, 17))
	_sandbox.spawn_enemy(enemy_at)
	var closest: float = INF
	for i: int in 1500:
		_sandbox._physics_process(1.0 / 60.0)
		closest = minf(closest, _sandbox.swarm.positions[0].distance_to(_player().position))
	# Closest approach, not the final distance: biters hop back after each bite.
	assert_float(closest).is_less(32.0)


func test_raid_sandbox_kill_sprays_gore_with_splat_and_spatter_cues() -> void:
	await _aim(Vector2(100, 0))
	var at: Vector2 = _player().position + Vector2(80, 0)
	_sandbox.spawn_enemy(at)
	_runner.simulate_action_press("fire")
	await _ticks(20)
	_runner.simulate_action_release("fire")
	await _ticks(40)
	assert_array(_cues).contains([&"enemy_death", &"gore_splat", &"gore_spatter"])
	assert_int(_sandbox.gore.stain_count()).is_greater(0)


func test_raid_sandbox_kill_gore_lands_mostly_behind_enemy() -> void:
	await _aim(Vector2(100, 0))
	var at: Vector2 = _player().position + Vector2(80, 0)
	_sandbox.spawn_enemy(at)
	_runner.simulate_action_press("fire")
	await _ticks(20)
	_runner.simulate_action_release("fire")
	await _ticks(40)
	var death_at: Vector2 = _sandbox.gore.stain_positions[0] # The central burst stain.
	var behind: int = 0
	for i: int in _sandbox.gore.stain_count():
		if _sandbox.gore.stain_positions[i].x > death_at.x:
			behind += 1
	assert_int(behind * 2).is_greater(_sandbox.gore.stain_count())


func test_raid_sandbox_reset_clears_gore() -> void:
	_sandbox.gore.burst(_player().position + Vector2(60, 0), Vector2.RIGHT)
	_sandbox.reset_sandbox()
	assert_int(_sandbox.gore.stain_count()).is_equal(0)


## Trauma decays between frames, so record the highest it reaches while firing.
func test_raid_sandbox_firing_shakes_camera() -> void:
	await _aim(Vector2(100, 0))
	var peak: float = 0.0
	_runner.simulate_action_press("fire")
	for i: int in 10:
		await _ticks(1)
		peak = maxf(peak, _player().camera.shake.trauma)
	_runner.simulate_action_release("fire")
	assert_float(peak).is_greater(0.0)


func test_raid_sandbox_debug_tuning_action_toggles_panel() -> void:
	assert_bool(_sandbox.tuning.visible).is_false()
	_runner.simulate_action_pressed("debug_tuning")
	await _runner.await_input_processed()
	assert_bool(_sandbox.tuning.visible).is_true()
	_runner.simulate_action_pressed("debug_tuning")
	await _runner.await_input_processed()
	assert_bool(_sandbox.tuning.visible).is_false()


func test_raid_sandbox_tuning_change_applies_to_live_weapon() -> void:
	_sandbox.tuning.set_value("Rifle", "fire_rate", 30.0)
	assert_float(_player().armament.primary.fire_rate).is_equal(30.0)


func test_raid_sandbox_tuning_change_applies_to_live_swarm() -> void:
	_sandbox.tuning.set_value("Swarmer", "move_speed", 42.0)
	assert_float(_sandbox.swarm.enemy_def().move_speed).is_equal(42.0)


func test_raid_sandbox_click_on_open_tuning_panel_does_not_fire() -> void:
	_sandbox.tuning.toggle()
	await get_tree().process_frame # Let the panel lay out before reading its rect.
	var panel: Control = _sandbox.tuning.get_node("Panel")
	_runner.simulate_mouse_move(panel.get_global_rect().get_center())
	await _runner.await_input_processed()
	var ammo: int = _player().armament.ammo
	Input.action_press("fire")
	await _ticks(10)
	Input.action_release("fire")
	assert_int(_player().armament.ammo).is_equal(ammo)
