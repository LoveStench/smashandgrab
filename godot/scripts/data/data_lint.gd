class_name DataLint
extends RefCounted
## Checks every JSON file under a data root: it parses, matches the schema for
## its folder, its id matches its file name, and cross-references resolve.
## Returns one "path: problem" line per error; empty means clean.

const FOLDER_SCHEMAS := {
	"enemies": EnemyDef.SCHEMA,
	"weapons": WeaponDef.SCHEMA,
	"melee": MeleeDef.SCHEMA,
	"items": ItemDef.SCHEMA,
	"mods": ModDef.SCHEMA,
	"loot": LootTableDef.SCHEMA,
	"containers": ContainerDef.SCHEMA,
	"vending": VendingDef.SCHEMA,
	"chunks": ChunkDef.SCHEMA,
	"biomes": BiomeDef.SCHEMA,
	"quests": QuestDef.SCHEMA,
	"npcs": NpcDef.SCHEMA,
	"trees": TreeDef.SCHEMA,
	"side_quests": SideQuestDef.SCHEMA,
	"radiant": RadiantDef.SCHEMA,
	"buffs": BuffDef.SCHEMA,
	"dev_profiles": DevProfileDef.SCHEMA,
	"difficulties": DifficultyDef.SCHEMA,
	"hulk_looks": HulkLook.SCHEMA,
	"machines": MachineDef.SCHEMA,
}


static func lint(root: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for path: String in _json_files(root):
		_lint_file(root, path, errors)
	if DirAccess.dir_exists_absolute(root.path_join("items")):
		_add(errors, root, ItemCatalog.load_from(root, errors).check())
	if DirAccess.dir_exists_absolute(root.path_join("chunks")):
		_add(errors, root, LevelContent.load_from(root, errors).check())
	if DirAccess.dir_exists_absolute(root.path_join("trees")):
		var content: ProgressionContent = ProgressionContent.load_from(root, errors)
		_add(errors, root, content.check(root, ItemCatalog.load_from(root, errors)))
	if FileAccess.file_exists(root.path_join("rituals.json")):
		var rites := RitualDef.from_dict(GameData.read_json(root.path_join("rituals.json"), errors))
		_add(errors, root, rites.check(ItemCatalog.load_from(root, errors)))
	if FileAccess.file_exists(root.path_join("shops.json")):
		var shops := ShopDef.from_dict(GameData.read_json(root.path_join("shops.json"), errors))
		_add(errors, root, shops.check(ItemCatalog.load_from(root, errors)))
	return errors


static func _lint_file(root: String, path: String, errors: PackedStringArray) -> void:
	var data: Dictionary = GameData.read_json(path, errors)
	if data.is_empty():
		return
	var relative: String = path.trim_prefix(root).trim_prefix("/")
	var folder: String = relative.get_base_dir()
	if relative == "player.json":
		_add(errors, path, DataSchema.validate(data, PlayerDef.SCHEMA))
		_check_player_refs(root, path, data, errors)
	elif relative == "feel.json":
		_add(errors, path, DataSchema.validate(data, FeelDef.SCHEMA))
	elif relative == "raid.json":
		_add(errors, path, DataSchema.validate(data, RaidDef.SCHEMA))
		_check_enemy_ref(root, path, "pack_creature", data, errors)
	elif relative == "waves.json":
		_add(errors, path, DataSchema.validate(data, WaveDef.SCHEMA))
		_add(errors, path, WaveDef.cross_check(data, _ids(root, "enemies")))
	elif relative == "patterns.json":
		_add(errors, path, DataSchema.validate(data, PatternDef.SCHEMA))
		_add(errors, path, PatternDef.cross_check(data, _ids(root, "enemies")))
	elif relative == "plants.json":
		_add(errors, path, DataSchema.validate(data, PlantsDef.SCHEMA))
	elif relative == "scorpion.json":
		_add(errors, path, DataSchema.validate(data, ScorpionDef.SCHEMA))
	elif relative == "picks.json":
		_add(errors, path, DataSchema.validate(data, PickRules.SCHEMA))
		_add(errors, path, PickRules.cross_check(data))
	elif relative == "prizes.json":
		_add(errors, path, DataSchema.validate(data, PrizeRules.SCHEMA))
		var tables: Array = _ids(root, "loot")
		var enemies: Array = _ids(root, "enemies")
		_add(errors, path, PrizeDef.check_all(data, tables, _ids(root, "biomes"), enemies))
	elif relative == "infestations.json":
		_add(errors, path, DataSchema.validate(data, InfestationRules.SCHEMA))
		_add(errors, path, InfestationRules.check_all(data, _ids(root, "enemies")))
	elif relative == "kit.json":
		_add(errors, path, DataSchema.validate(data, KitDef.SCHEMA))
		_add(errors, path, KitDef.cross_check(data))
	elif relative == "loot_rules.json":
		_add(errors, path, DataSchema.validate(data, LootRulesDef.SCHEMA))
	elif relative == "generator.json":
		_add(errors, path, DataSchema.validate(data, GenDef.SCHEMA))
		_add(errors, path, GenDef.cross_check(data))
	elif relative == "gun_bus.json":
		_add(errors, path, DataSchema.validate(data, GunBus.SCHEMA))
		_add(errors, path, GunBus.check(data))
	elif relative == "music.json":
		_add(errors, path, DataSchema.validate(data, MusicDef.SCHEMA))
		_add(errors, path, MusicDef.cross_check(data, MusicDef.flow_state_names(), _cue_ids(root)))
	elif relative == "cannon.json":
		_add(errors, path, DataSchema.validate(data, CannonDef.SCHEMA))
		_add(errors, path, CannonDef.cross_check(data))
	elif relative == "hulk_tiles.json":
		_add(errors, path, DataSchema.validate(data, HulkTilesDef.SCHEMA))
		_add(errors, path, HulkTilesDef.cross_check(data, _ids(root, "biomes")))
	elif relative == "tile_recolour.json":
		_add(errors, path, DataSchema.validate(data, TileRecolour.SCHEMA))
		_add(errors, path, TileRecolour.cross_check(data, _ids(root, "biomes")))
	elif relative == "offer.json":
		_add(errors, path, DataSchema.validate(data, OfferDef.SCHEMA))
		_add(errors, path, OfferDef.cross_check(data, _difficulty_ids(root)))
	elif relative == "rituals.json":
		_add(errors, path, DataSchema.validate(data, RitualDef.SCHEMA))
		_add(errors, path, RitualDef.cross_check(data, _difficulty_ids(root), _ids(root, "biomes")))
	elif relative == "shops.json":
		_add(errors, path, DataSchema.validate(data, ShopDef.SCHEMA))
		_add(errors, path, ShopDef.cross_check(data, _ids(root, "npcs")))
	elif relative == "pod.json":
		_add(errors, path, DataSchema.validate(data, PodDef.SCHEMA))
	elif relative == "mothership.json":
		_add(errors, path, DataSchema.validate(data, MothershipDef.SCHEMA))
		_check_mothership(root, path, data, errors)
	elif relative == "progression.json":
		_add(errors, path, DataSchema.validate(data, ProgressionDef.SCHEMA))
		var pod: Dictionary = GameData.read_json(root.path_join("pod.json"), errors)
		var slots: int = int(pod.get("pod_capacity", 0))
		_add(errors, path, ProgressionDef.cross_check(data, _ids(root, "buffs"), slots))
	elif relative == "entry.json":
		_add(errors, path, DataSchema.validate(data, EntryDef.SCHEMA))
	elif relative == "gear.json":
		_add(errors, path, GearRules.cross_check(data))
	elif relative == "first_run.json":
		_add(errors, path, DataSchema.validate(data, FirstRunDef.SCHEMA))
		_add(errors, path, FirstRunDef.cross_check(data, _ids(root, "npcs"), _ids(root, "items")))
	elif relative == "crafting.json":
		_add(errors, path, DataSchema.validate(data, ItemCatalog.CRAFTING_SCHEMA))
	elif relative == "cues.json":
		_lint_cues(path, data, errors)
	elif relative == "licences.json":
		_add(errors, path, LicenceList.check(data))
		var repo: String = ProjectSettings.globalize_path(root).path_join("../..").simplify_path()
		if not LicenceList.matches(data, LicenceList.from_repo(repo)):
			errors.append(
				"%s: out of date with assets/manifest.csv; run tools/gen_licences.gd" % path
			)
	elif FOLDER_SCHEMAS.has(folder):
		_add(errors, path, DataSchema.validate(data, FOLDER_SCHEMAS[folder]))
		if folder == "enemies":
			_add(errors, path, EnemyDef.cross_check(data))
			_check_enemy_ref(root, path, "nest_spawn", data, errors)
			_check_enemy_ref(root, path, "nest_spawn_alt", data, errors)
			_check_loot_ref(root, path, data, errors)
		elif folder == "items":
			_add(errors, path, ItemDef.cross_check(data))
		elif folder == "mods":
			_add(errors, path, ModDef.cross_check(data, _ids(root, "weapons")))
		elif folder == "weapons":
			_add(errors, path, WeaponDef.cross_check(data))
			_check_weapon_cues(root, path, data, errors)
		elif folder == "loot":
			_add(errors, path, LootTableDef.cross_check(data))
			_check_burst_cue(root, path, data, errors)
		elif folder == "containers":
			_check_container_refs(root, path, data, errors)
		elif folder == "vending":
			_check_vending_item(root, path, data, errors)
		elif folder == "chunks":
			_add(errors, path, ChunkDef.from_dict(data).check())
		elif folder == "biomes":
			_add(errors, path, BiomeDef.cross_check(data))
			_check_sleepers(root, path, data, errors)
		elif folder == "quests":
			_check_quest_item(root, path, data, errors)
			_check_quest_reward(root, path, data, errors)
		elif folder == "difficulties":
			_add(errors, path, DifficultyDef.cross_check(data))
			for id: String in DifficultyDef.enemy_ids(data):
				_check_enemy_ref(root, path, "enemy", { "enemy": id }, errors)
		elif folder == "trees":
			_add(errors, path, TreeDef.cross_check(data))
		elif folder == "side_quests":
			_add(errors, path, ObjectiveDef.cross_check(data.get("objective")))
		elif folder == "radiant":
			_add(errors, path, RadiantDef.cross_check(data))
		elif folder == "buffs":
			_add(errors, path, BuffDef.cross_check(data))
		elif folder == "hulk_looks":
			_add(errors, path, HulkLook.cross_check(data, _ids(root, "biomes")))
		elif folder == "machines":
			_add(errors, path, MachineDef.cross_check(data, _ids(root, "biomes")))
		if data.get("id", "") != relative.get_file().get_basename():
			errors.append("%s: id '%s' must match the file name" % [path, data.get("id", "")])
	else:
		errors.append("%s: no schema for this location" % path)


static func _check_player_refs(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var refs := { "primary_weapon": "weapons", "secondary_weapon": "weapons", "melee": "melee" }
	for field: String in refs:
		if field == "secondary_weapon" and str(data.get(field, "")).is_empty():
			continue
		var target: String = root.path_join(refs[field]).path_join("%s.json" % data.get(field, ""))
		if not FileAccess.file_exists(target):
			errors.append("%s: %s '%s' has no file %s" % [path, field, data.get(field, ""), target])


## The freebie guns must each be a weapon with an item, and its kit must fit the
## player's caps.
static func _check_mothership(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	for field: String in ["freebie_weapon", "freebie_second_weapon"]:
		var gun: String = str(data.get(field, ""))
		for folder: String in ["weapons", "items"]:
			var target: String = root.path_join(folder).path_join("%s.json" % gun)
			if not FileAccess.file_exists(target):
				errors.append("%s: %s '%s' has no file %s" % [path, field, gun, target])
	var player: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(root.path_join("player.json"))
	)
	if player is Dictionary:
		_add(errors, path, MothershipDef.cross_check(data, player))


## A field naming an enemy id (if present) must have a file in enemies/.
static func _check_enemy_ref(
	root: String,
	path: String,
	field: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var id: String = str(data.get(field, ""))
	if id.is_empty():
		return
	if not FileAccess.file_exists(root.path_join("enemies").path_join("%s.json" % id)):
		errors.append("%s: %s '%s' has no enemy file" % [path, field, id])


## Every enemy names a loot table that exists (bits drop from every source).
static func _check_loot_ref(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var id: String = str(data.get("loot", ""))
	if id.is_empty():
		errors.append("%s: enemy needs a 'loot' table (bits drop from every source)" % path)
	elif not FileAccess.file_exists(root.path_join("loot").path_join("%s.json" % id)):
		errors.append("%s: loot '%s' has no loot table file" % [path, id])
	var elite: String = str(data.get("elite_loot", ""))
	var elite_path: String = root.path_join("loot").path_join("%s.json" % elite)
	if not elite.is_empty() and not FileAccess.file_exists(elite_path):
		errors.append("%s: elite_loot '%s' has no loot table file" % [path, elite])


## A loot table's burst_cue (if any) must be a cue in cues.json.
static func _check_burst_cue(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var cue_id: String = str(data.get("burst_cue", ""))
	if cue_id.is_empty():
		return
	var cues: Dictionary = GameData.read_json(root.path_join("cues.json"), errors)
	if not cues.has(cue_id):
		errors.append("%s: burst_cue '%s' is not a cue in cues.json" % [path, cue_id])


## A gun's fire and blast cues must be in cues.json.
static func _check_weapon_cues(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var cues: PackedStringArray = _cue_ids(root)
	for field: String in ["fire_cue", "blast_cue"]:
		var id: String = str(data.get(field, ""))
		if data.has(field) and not cues.has(id):
			errors.append("%s: %s '%s' is not a cue in cues.json" % [path, field, id])


## A vending machine sells an item that exists and is run power.
static func _check_vending_item(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var item_id: String = str(data.get("item", ""))
	var item_path: String = root.path_join("items").path_join("%s.json" % item_id)
	if not FileAccess.file_exists(item_path):
		errors.append("%s: item '%s' has no item file" % [path, item_id])
		return
	var item: Dictionary = GameData.read_json(item_path, errors)
	var kind: String = str(item.get("kind", ""))
	if kind == "bits" or not ItemDef.RUN_POWER_KINDS.has(kind):
		errors.append("%s: item '%s' must be run power (stim or grenade)" % [path, item_id])


## A container's loot table and sprite must exist.
static func _check_container_refs(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var loot_id: String = str(data.get("loot", ""))
	if not FileAccess.file_exists(root.path_join("loot").path_join("%s.json" % loot_id)):
		errors.append("%s: loot '%s' has no loot table file" % [path, loot_id])
	var def: ContainerDef = ContainerDef.from_dict(data)
	_add(errors, path, def.check())
	var biomes: Array = [""]
	if def.biome_sprite:
		var recolour: Dictionary = GameData.read_json(root.path_join("tile_recolour.json"), errors)
		biomes = (recolour.get("biomes", { }) as Dictionary).keys()
	for biome: String in biomes:
		var sprite: String = def.sprite_for(biome)
		if not ResourceLoader.exists(sprite):
			errors.append("%s: sprite %s does not exist" % [path, sprite])


## A biome's sleepers are enemies with files and a layout character.
static func _check_sleepers(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	for enemy: Variant in data.get("sleepers", []):
		var id: String = str(enemy)
		if not FileAccess.file_exists(root.path_join("enemies").path_join("%s.json" % id)):
			errors.append("%s: sleeper '%s' has no enemy file" % [path, id])
		elif SpotFiller.enemy_mark(id).is_empty() or id == "nest":
			errors.append(
				"%s: sleeper '%s' cannot sleep in a spot (no layout character)" % [path, id]
			)


## A quest's item exists and is a story quest item.
static func _check_quest_item(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	var item_path: String = root.path_join("items").path_join("%s.json" % data.get("item", ""))
	if not FileAccess.file_exists(item_path):
		errors.append("%s: item '%s' has no item file" % [path, data.get("item", "")])
		return
	if str(GameData.read_json(item_path, errors).get("kind", "")) != "quest_story":
		errors.append("%s: item '%s' must be a quest_story item" % [path, data.get("item", "")])


## A quest's reward items and giver exist (Draft 32, D8 and D9).
static func _check_quest_reward(
	root: String,
	path: String,
	data: Dictionary,
	errors: PackedStringArray,
) -> void:
	_add(errors, path, QuestDef.cross_check(data))
	var items: Variant = data.get("reward_items", { })
	if typeof(items) == TYPE_DICTIONARY:
		for item_id: Variant in items:
			var item_path: String = root.path_join("items").path_join("%s.json" % item_id)
			if not FileAccess.file_exists(item_path):
				errors.append("%s: reward item '%s' has no item file" % [path, item_id])
	var giver: String = str(data.get("giver", ""))
	if (
		not giver.is_empty()
		and not FileAccess.file_exists(root.path_join("npcs").path_join("%s.json" % giver))
	):
		errors.append("%s: giver '%s' has no npc file" % [path, giver])


static func _ids(root: String, folder: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for file: String in DirAccess.get_files_at(root.path_join(folder)):
		if file.get_extension() == "json":
			ids.append(file.get_basename())
	return ids


## Difficulty ids, easiest first.
static func _difficulty_ids(root: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for def: DifficultyDef in LevelContent.load_from(root, PackedStringArray()).difficulties:
		ids.append(def.id)
	return ids


static func _lint_cues(path: String, data: Dictionary, errors: PackedStringArray) -> void:
	for cue_id: String in data:
		var entry: Variant = data[cue_id]
		if typeof(entry) != TYPE_DICTIONARY:
			errors.append("%s: cue '%s' must be an object" % [path, cue_id])
			continue
		_add(errors, "%s: cue '%s'" % [path, cue_id], DataSchema.validate(entry, CueDef.SCHEMA))
		for problem: String in CueDef.check(entry):
			errors.append("%s: cue '%s' %s" % [path, cue_id, problem])
		var stops: String = str(entry.get("stops", ""))
		if stops != "" and not data.has(stops):
			errors.append("%s: cue '%s' stops '%s', which is not a cue" % [path, cue_id, stops])


static func _add(errors: PackedStringArray, where: String, problems: PackedStringArray) -> void:
	for problem: String in problems:
		errors.append("%s: %s" % [where, problem])


static func _json_files(dir_path: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir_path):
		if file.get_extension() == "json":
			found.append(dir_path.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir_path):
		found.append_array(_json_files(dir_path.path_join(sub)))
	return found


## Cue ids in data/cues.json.
static func _cue_ids(root: String) -> PackedStringArray:
	var path: String = root.path_join("cues.json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return PackedStringArray((parsed as Dictionary).keys()) if parsed is Dictionary else PackedStringArray()
