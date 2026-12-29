extends GdUnitTestSuite
## Where the hulk's machines stand (Draft 86), over many real hulks.

const SWEEP := 60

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
	var profile := Profile.new()
	profile.offer_seed = 500 + k
	profile.offer_window = k
	profile.event_window = k
	var offer: Array[HulkDef] = HulkOffer.roll(
		_content,
		GameData.offer(),
		GameData.rituals(),
		profile,
	)
	return offer[k % offer.size()].for_launch(k)


func _slots(box: Rect2i) -> Array[Vector2i]:
	var slots: Array[Vector2i] = []
	for cell: Vector2i in RaidMachines.cells_of(box):
		if not slots.has(GeneratedLevel.slot_of(cell)):
			slots.append(GeneratedLevel.slot_of(cell))
	return slots


func test_machine_spot_never_costs_a_level() -> void:
	for level: GeneratedLevel in _levels:
		assert_array(level.problems).is_empty()


func test_machine_spot_every_machine_appears() -> void:
	var seen: Dictionary[String, bool] = { }
	for level: GeneratedLevel in _levels:
		for site: MachineSite in level.machines:
			seen[site.id] = true
	assert_array(seen.keys()).contains_exactly_in_any_order(MachineDef.KNOWN)


func test_machine_spot_same_seed_gives_the_same_machines() -> void:
	var again: GeneratedLevel = LevelGenerator.generate(_content, _hulk(7))
	var first: GeneratedLevel = _levels[7]
	assert_int(again.checksum()).is_equal(first.checksum())
	assert_int(again.machines.size()).is_equal(first.machines.size())
	for k: int in first.machines.size():
		assert_str(again.machines[k].id).is_equal(first.machines[k].id)
		assert_bool(again.machines[k].box == first.machines[k].box).is_true()
		assert_float(again.machines[k].offset).is_equal(first.machines[k].offset)


func test_machine_spot_stands_on_free_floor() -> void:
	for level: GeneratedLevel in _levels:
		for site: MachineSite in level.machines:
			for cell: Vector2i in RaidMachines.cells_of(site.box):
				assert_str(".S").contains(level.char_at(cell))
				assert_bool(level.quest_items.has(cell)).is_false()


func test_machine_spot_is_in_its_biome() -> void:
	for level: GeneratedLevel in _levels:
		for site: MachineSite in level.machines:
			var own: int = 0
			var cells: Array[Vector2i] = RaidMachines.cells_of(site.box)
			for cell: Vector2i in cells:
				own += 1 if level.biome_at(cell) == _content.machines[site.id].biome else 0
			var least: int = cells.size() / 2 if site.id == MachineDef.HAULER else cells.size()
			assert_int(own).is_greater_equal(least)


func test_machine_spot_keeps_out_of_special_rooms() -> void:
	for level: GeneratedLevel in _levels:
		var steps: Dictionary[Vector2i, int] = level.graph.distances([level.dock])
		for site: MachineSite in level.machines:
			for slot: Vector2i in _slots(site.box):
				assert_str(level.kinds[slot]).is_equal(GeneratedLevel.ROOM)
				assert_int(steps[slot]).is_greater(1)
				assert_bool(level.nests.has(slot)).is_false()
				assert_bool(slot == GeneratedLevel.slot_of(level.prize_cell)).is_false()


func test_machine_spot_boxes_do_not_touch() -> void:
	for level: GeneratedLevel in _levels:
		for a: MachineSite in level.machines:
			for b: MachineSite in level.machines:
				if a != b:
					assert_bool(a.box.grow(1).intersects(b.box)).is_false()


func test_machine_spot_rail_ends_in_a_wall_both_ways() -> void:
	for level: GeneratedLevel in _levels:
		for site: MachineSite in level.machines:
			if site.id != MachineDef.HAULER:
				continue
			var along: Vector2i = Vector2i.DOWN if site.vertical else Vector2i.RIGHT
			var side: Vector2i = Vector2i.RIGHT if site.vertical else Vector2i.DOWN
			for k: int in 2:
				assert_str(level.char_at(site.box.position - along + side * k)).is_equal("#")
				var end: Vector2i = site.box.end - Vector2i.ONE + along - side * k
				assert_str(level.char_at(end)).is_equal("#")


func test_machine_spot_coil_as_a_wall_seals_nothing_off() -> void:
	for level: GeneratedLevel in _levels:
		var copy: GeneratedLevel = GeneratedLevel.from_rows(level.rows())
		for site: MachineSite in level.machines:
			if site.id == MachineDef.ARC_COIL:
				for cell: Vector2i in RaidMachines.cells_of(site.box):
					copy.set_char(cell, "#")
		assert_array(LevelCheck.problems(copy)).is_empty()


func test_machine_spot_without_machines_in_the_data_places_none() -> void:
	var bare: LevelContent = GameData.level_content()
	bare.machines.clear()
	assert_array(LevelGenerator.generate(bare, _hulk(3)).machines).is_empty()
