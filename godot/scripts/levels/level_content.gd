class_name LevelContent
extends RefCounted
## Everything the level generator reads (Stage 4): chunks, biomes, quests and
## the generator numbers, loaded together from a data root. check() is the
## set-wide lint: every implemented biome has a four-door one-slot chunk of
## each kind a level may need (and a one-door pod corridor per direction), so any slot of any level can be filled.

var gen: GenDef
var biomes: Dictionary[String, BiomeDef] = { }
var quests: Dictionary[String, QuestDef] = { }
var chunks: Array[ChunkDef] = []
## Hulk difficulties, easiest first (Draft 40).
var difficulties: Array[DifficultyDef] = []
## The prizes a hulk can hold (Draft 68).
var prizes := PrizeRules.new()
var infestations := InfestationRules.new()
## The hulk's machines (Draft 86), by id.
var machines: Dictionary[String, MachineDef] = { }
## The pictures hulks come in (the cannon and the launch).
var looks: Array[HulkLook] = []
## Quests done in the current save (Draft 32): their rooms are no longer
## placed. Set from the profile by the Session.
var done_quests: Dictionary[String, bool] = { }
## Quests available but not accepted in the current save (owner feedback
## 2026-12-11): not placed either, until accepted on CREW. Set by the Session.
var available_quests: Dictionary[String, bool] = { }


static func load_from(root: String, errors: PackedStringArray) -> LevelContent:
	var content := LevelContent.new()
	var gen_data: Dictionary = GameData.read_json(root.path_join("generator.json"), errors)
	content.gen = GenDef.from_dict(gen_data)
	for data: Dictionary in _read_folder(root.path_join("biomes"), errors):
		var biome: BiomeDef = BiomeDef.from_dict(data)
		content.biomes[biome.id] = biome
	for data: Dictionary in _read_folder(root.path_join("quests"), errors):
		var quest: QuestDef = QuestDef.from_dict(data)
		content.quests[quest.id] = quest
	for data: Dictionary in _read_folder(root.path_join("chunks"), errors):
		content.chunks.append(ChunkDef.from_dict(data))
	for data: Dictionary in _read_folder(root.path_join("difficulties"), errors):
		content.difficulties.append(DifficultyDef.from_dict(data))
	content.prizes = PrizeRules.from_dict(_read_extra(root.path_join("prizes.json"), errors))
	content.infestations = InfestationRules.from_dict(
		_read_extra(root.path_join("infestations.json"), errors)
	)
	if DirAccess.dir_exists_absolute(root.path_join("machines")):
		for data: Dictionary in _read_folder(root.path_join("machines"), errors):
			var machine: MachineDef = MachineDef.from_dict(data)
			content.machines[machine.id] = machine
	if DirAccess.dir_exists_absolute(root.path_join("hulk_looks")):
		for data: Dictionary in _read_folder(root.path_join("hulk_looks"), errors):
			content.looks.append(HulkLook.from_dict(data))
	content.difficulties.sort_custom(
		func(a: DifficultyDef, b: DifficultyDef) -> bool:
			return a.danger < b.danger,
	)
	return content


## A file a content root may leave out ({ } if it does).
static func _read_extra(path: String, errors: PackedStringArray) -> Dictionary:
	return GameData.read_json(path, errors) if FileAccess.file_exists(path) else { }


## Every JSON file in a folder, sorted by file name (stable order on every OS).
static func _read_folder(dir_path: String, errors: PackedStringArray) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var files: PackedStringArray = DirAccess.get_files_at(dir_path)
	files.sort()
	for file: String in files:
		if file.get_extension() == "json":
			var data: Dictionary = GameData.read_json(dir_path.path_join(file), errors)
			if not data.is_empty():
				found.append(data)
	return found


## Implemented biome ids, sorted.
func implemented_biomes() -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in biomes:
		if biomes[id].is_implemented():
			ids.append(id)
	ids.sort()
	return ids


## Quests whose rooms the generator places: active in data, and neither
## done nor only available in the current save.
func active_quests() -> Array[QuestDef]:
	var active: Array[QuestDef] = []
	var ids: Array[String] = quests.keys()
	ids.sort()
	for id: String in ids:
		if quests[id].is_active() and not done_quests.has(id) and not available_quests.has(id):
			active.append(quests[id])
	return active


## Chunks of `room` kinds for `biome` whose doors include `needed` and whose
## size is `size` slots. `quest` filters quest chunks; `nest` asks for a nest
## spot. In file order.
func candidates(
	rooms: Array[String],
	biome: String,
	needed: PackedStringArray,
	size: Vector2i = Vector2i.ONE,
	quest: String = "",
	nest: bool = false,
) -> Array[ChunkDef]:
	var found: Array[ChunkDef] = []
	for chunk: ChunkDef in chunks:
		if not rooms.has(chunk.room) or not chunk.biomes.has(biome):
			continue
		if chunk.width_slots != size.x or chunk.height_slots != size.y:
			continue
		if chunk.quest != quest or (nest and chunk.count_of("n") == 0):
			continue
		if _has_all(chunk.doors, needed):
			found.append(chunk)
	return found


## Multi-slot sizes some plain chunk of `biome` comes in (largest first).
func big_sizes(biome: String) -> Array[Vector2i]:
	var sizes: Array[Vector2i] = []
	for chunk: ChunkDef in chunks:
		var size := Vector2i(chunk.width_slots, chunk.height_slots)
		if size != Vector2i.ONE and ChunkDef.PLAIN_ROOMS.has(chunk.room) and chunk.biomes.has(biome):
			if not sizes.has(size):
				sizes.append(size)
	sizes.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return a.x * a.y > b.x * b.y,
	)
	return sizes


static func _has_all(have: PackedStringArray, needed: PackedStringArray) -> bool:
	for door: String in needed:
		if not have.has(door):
			return false
	return true


## Set-wide problems: references between files and coverage of every kind a
## level may need in every implemented biome. Empty means levels can always
## be built.
func check() -> PackedStringArray:
	var problems := PackedStringArray()
	problems.append_array(_check_refs())
	if implemented_biomes().is_empty():
		problems.append("biomes: no biome is implemented")
	var all_doors := PackedStringArray(["N0", "E0", "S0", "W0"])
	var plain: Array[String] = ["hall", "corridor"]
	for biome: String in implemented_biomes():
		var needs := {
			"a four-door hall or corridor": candidates(plain, biome, all_doors),
			"a four-door chunk with a nest spot": candidates(
				ChunkDef.PLAIN_ROOMS,
				biome,
				all_doors,
				Vector2i.ONE,
				"",
				true,
			),
			"a four-door vault chunk": candidates(["vault"], biome, all_doors),
			"a dock chunk with doors N, E and S": candidates(
				["dock"],
				biome,
				PackedStringArray(["N0", "E0", "S0"]),
			),
		}
		for edge: String in ChunkDef.EDGES:
			needs["a pod corridor with a door %s" % edge] = candidates(
				["pod"],
				biome,
				PackedStringArray([ChunkDef.door_name(edge, 0)]),
			)
		for need: String in needs:
			if (needs[need] as Array).is_empty():
				problems.append("biome '%s' has no %s" % [biome, need])
	for quest: QuestDef in active_quests():
		if candidates(["quest"], quest.biome, all_doors, Vector2i.ONE, quest.id).is_empty():
			problems.append(
				"quest '%s' has no four-door quest chunk in '%s'" % [quest.id, quest.biome]
			)
	return problems


func _check_refs() -> PackedStringArray:
	var problems := PackedStringArray()
	var ids: Dictionary[String, bool] = { }
	for chunk: ChunkDef in chunks:
		if ids.has(chunk.id):
			problems.append("chunks: id '%s' is used twice" % chunk.id)
		ids[chunk.id] = true
		for biome: String in chunk.biomes:
			if not biomes.has(biome):
				problems.append("chunks/%s: biome '%s' has no biome file" % [chunk.id, biome])
		if not chunk.quest.is_empty() and not quests.has(chunk.quest):
			problems.append("chunks/%s: quest '%s' has no quest file" % [chunk.id, chunk.quest])
	for quest: QuestDef in quests.values():
		if not biomes.has(quest.biome):
			problems.append("quests/%s: biome '%s' has no biome file" % [quest.id, quest.biome])
		elif quest.is_active() and not biomes[quest.biome].is_implemented():
			problems.append("quests/%s: biome '%s' is not implemented" % [quest.id, quest.biome])
	return problems
