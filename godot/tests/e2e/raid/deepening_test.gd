extends GdUnitTestSuite
## Monster parts and the Deepenings in a raid (Draft 59): parts drop with a cue
## and are picked up; packs get two leaders; a broken nest wakes a pack as
## elites; creatures are tougher; brutes can be elite; the follower comes once.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _runner: GdUnitSceneRunner
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## The Good Luck! hulk's difficulty at ritual level `level`.
func _deep(level: int) -> DifficultyDef:
	return RitualRules.deepened(
		GameData.rituals(),
		DifficultyDef.find(GameData.level_content().difficulties, "good_luck"),
		level,
	)


## A 60x24 hall: the player at the left, a pack that walks at the right.
func _start(difficulty: DifficultyDef, packs: bool = false, arrivals: bool = false) -> void:
	var rows := PackedStringArray()
	for y: int in 24:
		var row: String = ""
		for x: int in 60:
			var edge: bool = x == 0 or y == 0 or x == 59 or y == 23
			var at := Vector2i(x, y)
			if edge:
				row += "#"
			elif at == Vector2i(3, 12):
				row += "P"
			elif packs and at == Vector2i(48, 12):
				row += "K"
			elif packs and at == Vector2i(48, 18):
				row += "k"
			else:
				row += "."
		rows.append(row)
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = rows
	_level.place_sleepers = packs
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = arrivals
	_level.restart_on_interact = false
	_level.difficulty_override = difficulty
	_runner = scene_runner(_level)
	await _ticks(2)


func _kill(creature: String, cell: Vector2i) -> void:
	var i: int = _level.spawn_enemy(RoomGrid.cell_center(cell), creature, false)
	_level.swarm.damage(i, 99999.0, Vector2.RIGHT)
	await _ticks(2)


func _of(creature: String) -> Array[int]:
	var found: Array[int] = []
	for i: int in _level.swarm.count:
		if _level.swarm.def_of(i).id == creature:
			found.append(i)
	return found


func test_part_drops_from_a_nest_with_its_cue_and_is_picked_up() -> void:
	await _start(_deep(0))
	for k: int in 12:
		await _kill("nest", Vector2i(8, 12))
	assert_array(_cues).contains([&"part_drop"])
	_level.player.position = RoomGrid.cell_center(Vector2i(8, 12))
	await _ticks(120)
	assert_int(_level.loot.haul.count_of_kind("monster_part", _level.loot.catalog)).is_greater(0)


func test_part_on_a_full_floor_goes_straight_to_you() -> void:
	await _start(_deep(0))
	var ground: GroundLoot = _level.loot.ground
	for k: int in ground.capacity:
		ground.add_piece(RoomGrid.cell_center(Vector2i(40, 6)), "star_pearl", 1, true)
	_level.loot.drop_part("rust_king", RoomGrid.cell_center(Vector2i(40, 12)))
	assert_int(int(_level.loot.haul.items.get("rust_king", 0))).is_equal(1)


func test_second_deepening_packs_have_two_leaders_and_no_more_bodies() -> void:
	await _start(_deep(4), true)
	var size: int = _level.swarm.count
	assert_int(_of("brute").size()).is_equal(1)
	await _start(_deep(6), true)
	assert_int(_of("brute").size()).is_equal(2)
	assert_int(_level.swarm.count).is_equal(size)
	var two: Array[int] = _of("brute")
	var apart: float = _level.swarm.positions[two[0]].distance_to(_level.swarm.positions[two[1]])
	assert_float(apart).is_greater(39.0)


func test_third_deepening_creatures_are_tougher() -> void:
	await _start(_deep(7))
	var i: int = _level.spawn_enemy(Vector2(900, 380), "brute", false)
	assert_float(_level.swarm.health[i]).is_equal_approx(400.0 * 1.15, 0.1)


func test_fourth_deepening_a_broken_nest_wakes_the_pack_as_elites() -> void:
	await _start(_deep(8), true)
	var size: int = _level.swarm.count
	assert_int(_level.swarm.awake_count()).is_equal(0)
	await _kill("nest", Vector2i(30, 6))
	assert_array(_cues).contains([&"nest_answered"])
	assert_int(_level.swarm.count).is_equal(size)
	assert_int(_level.swarm.awake_count()).is_equal(size)
	assert_int(_of("elite_swarmer").size()).is_greater(0)


func test_before_the_fourth_deepening_a_broken_nest_wakes_nobody() -> void:
	await _start(_deep(7), true)
	await _kill("nest", Vector2i(30, 3))
	assert_array(_cues).not_contains([&"nest_answered"])


func test_fifth_deepening_brutes_can_be_elite() -> void:
	await _start(_deep(8))
	assert_bool(_level._type_of.has("elite_brute")).is_false()
	await _start(_deep(9))
	var i: int = _level.spawn_enemy(Vector2(900, 380), "elite_brute", false)
	assert_bool(_level.swarm.def_of(i).elite).is_true()
	await _ticks(3)


func test_sixth_deepening_the_follower_comes_once() -> void:
	await _start(_deep(10), false, true)
	assert_int(_of("follower").size()).is_equal(0)
	_level.run.seconds = _level.raid_def.stalker_after_seconds
	await _ticks(3)
	assert_int(_of("follower").size()).is_equal(1)
	assert_array(_cues).contains([&"follower_arrive"])
	_level.swarm.damage(_of("follower")[0], 99999.0, Vector2.RIGHT)
	await _ticks(20)
	assert_int(_of("follower").size()).is_equal(0)


func test_follower_marks_the_floor_and_blinks_with_cues() -> void:
	await _start(_deep(10))
	var i: int = _level.spawn_enemy(RoomGrid.cell_center(Vector2i(50, 12)), "follower", true)
	_level.swarm.ability_timer[i] = _level.swarm.def_of(i).blink_interval
	await _ticks(3)
	assert_array(_cues).contains([&"follower_mark"])
	assert_int(_level.rig.fx.count()).is_greater(0)
	await _ticks(60)
	assert_array(_cues).contains([&"follower_blink"])


func test_run_log_row_has_the_ritual_level_and_parts() -> void:
	await _start(_deep(0))
	_level.loot.haul.add_item("rust_finger", 3)
	_level.invulnerable = false
	_level.player.state.health = 0.5
	_level._hurt(99.0, "swarm")
	await _ticks(3)
	var row: Dictionary = _level.log_row_now()
	assert_array([row["ritual_level"], row["parts"]]).is_equal([0, 3])
