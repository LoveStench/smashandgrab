extends GdUnitTestSuite
## The Biodome's levels (Draft 110): plants that hide creatures and nothing you
## use, booms with room to swing, and the pump room.

const SWEEP := 30

static var _levels: Array[GeneratedLevel] = []

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()
	_levels.clear()
	for k: int in SWEEP:
		_levels.append(LevelGenerator.generate(_content, _hulk(k)))


func after() -> void:
	_levels.clear()


func _hulk(k: int) -> HulkDef:
	var other: String = ["industrial", "science", "flesh"][k % 3]
	var hulk: HulkDef = HulkDef.make(
		"Green",
		PackedStringArray(["biodome", other]),
		Vector2i(5 + k % 4, 4 + k % 3),
		_content.difficulties[1 + k % 4],
		900 + k * 31,
	)
	hulk.prize = PrizeDef.SEED
	return hulk


func test_biodome_every_level_can_be_finished() -> void:
	for level: GeneratedLevel in _levels:
		assert_array(Array(level.problems)).is_empty()


func test_biodome_same_seed_same_plants() -> void:
	var again: GeneratedLevel = LevelGenerator.generate(_content, _hulk(4))
	assert_array(again.plants).is_equal(_levels[4].plants)


func test_plants_stand_on_floor_or_sleepers_only() -> void:
	for level: GeneratedLevel in _levels:
		for cell: Vector2i in level.plants:
			assert_bool(PlantSpot._is_floor(level, cell)).is_true()


func test_plants_hide_most_sleepers_and_nothing_you_use() -> void:
	for level: GeneratedLevel in _levels:
		assert_bool(level.plants.is_empty()).is_false()
		for cell: Vector2i in level.plants:
			var above: String = level.char_at(cell + Vector2i.UP)
			assert_bool(LevelLayout.CONTAINER_CHARS.has(above)).is_false()
			assert_bool(level.quest_items.has(cell)).is_false()
			assert_bool(cell == level.prize_cell).is_false()


func test_boom_arm_meets_nothing_solid() -> void:
	var met: int = 0
	var reach: float = _content.machines[MachineDef.BOOM].radius
	for level: GeneratedLevel in _levels:
		for site: MachineSite in level.machines:
			if site.id != MachineDef.BOOM:
				continue
			met += 1
			var walls: Array[Vector2i] = []
			for cell: Vector2i in RaidMachines.cells_of(site.box.grow(8)):
				if level.char_at(cell) == "#":
					walls.append(cell)
			assert_array(MachineSpot._within(walls, site.box.position, 0.0, reach)).is_empty()
	assert_int(met).is_greater(0)


func test_pump_room_is_placed_with_the_chip() -> void:
	for level: GeneratedLevel in _levels:
		assert_bool(level.quest_rooms.has("recover_filtration_chip")).is_true()
		assert_array(level.quest_items.values()).contains(["filtration_chip"])


func test_vines_never_cover_a_bit_door() -> void:
	for level: GeneratedLevel in _levels:
		assert_bool(level.prize_gates.is_empty()).is_false()
		for cell: Vector2i in level.prize_gates:
			assert_str(level.char_at(cell)).is_not_equal("B")


func test_chunk_plants_outside_the_room_are_reported() -> void:
	var chunk: ChunkDef = null
	for each: ChunkDef in _content.chunks:
		if each.id == "bio_beds":
			chunk = each
	assert_array(Array(chunk._check_plants())).is_empty()
	var were: Array = chunk.plants
	chunk.plants = [[14, 14, 5, 5]]
	assert_str("\n".join(chunk._check_plants())).contains("must lie inside the walls")
	chunk.plants = were
