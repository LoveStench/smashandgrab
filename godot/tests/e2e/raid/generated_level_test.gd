extends GdUnitTestSuite
## A raid on a generated level (Stage 4 plan): built from the session's hulk
## with its difficulty, the quest item on the floor of its room, vents that
## stop the player (their grates drawn over the swarm), a bit door that opens
## for bits (and its cue). The test level stays the default. The hulk picker
## after a raid is part of the game flow now (tests/e2e/flow).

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
			DifficultyDef.of_danger(70),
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


## Draft 40: every raid starts cold; the hulk's difficulty sets the enemies.
func test_generated_level_starts_cold_with_the_hulks_difficulty() -> void:
	await _start()
	assert_float(_level.run.threat.value).is_less(1.0)
	assert_object(_level.run.difficulty).is_same(Session.hulk.difficulty)


## Draft 68: an infested hulk says so as you step in, and the log keeps it.
func test_generated_level_infested_hulk_says_so() -> void:
	await _start()
	_level.level.hulk.infestation = "spitters"
	_cues.clear()
	_level._greet()
	assert_array(_cues).contains([&"infested"])
	_level.run.died("swarm")
	await _ticks(3)
	assert_str(_level.log_row_now()["infestation"]).is_equal("spitters")


func test_generated_level_plain_hulk_says_nothing() -> void:
	await _start()
	assert_array(_cues).not_contains([&"infested"])


func test_generated_level_life_pods_are_set_into_walls() -> void:
	await _start()
	assert_int(_level.run.pods.positions.size()).is_greater_equal(2)
	for facing: Vector2 in _level.run.pods.facings:
		assert_bool(facing != Vector2.ZERO).is_true()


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


func test_generated_level_run_log_names_the_hulk() -> void:
	await _start(false)
	_level.player.take_hit(100000.0)
	await _ticks(5)
	var row: Dictionary = _level.log_row_now()
	assert_str(str(row["level"])).is_equal("Test Hulk")
	assert_str(str(row["difficulty"])).is_equal(Session.hulk.difficulty.name)


func test_test_level_is_still_the_default() -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.place_sleepers = false
	_level.write_run_log = false
	_runner = scene_runner(_level)
	await _ticks(2)
	assert_object(_level.level).is_null()
	assert_int(_level.grid.width).is_equal(TestLevel.ROWS[0].length())


## Draft 41: the hulk's difficulty decides who comes, and what can drop.
func _start_at(difficulty_id: String) -> void:
	Session.hulk = _test_hulk()
	for def: DifficultyDef in Session.level_content().difficulties:
		if def.id == difficulty_id:
			Session.hulk.difficulty = def
	_level = auto_free(LEVEL.instantiate())
	_level.generated = true
	_level.invulnerable = true
	_level.write_run_log = false
	_runner = scene_runner(_level)
	await _ticks(2)


func _kinds_after_a_hot_minute() -> Dictionary[String, int]:
	_level.run.threat.value = 100.0
	_level.run.threat.lock()
	for k: int in 12:
		_level._spawn_arrivals(5.0)
	var kinds: Dictionary[String, int] = { }
	for i: int in _level.swarm.count:
		var id: String = _level.swarm.def_of(i).id
		kinds[id] = kinds.get(id, 0) + 1
	return kinds


func test_generated_easy_hulk_sends_only_swarmers_and_drifters() -> void:
	await _start_at("easy")
	var kinds: Dictionary[String, int] = _kinds_after_a_hot_minute()
	kinds.erase("nest")
	# Draft 87: a wave's captain is a bigger one of the hulk's own.
	kinds.erase(Captain.ID)
	assert_array(["swarmer", "drifter"]).contains([_level.run.difficulty.captain])
	for id: String in kinds:
		assert_array(["swarmer", "drifter"]).contains([id])
	assert_int(_level.loot.roller.top_tier).is_equal(Rarity.RARE)


func test_generated_good_luck_hulk_has_elites_and_brute_led_packs() -> void:
	await _start_at("good_luck")
	var leader: int = _level.swarm.index_of_id(_level.director.packs.members[0][0])
	assert_str(_level.swarm.def_of(leader).id).is_equal("brute")
	var kinds: Dictionary[String, int] = _kinds_after_a_hot_minute()
	assert_int(kinds.get("elite_swarmer", 0)).is_greater(0)
	assert_int(_level.loot.roller.top_tier).is_equal(Rarity.PRISMATIC)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(_level.swarm_view().drawn(_level.type_of("elite_swarmer"))).is_greater(0)


func test_generated_blueprint_drop_plays_its_cue_and_says_so() -> void:
	await _start_at("easy")
	_level.loot.roller.lucky_chance = 0.0
	while _level.loot.blueprints_at.is_empty():
		_level.loot.drop_from("terminal", _level.player.position + Vector2(200, 0), 50.0)
	await _ticks(3)
	assert_array(_cues).contains([&"blueprint_drop"])
	assert_str(_level.hud()._message.text).starts_with("BLUEPRINT: ")


func test_generated_lucky_drop_plays_its_cue_and_says_so() -> void:
	await _start_at("easy")
	_level.loot.roller.lucky_chance = 1.0
	_level.loot.roller.top_tier = Rarity.COMMON
	for k: int in 40:
		_level.loot.drop_from("crate", _level.player.position + Vector2(200, 0), 100.0)
	await _ticks(3)
	assert_array(_cues).contains([&"lucky_drop"])
	assert_str(_level.hud()._message.text).is_equal("LUCKY DROP")
