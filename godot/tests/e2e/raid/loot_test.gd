extends GdUnitTestSuite
## Player-facing loot flows in the raid: kills burst into loot, the magnet
## pulls it in with no input but moving, the HUD counts it, and death loses it.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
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
	for action: String in ["move_right", "move_left"]:
		Input.action_release(action)


func _start(invulnerable: bool = true) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(CORRIDOR)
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


## Kills a brute (bits plus two item rolls) right next to the player.
func _kill_brute_by_player() -> void:
	var at: Vector2 = _level.player.position + Vector2(40, 0)
	var i: int = _level.spawn_enemy(at, "brute", false)
	_level.swarm.damage(i, 99999.0, Vector2.RIGHT)
	await _ticks(2)


func test_loot_kill_bursts_and_magnet_fills_the_hud() -> void:
	await _start()
	await _kill_brute_by_player()
	assert_array(_cues).contains([&"loot_burst"])
	await _ticks(90)
	assert_array(_cues).contains([&"pickup_bits"])
	assert_int(_level.loot.haul.bits).is_greater(0)
	assert_str(_level.hud().haul_text()).contains("BITS %d" % _level.loot.haul.bits)


func test_loot_far_from_player_stays_on_the_ground() -> void:
	await _start()
	_level.loot.drop_from("nest", RoomGrid.cell_center(Vector2i(20, 2)), 50.0)
	await _ticks(60)
	assert_int(_level.loot.ground.count).is_greater(0)
	assert_bool(_level.loot.haul.is_empty()).is_true()


func test_loot_walking_into_loot_collects_it() -> void:
	await _start()
	_level.loot.drop_from("nest", RoomGrid.cell_center(Vector2i(14, 2)), 50.0)
	_runner.simulate_action_press("move_right")
	await _ticks(150)
	_runner.simulate_action_release("move_right")
	await _ticks(30)
	assert_int(_level.loot.haul_value()).is_greater(0)


func test_loot_ground_view_draws_pieces_and_beams() -> void:
	await _start()
	var at: Vector2 = RoomGrid.cell_center(Vector2i(20, 2))
	_level.loot.ground.add_piece(at, "gyro_core", 1)
	_level.loot.ground.add_piece(at + Vector2(30, 0), "bits", 5)
	await get_tree().process_frame
	await get_tree().process_frame
	var view: GroundLootView = _level.get_node("Loot").view()
	assert_int(view.beams_drawn(_level.loot.ground)).is_equal(1)


func test_loot_death_loses_the_haul_on_the_run_end_panel() -> void:
	await _start(false)
	_level.loot.haul.add_bits(30)
	_level.loot.haul.add_item("gyro_core", 1)
	_level.player.take_hit(99999.0)
	await _ticks(3)
	assert_bool(_level.loot.haul.is_empty()).is_true()
	assert_str(_level.hud().run_end_text()).contains("LOST  30 bits, 1 items")


func test_loot_extraction_lists_the_haul() -> void:
	await _start()
	_level.loot.haul.add_bits(30)
	_level.loot.haul.add_item("gyro_core", 2)
	_level.player.position = RoomGrid.cell_center(Vector2i(25, 2))
	await _ticks(roundi((_level.raid_def.pod_seconds + 0.5) * 60.0))
	assert_str(_level.hud().run_end_text()).contains("Gyro core x2")


func test_loot_hud_haul_counts_items_not_bits() -> void:
	await _start()
	_level.loot.haul.add_bits(30)
	_level.loot.haul.add_item("gyro_core", 2)
	for i: int in 3:
		await get_tree().process_frame
	var items: int = GameData.catalog().item("gyro_core").recycle_bits * 2
	assert_str(_level.hud().haul_text()).is_equal("BITS 30  HAUL %d" % items)


func test_loot_pixels_brute_kill_counts_up_one_by_one() -> void:
	await _start()
	await _kill_brute_by_player()
	var steps: int = 0
	var last: int = _level.loot.haul.bits
	for k: int in 120:
		await _ticks(1)
		var now: int = _level.loot.haul.bits
		if now > last:
			steps += 1
		last = now
	assert_int(_level.loot.haul.bits).is_greater_equal(GameData.catalog().table("brute").bits_min)
	assert_int(steps).is_greater(1)
	assert_array(_cues).contains([&"pickup_bits"])


func test_loot_bit_pixels_are_drawn_under_the_item_loot() -> void:
	await _start()
	var at: Vector2 = RoomGrid.cell_center(Vector2i(20, 2))
	_level.loot.ground.add_piece(at, "bits", 7)
	await get_tree().process_frame
	await get_tree().process_frame
	var layer: LootLayer = _level.get_node("Loot")
	assert_int(layer.grain_view().pixels_drawn()).is_equal(7)
	assert_int(layer.grain_view().get_index()).is_less(layer.view().get_index())


func test_loot_death_logs_zero_carried_out_and_the_loss() -> void:
	await _start(false)
	_level.loot.haul.add_bits(30)
	_level.loot.haul.add_item("gyro_core", 1)
	var worth: int = 30 + GameData.catalog().item("gyro_core").recycle_bits
	_level.player.take_hit(99999.0)
	await _ticks(3)
	var row: Dictionary = _level.log_row_now()
	assert_int(row["loot_value"]).is_equal(0)
	assert_int(row["loot_lost"]).is_equal(worth)


func test_loot_extraction_logs_the_value_carried_out() -> void:
	await _start()
	_level.loot.haul.add_bits(30)
	_level.loot.haul.add_item("gyro_core", 2)
	_level.player.position = RoomGrid.cell_center(Vector2i(25, 2))
	await _ticks(roundi((_level.raid_def.pod_seconds + 0.5) * 60.0))
	var row: Dictionary = _level.log_row_now()
	assert_int(row["loot_value"]).is_equal(
		30 + GameData.catalog().item("gyro_core").recycle_bits * 2
	)
	assert_int(row["loot_lost"]).is_equal(0)
	assert_str(_level.hud().run_end_text()).contains("Bits  30")
