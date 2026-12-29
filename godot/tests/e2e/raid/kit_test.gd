extends GdUnitTestSuite
## Two weapons (1 and 2), stims (Q) and grenades (G) in the raid level: Q
## heals or is refused with the deny cue, G throws a grenade that bursts
## and kills a pack, and the HUD counts the kit.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Input.action_release("fire")


## A 30x9 open arena with the player at (3,4) and nothing placed.
func _arena() -> Array[String]:
	var rows: Array[String] = []
	for y: int in 9:
		var row: String = ""
		for x: int in 30:
			if x == 0 or y == 0 or x == 29 or y == 8:
				row += "#"
			elif Vector2i(x, y) == Vector2i(3, 4):
				row += "P"
			elif Vector2i(x, y) == Vector2i(27, 7):
				row += "O"
			else:
				row += "."
		rows.append(row)
	return rows


func _start(invulnerable: bool = true, rows: Array[String] = []) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(rows if not rows.is_empty() else _arena())
	_level.place_sleepers = false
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


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _runner.await_input_processed()
	await _ticks(2)


func test_kit_level_starts_with_two_weapons_and_the_starting_kit() -> void:
	await _start()
	assert_str(_level.player.armament.weapon_in(0).id).is_equal(GameData.player().primary_weapon)
	assert_str(_level.player.armament.weapon_in(1).id).is_equal(GameData.player().secondary_weapon)
	await _ticks(2)
	assert_str(_level.hud().kit_text()).is_equal("STIM 2   GRENADE 2")


## Draft 40: 1 and 2 pick the weapon.
func test_kit_number_keys_swap_weapons_with_a_cue() -> void:
	await _start()
	await _press("weapon_2")
	assert_int(_level.player.armament.active).is_equal(1)
	assert_str(_level.hud().weapon_text()).is_equal("2  SHOTGUN")
	assert_int(_cues.count(&"weapon_swap")).is_equal(1)
	await _press("weapon_1")
	assert_str(_level.hud().weapon_text()).is_equal("1  RIFLE")
	assert_int(_cues.count(&"weapon_swap")).is_equal(2)


func test_kit_number_key_for_an_empty_slot_is_refused() -> void:
	await _start()
	_level.player.armament.set_weapon(1, null)
	await _press("weapon_2")
	assert_int(_level.player.armament.active).is_equal(0)
	assert_array(_cues).contains([&"kit_deny"])
	assert_array(_cues).not_contains([&"weapon_swap"])


func test_kit_q_heals_and_spends_a_stim() -> void:
	await _start()
	_level.player.state.health = 50.0
	await _press("stim")
	assert_array(_cues).contains([&"stim_use"])
	assert_int(_level.consumables.stims).is_equal(1)
	await _ticks(70)
	assert_float(_level.player.state.health).is_equal_approx(90.0, 0.5)
	assert_str(_level.hud().kit_text()).starts_with("STIM 1")


func test_kit_q_at_full_health_is_refused_with_the_deny_cue() -> void:
	await _start()
	await _press("stim")
	assert_array(_cues).contains([&"kit_deny"])
	assert_array(_cues).not_contains([&"stim_use"])
	assert_int(_level.consumables.stims).is_equal(2)


func test_kit_g_throws_a_grenade_that_kills_a_pack() -> void:
	await _start()
	_level.player.aim = Vector2.RIGHT
	var landing: Vector2 = _level.player.position + Vector2(_level.kit.def.grenade_range, 0)
	await _press("grenade")
	assert_array(_cues).contains([&"grenade_throw"])
	assert_int(_level.consumables.grenades).is_equal(1)
	# The pack arrives just before the burst, so it cannot wander out of reach.
	await _ticks(50)
	for offset: Vector2 in [Vector2(0, 0), Vector2(20, 10), Vector2(-15, -20), Vector2(10, -30)]:
		_level.spawn_enemy(landing + offset, "swarmer", false)
	await _ticks(20)
	assert_array(_cues).contains([&"grenade_blast"])
	assert_int(_level.swarm.count).is_equal(0)


func test_kit_grenade_at_your_feet_hurts_you() -> void:
	await _start(false)
	_level.kit.throw_grenade(_level.player.position, _level.player.position, _level.grid)
	await _ticks(70)
	var expected: float = GameData.player().max_health - _level.kit.def.grenade_player_damage
	assert_float(_level.player.state.health).is_equal(expected)


func test_kit_run_log_says_what_hurt_you_and_which_gun_you_held() -> void:
	await _start(false)
	_level.kit.throw_grenade(_level.player.position, _level.player.position, _level.grid)
	await _ticks(70)
	_level.abandon()
	var row: Dictionary = _level.log_row_now()
	assert_str(str(row["damage_taken"])).starts_with("grenade:")
	assert_str(str(row["gun_seconds"])).starts_with(GameData.player().primary_weapon + ":")
	assert_int(row["grenades_used"]).is_equal(1)


func test_kit_grenade_breaks_a_crate_in_reach() -> void:
	var rows: Array[String] = _arena()
	rows[4] = rows[4].substr(0, 10) + "C" + rows[4].substr(11)
	await _start(true, rows)
	var crate_at: Vector2 = RoomGrid.cell_center(Vector2i(10, 4))
	_level.kit.throw_grenade(_level.player.position, crate_at, _level.grid)
	await _ticks(70)
	assert_array(_cues).contains([&"container_break"])


func test_kit_g_with_none_left_is_refused() -> void:
	await _start()
	_level.consumables.grenades = 0
	await _press("grenade")
	assert_array(_cues).contains([&"kit_deny"])
	assert_int(_level.kit.grenades.count()).is_equal(0)


func test_kit_full_stims_leave_a_stim_on_the_ground_until_one_is_used() -> void:
	await _start()
	_level.consumables.add_stims(99)
	var full: int = _level.consumables.stims
	_level.loot.ground.add_piece(_level.player.position + Vector2(24, 0), "stim", 1)
	await _ticks(30)
	assert_int(_level.loot.ground.count).is_equal(1)
	_level.player.state.health = 50.0
	await _press("stim")
	await _ticks(40)
	assert_int(_level.loot.ground.count).is_equal(0)
	assert_int(_level.consumables.stims).is_equal(full)
	assert_array(_cues).contains([&"pickup_power"])


## Draft 29: a stim pulses the screen blue, like the red hit flash.
func test_kit_stim_pulses_the_screen_blue() -> void:
	await _start()
	_level.feel.stim_flash_time = 5.0
	# Losing the health flashes red, and at a fast frame rate it is not over yet.
	_level.feel.hurt_flash_time = 0.0
	_level.player.state.health = 50.0
	await _press("stim")
	await get_tree().process_frame
	await get_tree().process_frame
	var colour: Color = _level.hud().flash_colour()
	assert_float(colour.a).is_greater(0.0)
	assert_float(colour.b).is_greater(colour.r)


func test_kit_refused_stim_does_not_pulse() -> void:
	await _start()
	_level.feel.stim_flash_time = 5.0
	await _press("stim")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(_level.hud().flash_colour().a).is_equal(0.0)


func test_kit_rpg_rocket_bursts_on_a_pack_and_kills_it() -> void:
	await _start()
	_level.player.armament.set_weapon(0, GameData.weapon("rpg"))
	_level.player.aim = Vector2.RIGHT
	var ahead: Vector2 = _level.player.position + Vector2(200, 0)
	for offset: Vector2 in [Vector2(0, 0), Vector2(30, 20), Vector2(30, -20), Vector2(50, 0)]:
		_level.spawn_enemy(ahead + offset, "swarmer", false)
	_runner.simulate_action_press("fire")
	await _ticks(2)
	_runner.simulate_action_release("fire")
	await _ticks(60)
	assert_array(_cues).contains([&"rpg_shot", &"rocket_blast"])
	assert_int(_level.swarm.count).is_equal(0)


func test_kit_rpg_rocket_at_close_range_hurts_you() -> void:
	await _start(false)
	_level.player.armament.set_weapon(0, GameData.weapon("rpg"))
	# The wall is about 80 px to the left, well inside the blast.
	_level.player.aim = Vector2.LEFT
	var before: float = _level.player.state.health
	_runner.simulate_action_press("fire")
	await _ticks(2)
	_runner.simulate_action_release("fire")
	await _ticks(20)
	assert_array(_cues).contains([&"rocket_blast"])
	assert_float(_level.player.state.health).is_less(before)


## Draft 36: one tap of fire sends the whole volley of four.
func test_kit_rpg_tap_fires_a_volley_of_four() -> void:
	await _start()
	_level.player.armament.set_weapon(0, GameData.weapon("rpg"))
	_level.player.aim = Vector2.RIGHT
	_runner.simulate_action_press("fire")
	await _ticks(2)
	_runner.simulate_action_release("fire")
	await _ticks(60)
	assert_int(_cues.count(&"rpg_shot")).is_equal(4)
