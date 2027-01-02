extends GdUnitTestSuite
## Where the hulk's prize stands (Draft 68): every hulk on offer keeps the one
## it showed, and every level has a place for it that you can walk to.

const SWEEP := 60

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()


func _offer(k: int) -> Array[HulkDef]:
	var profile := Profile.new()
	profile.offer_seed = 500 + k
	profile.offer_window = k
	profile.event_window = k
	return HulkOffer.roll(_content, GameData.offer(), GameData.rituals(), profile)


func test_prize_spot_every_hulk_on_offer_holds_one_from_its_biomes() -> void:
	for k: int in SWEEP:
		for hulk: HulkDef in _offer(k):
			var prize: PrizeDef = _content.prizes.prizes.get(hulk.prize)
			assert_object(prize).is_not_null()
			assert_bool(hulk.has_biome(prize.biome)).is_true()


func test_prize_spot_offer_shows_every_prize_over_time() -> void:
	var seen: Dictionary[String, bool] = { }
	for k: int in SWEEP:
		for hulk: HulkDef in _offer(k):
			seen[hulk.prize] = true
	assert_int(seen.size()).is_equal(_content.prizes.prizes.size())


func test_prize_spot_launch_keeps_the_prize_shown() -> void:
	for hulk: HulkDef in _offer(3):
		assert_str(hulk.for_launch(1).prize).is_equal(hulk.prize)
		assert_str(hulk.for_launch(2).prize).is_equal(hulk.prize)


func test_prize_spot_sweep_is_in_its_biome_reachable_and_clear() -> void:
	for k: int in SWEEP:
		var hulk: HulkDef = _offer(k)[k % 4].for_launch(k)
		var level: GeneratedLevel = LevelGenerator.generate(_content, hulk)
		assert_array(level.problems).is_empty()
		var cell: Vector2i = level.prize_cell
		assert_str(level.biome_at(cell)).is_equal(_content.prizes.prizes[hulk.prize].biome)
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				assert_str(".S").contains(level.char_at(cell + Vector2i(x, y)))


func test_prize_spot_blocked_middle_seals_nothing_off() -> void:
	for k: int in 20:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _offer(k)[0].for_launch(k))
		level.set_char(level.prize_cell, "#")
		level.hulk = null
		assert_array(LevelCheck.problems(level)).is_empty()


func test_prize_spot_gates_are_the_open_tiles_on_the_rooms_edge() -> void:
	for k: int in 20:
		var level: GeneratedLevel = LevelGenerator.generate(_content, _offer(k)[1].for_launch(k))
		var box: Rect2i = PrizeSpot.room_box(level, GeneratedLevel.slot_of(level.prize_cell))
		assert_bool(box.has_point(level.prize_cell)).is_true()
		assert_array(level.prize_gates).is_not_empty()
		var room: Array[Vector2i] = PrizeSpot.gates(level, GeneratedLevel.slot_of(level.prize_cell))
		if level.hulk.prize != PrizeDef.SEED: # Its vines close every doorway (Draft 110).
			assert_array(level.prize_gates).contains_exactly_in_any_order(room)
		for cell: Vector2i in room:
			assert_bool(box.has_point(cell)).is_true()
			assert_bool(box.grow(-1).has_point(cell)).is_false()


func test_prize_spot_same_seed_gives_the_same_place() -> void:
	var hulk: HulkDef = _offer(9)[2].for_launch(4)
	var first: GeneratedLevel = LevelGenerator.generate(_content, hulk)
	var second: GeneratedLevel = LevelGenerator.generate(_content, hulk)
	assert_vector(first.prize_cell).is_equal(second.prize_cell)
	assert_int(first.checksum()).is_equal(second.checksum())


func test_prize_spot_hulk_without_one_is_left_alone() -> void:
	var hulk: HulkDef = _offer(9)[2].for_launch(4)
	hulk.prize = ""
	var level: GeneratedLevel = LevelGenerator.generate(_content, hulk)
	assert_vector(level.prize_cell).is_equal(Vector2i(-1, -1))
	assert_array(level.problems).is_empty()
