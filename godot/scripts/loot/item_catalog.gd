class_name ItemCatalog
extends RefCounted
## Every item and loot table under a data root, plus the crafting limits
## (crafting.json). check() holds the rules that span files (DESIGN §9 and
## the CLAUDE.md craftable rule): loot entries name real items; each gun
## has its weapon file, and guns and gear a blueprint that unlocks it and a recipe of
## min_components..max_components components, or neither and drops from a
## loot table or comes with the freebie kit (found only); every component drops from at
## least one loot table.

const CRAFTING_SCHEMA := {
	"min_components": { "type": TYPE_INT, "min": 1.0, "max": 16.0 },
	"max_components": { "type": TYPE_INT, "min": 1.0, "max": 16.0 },
	"known_blueprints": { "type": TYPE_ARRAY, "optional": true },
}

var items: Dictionary[String, ItemDef] = { }
var tables: Dictionary[String, LootTableDef] = { }
## Weapon mods by id, the same as their item's (Draft 58).
var mods: Dictionary[String, ModDef] = { }
## Gear's shared numbers and buff pool (gear.json).
var gear := GearRules.new()
var min_components: int = 2
var max_components: int = 4
## Blueprints everyone knows from the start (Draft 60), so they never drop.
var known := PackedStringArray()
## Guns the freebie kit hands out (mothership.json), which need not drop.
var issued := PackedStringArray()
## The parts torn off a creature (scorpion.json), which are in no loot table.
var trophies := PackedStringArray()
var _root: String = ""
var _guns: Dictionary[String, WeaponDef] = { }
var _parts: Dictionary[String, String] = { }


## Loads everything under `root` (no validation; the lint and GameData
## validate each file). Problems reading files go into `errors`.
static func load_from(root: String, errors: PackedStringArray) -> ItemCatalog:
	var catalog := ItemCatalog.new()
	catalog._root = root
	for path: String in _json_in(root.path_join("items")):
		var def := ItemDef.from_dict(GameData.read_json(path, errors))
		catalog.items[def.id] = def
	for path: String in _json_in(root.path_join("mods")):
		var mod_def := ModDef.from_dict(GameData.read_json(path, errors))
		catalog.mods[mod_def.id] = mod_def
	for path: String in _json_in(root.path_join("loot")):
		var table := LootTableDef.from_dict(GameData.read_json(path, errors))
		table.expand_groups(catalog.items, catalog._freebie_gun(errors))
		catalog.tables[table.id] = table
	var gear_path: String = root.path_join("gear.json")
	if FileAccess.file_exists(gear_path):
		catalog.gear = GearRules.from_dict(GameData.read_json(gear_path, errors))
	var crafting_path: String = root.path_join("crafting.json")
	if FileAccess.file_exists(crafting_path):
		var crafting: Dictionary = GameData.read_json(crafting_path, errors)
		catalog.min_components = int(crafting.get("min_components", 2))
		catalog.max_components = int(crafting.get("max_components", 4))
		catalog.known = PackedStringArray(crafting.get("known_blueprints", []))
	var mothership_path: String = root.path_join("mothership.json")
	if FileAccess.file_exists(mothership_path):
		var kit: Dictionary = GameData.read_json(mothership_path, errors)
		for field: String in ["freebie_weapon", "freebie_second_weapon"]:
			catalog.issued.append(str(kit.get(field, "")))
	var scorpion_path: String = root.path_join("scorpion.json")
	if FileAccess.file_exists(scorpion_path):
		var drops: Dictionary = GameData.read_json(scorpion_path, errors)
		for field: String in ScorpionDef.DROPS:
			catalog.trophies.append(str(drops.get(field, "")))
	return catalog


## The kit's free gun, which no loot table gives (owner feedback 2026-12-11).
func _freebie_gun(errors: PackedStringArray) -> String:
	var path: String = _root.path_join("mothership.json")
	if not FileAccess.file_exists(path):
		return ""
	return str(GameData.read_json(path, errors).get("freebie_weapon", ""))


func item(item_id: String) -> ItemDef:
	return items.get(item_id)


## The mod on the item `mod_id`; null if it is not one.
func mod(mod_id: String) -> ModDef:
	return mods.get(mod_id)


## A weapon as its file has it, for looking at (kept, so never change it).
func gun(weapon_id: String) -> WeaponDef:
	if weapon_id.is_empty():
		return null
	if not _guns.has(weapon_id):
		_guns[weapon_id] = GameData.weapon(weapon_id)
	return _guns[weapon_id]


## The monster part of `strain` at rarity `tier`, or "" (Draft 59).
func part_of(strain: String, tier: int) -> String:
	if _parts.is_empty():
		for def: ItemDef in items.values():
			if def.kind == "monster_part" and not def.strain.is_empty():
				_parts["%s:%d" % [def.strain, def.tier]] = def.id
	return _parts.get("%s:%d" % [strain, tier], "")


## The best rarity loot has (story items have none, and what only rituals use
## or give is not loot).
func best_tier() -> int:
	var best: int = 0
	for def: ItemDef in items.values():
		if def.kind == "monster_part" or def.ritual_only:
			continue
		if def.tier < Rarity.NAMES.size():
			best = maxi(best, def.tier)
	return best


func table(table_id: String) -> LootTableDef:
	return tables.get(table_id)


## Cross-file problems, as "items/<id>.json: ..." lines.
func check() -> PackedStringArray:
	var problems := PackedStringArray()
	var dropped: Dictionary = _dropped_items(problems)
	for def: ItemDef in items.values():
		var where: String = "items/%s.json" % def.id
		if def.trophy != _is_trophy(def):
			problems.append("%s: 'trophy' goes with the parts named in scorpion.json" % where)
		if def.is_craftable_kind():
			_check_craftable(def, where, dropped, problems)
		elif def.kind == "blueprint":
			var target: ItemDef = item(def.unlocks)
			if target == null or not target.is_craftable_kind() or target.blueprint != def.id:
				problems.append(
					"%s: unlocks '%s', which is not a gun, gear or mod naming this blueprint"
					% [where, def.unlocks]
				)
			elif target.tier != def.tier:
				problems.append(
					"%s: rarity must match the item it unlocks (%s)" % [where, target.rarity]
				)
		elif def.kind == "component" and not dropped.has(def.id) and not def.trophy:
			problems.append("%s: component is in no loot table" % where)
	for id: String in known:
		if item(id) == null or item(id).kind != "blueprint":
			problems.append("crafting.json: known blueprint '%s' is not one" % id)
	for mod_id: String in mods:
		if item(mod_id) == null or item(mod_id).kind != "mod":
			problems.append("mods/%s.json: no mod item of that id" % mod_id)
	return problems


## Item ids any loot table can drop; reports entries naming unknown items.
func _dropped_items(problems: PackedStringArray) -> Dictionary:
	var dropped: Dictionary = { }
	for table_def: LootTableDef in tables.values():
		for item_id: String in table_def.entry_items:
			if items.has(item_id):
				dropped[item_id] = true
			else:
				problems.append(
					"loot/%s.json: entry item '%s' has no item file" % [table_def.id, item_id]
				)
		var sorted := LootTypes.new(table_def, self)
		for type: String in table_def.types:
			if not sorted.entries.has(type):
				problems.append(
					"loot/%s.json: type '%s' has no entry to give" % [table_def.id, type]
				)
	return dropped


## Torn off a creature, made from a part that was, or the plan for that.
func _is_trophy(def: ItemDef) -> bool:
	if def.kind == "blueprint":
		var made: ItemDef = item(def.unlocks)
		return made != null and _is_trophy(made)
	if trophies.has(def.id):
		return true
	for part: String in trophies:
		if def.recipe.has(part):
			return true
	return false


func _check_craftable(
	def: ItemDef,
	where: String,
	dropped: Dictionary,
	problems: PackedStringArray,
) -> void:
	var gun_file: String = _root.path_join("weapons").path_join("%s.json" % def.weapon)
	if def.kind == "weapon" and not FileAccess.file_exists(gun_file):
		problems.append("%s: weapon '%s' has no weapons file" % [where, def.weapon])
	if def.kind == "mod" and not mods.has(def.id):
		problems.append("%s: no mods/%s.json says what it does" % [where, def.id])
	if not def.gear_set.is_empty() and not gear.sets.has(def.gear_set):
		problems.append("%s: no set '%s' in gear.json" % [where, def.gear_set])
	if def.is_found_only():
		if not dropped.has(def.id) and not issued.has(def.id):
			problems.append("%s: no blueprint or recipe, and in no loot table" % where)
		return
	var print_def: ItemDef = item(def.blueprint)
	if print_def == null or print_def.kind != "blueprint" or print_def.unlocks != def.id:
		problems.append(
			"%s: blueprint '%s' is missing or does not unlock this item" % [where, def.blueprint]
		)
	var parts: int = def.recipe.size()
	if parts < min_components or parts > max_components:
		problems.append(
			"%s: recipe has %d components (allowed %d-%d)"
			% [where, parts, min_components, max_components]
		)
	for component: String in def.recipe:
		var part: ItemDef = item(component)
		if part == null or part.kind != "component":
			problems.append("%s: recipe part '%s' is not a component" % [where, component])
		elif not dropped.has(component) and not part.trophy:
			problems.append("%s: recipe part '%s' is in no loot table" % [where, component])


static func _json_in(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	var dir := DirAccess.open(folder)
	if dir == null:
		return found
	for file: String in dir.get_files():
		if file.get_extension() == "json":
			found.append(folder.path_join(file))
	return found
