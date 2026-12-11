extends GdUnitTestSuite
## Vending machines in the raid level (Draft 21): E in reach buys one,
## holding E repeats, short of bits plays the deny cue and spends nothing,
## out of reach does nothing, a machine is solid, and the run log row
## carries the bits spent.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
## Ammo machine at (6,3)-(6,4); the player starts at (5,4), 16 px from it.
const MACHINE := Vector2i(6, 3)

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Input.action_release("interact")


func _arena() -> Array[String]:
	var rows: Array[String] = []
	for y: int in 9:
		var row: String = ""
		for x: int in 30:
			var cell := Vector2i(x, y)
			if x == 0 or y == 0 or x == 29 or y == 8:
				row += "#"
			elif cell == Vector2i(5, 4):
				row += "P"
			elif cell == MACHINE or cell == MACHINE + Vector2i(0, 1):
				row += "A"
			elif cell == Vector2i(27, 7):
				row += "O"
			else:
				row += "."
		rows.append(row)
	return rows


func _start(bits: int) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(_arena())
	_level.place_sleepers = false
	_level.invulnerable = true
	_level.write_run_log = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)
	# A raid starts with a full ammo pool (kit playtest cap); leave room to buy.
	_level.player.armament.ammo = 100
	_level.loot.haul.add_bits(bits)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## The HUD and views update per drawn frame, not per physics tick.
func _frames() -> void:
	await _ticks(2)
	for i: int in 3:
		await get_tree().process_frame


func _tap_interact() -> void:
	Input.action_press("interact")
	await _ticks(2)
	Input.action_release("interact")
	await _ticks(2)


func test_vending_press_in_reach_buys_one() -> void:
	await _start(50)
	var ammo: int = _level.player.armament.ammo
	await _tap_interact()
	assert_int(_level.loot.haul.bits).is_equal(30)
	assert_int(_level.player.armament.ammo).is_equal(
		ammo + roundi(GameData.catalog().item("ammo_box").power)
	)
	assert_array(_cues).contains([&"vend_buy"])
	await _frames()
	assert_str(_level.hud().haul_text()).starts_with("BITS 30")


func test_vending_hold_buys_repeatedly_at_the_set_rate() -> void:
	await _start(200)
	Input.action_press("interact")
	# 1.05 s held: the press, then 0.4, 0.7, 1.0 s.
	await _ticks(63)
	Input.action_release("interact")
	assert_int(_level.loot.haul.bits).is_equal(200 - 4 * 20)
	assert_int(_cues.count(&"vend_buy")).is_equal(4)


func test_vending_short_of_bits_denies_and_spends_nothing() -> void:
	await _start(19)
	var ammo: int = _level.player.armament.ammo
	await _tap_interact()
	assert_int(_level.loot.haul.bits).is_equal(19)
	assert_int(_level.player.armament.ammo).is_equal(ammo)
	assert_array(_cues).contains([&"kit_deny"])
	assert_array(_cues).not_contains([&"vend_buy"])


func test_vending_out_of_reach_does_nothing() -> void:
	await _start(50)
	_level.player.position = RoomGrid.cell_center(Vector2i(15, 4))
	await _ticks(2)
	await _tap_interact()
	assert_int(_level.loot.haul.bits).is_equal(50)
	assert_array(_cues).not_contains([&"vend_buy", &"kit_deny"])


func test_vending_machine_is_solid() -> void:
	await _start(0)
	assert_bool(_level.grid.is_solid(MACHINE)).is_true()
	assert_bool(_level.grid.is_solid(MACHINE + Vector2i(0, 1))).is_true()
	_runner.simulate_action_press("move_right")
	await _ticks(40)
	_runner.simulate_action_release("move_right")
	assert_float(_level.player.position.x).is_less(MACHINE.x * RoomGrid.TILE)


func test_vending_view_shows_prompt_and_affordability() -> void:
	await _start(10)
	await _frames()
	var view: VendingView = _level.get_node("Vending")
	assert_int(view.prompt_shown()).is_equal(0)
	assert_bool(view.is_affordable(0)).is_false()
	_level.loot.haul.add_bits(10)
	await _frames()
	assert_bool(view.is_affordable(0)).is_true()
	_level.player.position = RoomGrid.cell_center(Vector2i(15, 4))
	await _frames()
	assert_int(view.prompt_shown()).is_equal(-1)


func test_vending_run_log_row_carries_bits_spent() -> void:
	await _start(100)
	await _tap_interact()
	var row: Dictionary = _level.run.log_row(0, _level.player.armament, _level.loot.bits_spent)
	assert_int(row["bits_spent"]).is_equal(20)
