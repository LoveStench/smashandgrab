class_name GameData
extends RefCounted
## Loads and validates JSON content from res://data/. Content is validated on
## load, so a bad file fails loudly here and in the lint rather than in play.

const ROOT := "res://data/"


## Parses a JSON file. Returns {} and fills `errors` if it cannot.
static func read_json(path: String, errors: PackedStringArray) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		errors.append("%s: cannot read file (missing or empty)" % path)
		return { }
	var json := JSON.new()
	if json.parse(text) != OK:
		errors.append("%s: line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return { }
	if typeof(json.data) != TYPE_DICTIONARY:
		errors.append("%s: top level must be an object" % path)
		return { }
	return json.data


## Reads and validates; returns {} and pushes an error if invalid.
static func load_checked(relative_path: String, schema: Dictionary) -> Dictionary:
	var path: String = ROOT + relative_path
	var errors := PackedStringArray()
	var data: Dictionary = read_json(path, errors)
	if errors.is_empty():
		for problem: String in DataSchema.validate(data, schema):
			errors.append("%s: %s" % [path, problem])
	if not errors.is_empty():
		push_error("\n".join(errors))
		return { }
	return data


static func player() -> PlayerDef:
	return PlayerDef.from_dict(load_checked("player.json", PlayerDef.SCHEMA))


static func enemy(id: String) -> EnemyDef:
	var data: Dictionary = load_checked("enemies/%s.json" % id, EnemyDef.SCHEMA)
	var problems: PackedStringArray = EnemyDef.cross_check(data)
	if not problems.is_empty():
		push_error("enemies/%s.json: %s" % [id, "; ".join(problems)])
	return EnemyDef.from_dict(data)


static func weapon(id: String) -> WeaponDef:
	return WeaponDef.from_dict(load_checked("weapons/%s.json" % id, WeaponDef.SCHEMA))


static func melee(id: String) -> MeleeDef:
	return MeleeDef.from_dict(load_checked("melee/%s.json" % id, MeleeDef.SCHEMA))


static func container(id: String) -> ContainerDef:
	return ContainerDef.from_dict(load_checked("containers/%s.json" % id, ContainerDef.SCHEMA))


static func raid() -> RaidDef:
	return RaidDef.from_dict(load_checked("raid.json", RaidDef.SCHEMA))


static func waves() -> WaveDef:
	return WaveDef.from_dict(load_checked("waves.json", WaveDef.SCHEMA))


## The power-ups of pick one of three (Draft 68).
static func picks() -> PickRules:
	return PickRules.from_dict(load_checked("picks.json", PickRules.SCHEMA))


## The bullet patterns that end a wave from rank A (Draft 68).
static func patterns() -> PatternDef:
	return PatternDef.from_dict(load_checked("patterns.json", PatternDef.SCHEMA))


## The Biodome's tall plants (Draft 110).
static func plants() -> PlantsDef:
	return PlantsDef.from_dict(load_checked("plants.json", PlantsDef.SCHEMA))


## The Scorpion, the stalker (Stage 16).
static func scorpion() -> ScorpionDef:
	return ScorpionDef.from_dict(load_checked("scorpion.json", ScorpionDef.SCHEMA))


static func vending(id: String) -> VendingDef:
	return VendingDef.from_dict(load_checked("vending/%s.json" % id, VendingDef.SCHEMA))


static func kit() -> KitDef:
	return KitDef.from_dict(load_checked("kit.json", KitDef.SCHEMA))


static func loot_rules() -> LootRulesDef:
	return LootRulesDef.from_dict(load_checked("loot_rules.json", LootRulesDef.SCHEMA))


static func gun_bus() -> Dictionary:
	return load_checked("gun_bus.json", GunBus.SCHEMA)


static func music() -> MusicDef:
	return MusicDef.from_dict(load_checked("music.json", MusicDef.SCHEMA))


static func hulk_tiles() -> HulkTilesDef:
	return HulkTilesDef.from_dict(load_checked("hulk_tiles.json", HulkTilesDef.SCHEMA))


static func cannon() -> CannonDef:
	return CannonDef.from_dict(load_checked("cannon.json", CannonDef.SCHEMA))


static func offer() -> OfferDef:
	return OfferDef.from_dict(load_checked("offer.json", OfferDef.SCHEMA))


static func rituals() -> RitualDef:
	return RitualDef.from_dict(load_checked("rituals.json", RitualDef.SCHEMA))


static func shops() -> ShopDef:
	return ShopDef.from_dict(load_checked("shops.json", ShopDef.SCHEMA))


static func pod() -> PodDef:
	return PodDef.from_dict(load_checked("pod.json", PodDef.SCHEMA))


static func mothership() -> MothershipDef:
	return MothershipDef.from_dict(load_checked("mothership.json", MothershipDef.SCHEMA))


static func feel() -> FeelDef:
	return FeelDef.from_dict(load_checked("feel.json", FeelDef.SCHEMA))


## An NPC on CREW (data/npcs, Stage 5 step 6).
static func npc(id: String) -> NpcDef:
	return NpcDef.from_dict(load_checked("npcs/%s.json" % id, NpcDef.SCHEMA))


## The first run's lessons and kit (Draft 94).
static func first_run() -> FirstRunDef:
	return FirstRunDef.from_dict(load_checked("first_run.json", FirstRunDef.SCHEMA))


## The ready-made debug profiles (data/dev_profiles, F9), by file name.
static func dev_profiles() -> Array[DevProfileDef]:
	var found: Array[DevProfileDef] = []
	for file: String in DirAccess.get_files_at(ROOT + "dev_profiles"):
		found.append(
			DevProfileDef.from_dict(load_checked("dev_profiles/" + file, DevProfileDef.SCHEMA))
		)
	return found


## Every item and loot table (data/items, data/loot, crafting.json). Files are
## checked by the lint; read errors are pushed here.
## The Licences list (data/licences.json, built by tools/gen_licences.gd).
static func licences() -> Dictionary:
	var errors := PackedStringArray()
	var data: Dictionary = read_json(ROOT + "licences.json", errors)
	if not errors.is_empty():
		push_error("\n".join(errors))
	return data


static func catalog() -> ItemCatalog:
	var errors := PackedStringArray()
	var loaded: ItemCatalog = ItemCatalog.load_from(ROOT.trim_suffix("/"), errors)
	if not errors.is_empty():
		push_error("\n".join(errors))
	return loaded


## Chunks, biomes, quests and generator numbers (Stage 4). Files are checked
## by the lint; read errors are pushed here.
static func level_content() -> LevelContent:
	var errors := PackedStringArray()
	var loaded: LevelContent = LevelContent.load_from(ROOT.trim_suffix("/"), errors)
	if not errors.is_empty():
		push_error("\n".join(errors))
	return loaded


## Trees, side quests, radiant templates and progression numbers (Stage 8).
## Files are checked by the lint; read errors are pushed here.
static func progression() -> ProgressionContent:
	var errors := PackedStringArray()
	var loaded: ProgressionContent = ProgressionContent.load_from(ROOT.trim_suffix("/"), errors)
	if not errors.is_empty():
		push_error("\n".join(errors))
	return loaded


## The launch's numbers (data/entry.json, Draft 50).
static func entry() -> EntryDef:
	return EntryDef.from_dict(load_checked("entry.json", EntryDef.SCHEMA))


## Every raid buff (data/buffs), in file-name order.
static func buffs() -> Array[BuffDef]:
	var out: Array[BuffDef] = []
	for id: String in ids_in("buffs"):
		out.append(BuffDef.from_dict(load_checked("buffs/%s.json" % id, BuffDef.SCHEMA)))
	return out


## The ids (file names less .json) in data/<folder>, sorted.
static func ids_in(folder: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for file: String in DirAccess.get_files_at(ROOT + folder):
		if file.get_extension() == "json":
			ids.append(file.get_basename())
	ids.sort()
	return ids
