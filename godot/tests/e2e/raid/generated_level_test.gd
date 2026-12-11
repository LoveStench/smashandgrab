extends GdUnitTestSuite
## A raid on a generated level (Stage 4 plan): built from the session's hulk
## with its base threat, the quest item on the floor of its room, vents that
## stop the player (their grates drawn over the swarm), a bit door that opens
## for bits (and its cue), and the hulk picker after the raid (and its cue).
## The test level stays the default.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel
var _restarts: int = 0


func before_test() -> void:
	_cues.clear()
	_restarts = 0
	Session.reset()
	Session.offer_seed = 4242
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)
	Session.reset()


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## A small Industrial and Flesh hulk whose level has a vault and the quest room.
func _test_hulk() -> HulkDef:
	var content: LevelContent = Session.level_content()
	for s: int in range(100, 300):
		var hulk := HulkDef.make(
			"Test Hulk",
			PackedStringArray(["industrial", "flesh"]),
			Vector2i(5, 4),
			30,
			s,
		)
		var level: GeneratedLevel = LevelGenerator.generate(content, hulk)
		if (
			level.vault.x >= 0 and not level.quest_items.is_empty()
			and not level.vent_cells.is_empty()
		):
			return hulk
	return null


func _start(invulnerable: bool = true) -> void:
	Session.hulk = _test_hulk()
	_level = auto_free(LEVEL.instantiate())
	_level.generated = true
	_level.place_sleepers = false
	_level.invulnerable = invulnerable
	_level.write_run_log = false
	_level.restart_on_interact = false
	_runner = scene_runner(_level)
	await _ticks(2)
	_level.restart_requested.connect(
		func() -> void:
			_restarts += 1,
	)


func _press(action: String) -> void:
	_runner.simulate_action_pressed(action)
	await _ticks(2)


## Stands the player on open floor beside bit door 0.
func _beside_bit_door() -> void:
	var grid: RoomGrid = _level.grid
	for cell: Vector2i in _level.bit_doors.cells(0):
		for step: Vector2i in FlowField.ORTHOGONALS:
			var next: Vector2i = cell + step
			if not grid.is_solid(next) and not grid.is_gap(next) and not grid.is_vent(next):
				_level.player.position = RoomGrid.cell_center(next)
				return


func test_generated_level_builds_from_the_session_hulk() -> void:
	await _start()
	assert_object(_level.level).is_not_null()
	assert_object(_level.level.hulk).is_same(Session.hulk)
	assert_int(_level.grid.width).is_equal(Session.hulk.width_slots * ChunkDef.SLOT)


func test_generated_level_threat_starts_at_base_threat() -> void:
	await _start()
	assert_float(_level.run.threat.value).is_equal_approx(30.0, 0.5)


func test_generated_level_player_starts_in_the_dock() -> void:
	await _start()
	var slot: Vector2i = GeneratedLevel.slot_of(RoomGrid.world_to_cell(_level.player.position))
	assert_vector(slot).is_equal(_level.level.dock)


func test_generated_level_quest_item_can_be_picked_up() -> void:
	await _start()
	var cell: Vector2i = _level.level.quest_items.keys()[0]
	_level.player.position = RoomGrid.cell_center(cell)
	await _ticks(60)
	assert_int(_level.loot.haul.item_count()).is_greater(0)


func test_generated_level_vents_block_the_player_only() -> void:
	await _start()
	for cell: Vector2i in _level.layout.vent_cells:
		assert_bool(_level.grid.is_vent(cell)).is_true()
		assert_bool(_level.grid.blocks(cell, true)).is_false()
		assert_int(_level.grid.player_mask()[cell.y * _level.grid.width + cell.x]).is_equal(1)


func test_generated_level_vent_grates_draw_over_the_swarm() -> void:
	await _start()
	var vents: int = _level.get_node("Vents").get_index()
	assert_int(vents).is_greater(_level.get_node("Swarm").get_index())
	assert_int(vents).is_greater(_level.get_node("Howlers").get_index())
	assert_int(vents).is_less(_level.get_node("Player").get_index())


func test_generated_level_bit_door_opens_for_bits() -> void:
	await _start()
	_level.loot.haul.add_bits(100)
	_beside_bit_door()
	await _ticks(2)
	await _press("interact")
	var price: int = _level.bit_doors.price
	assert_bool(_level.bit_doors.is_open(0)).is_true()
	assert_int(_level.loot.haul.bits).is_equal(100 - price)
	assert_int(_level.loot.bits_spent).is_equal(price)
	assert_array(_cues).contains([&"bit_door_open"])


func test_generated_level_bit_door_short_of_bits_denies() -> void:
	await _start()
	_beside_bit_door()
	await _ticks(2)
	await _press("interact")
	assert_bool(_level.bit_doors.is_open(0)).is_false()
	assert_array(_cues).contains([&"kit_deny"])


func test_generated_level_death_offers_the_hulk_picker() -> void:
	await _start(false)
	_level.player.take_hit(100000.0)
	await _ticks(5)
	assert_str(_level.hud().run_end_text()).contains("E  choose a hulk")
	await _press("interact")
	assert_object(_level.hulk_picker()).is_not_null()
	assert_int(_restarts).is_equal(0)


func test_generated_level_hulk_picker_fills_the_screen() -> void:
	await _start(false)
	var picker: HulkPicker = _level.open_hulk_picker()
	await _ticks(2)
	assert_vector(picker.size).is_equal(picker.get_viewport_rect().size)


func test_generated_level_hulk_picker_cards_fit_at_960x540() -> void:
	await _start(false)
	var picker: HulkPicker = _level.open_hulk_picker()
	picker.size = Vector2(960, 540)
	var screen := Rect2(Vector2.ZERO, picker.size)
	for i: int in picker.hulks.size():
		assert_bool(screen.encloses(picker.card_rect(i))).is_true()


func test_generated_level_picking_a_hulk_restarts_on_it() -> void:
	await _start(false)
	_level.player.take_hit(100000.0)
	await _ticks(5)
	await _press("interact")
	var offer: Array[HulkDef] = _level.hulk_picker().hulks
	await _press("pick_hulk_2")
	assert_object(Session.hulk).is_same(offer[1])
	assert_int(_restarts).is_equal(1)
	assert_array(_cues).contains([&"hulk_select"])


func test_generated_level_launch_offers_the_hulk_picker() -> void:
	await _start()
	_level.raid_def.pod_seconds = 1.0
	_level.player.position = _level.layout.pods[0]
	await _ticks(70)
	await _press("interact")
	_level.pod_screen().try_launch()
	await _ticks(2)
	assert_object(_level.hulk_picker()).is_not_null()
	assert_bool(_level.pod_screen().visible).is_false()


func test_generated_level_run_log_names_the_hulk() -> void:
	await _start(false)
	_level.player.take_hit(100000.0)
	await _ticks(5)
	var row: Dictionary = _level.log_row_now()
	assert_str(str(row["level"])).is_equal("Test Hulk")
	assert_int(int(row["base_threat"])).is_equal(30)


func test_test_level_is_still_the_default() -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.place_sleepers = false
	_level.write_run_log = false
	_runner = scene_runner(_level)
	await _ticks(2)
	assert_object(_level.level).is_null()
	assert_int(_level.grid.width).is_equal(TestLevel.ROWS[0].length())
