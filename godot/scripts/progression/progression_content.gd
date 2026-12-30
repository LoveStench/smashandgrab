class_name ProgressionContent
extends RefCounted
## Every tree, side quest and radiant template, and the progression numbers,
## loaded together from a data root (Draft 51). check() holds the rules that
## span files: names resolve, each line has the quests its tree needs, every
## component is wanted by some upgrade.

var def := ProgressionDef.new()
var bench := BenchDef.new()
var trees: Array[TreeDef] = []
var side_quests: Array[SideQuestDef] = []
var radiants: Array[RadiantDef] = []

## Turns an objective's value into words for radiant quests.
var _names: Dictionary[String, String] = { }


static func load_from(root: String, errors: PackedStringArray) -> ProgressionContent:
	var content := ProgressionContent.new()
	content.def = ProgressionDef.from_dict(
		GameData.read_json(root.path_join("progression.json"), errors)
	)
	content.bench = BenchDef.from_dict(GameData.read_json(root.path_join("bench.json"), errors))
	for data: Dictionary in _read(root, "trees", errors):
		content.trees.append(TreeDef.from_dict(data))
	content.trees.sort_custom(
		func(a: TreeDef, b: TreeDef) -> bool:
			return a.order < b.order,
	)
	for data: Dictionary in _read(root, "side_quests", errors):
		content.side_quests.append(SideQuestDef.from_dict(data))
	content.side_quests.sort_custom(
		func(a: SideQuestDef, b: SideQuestDef) -> bool:
			return a.order < b.order,
	)
	for data: Dictionary in _read(root, "radiant", errors):
		content.radiants.append(RadiantDef.from_dict(data))
	content._read_names(root, errors)
	return content


static func _read(root: String, folder: String, errors: PackedStringArray) -> Array[Dictionary]:
	return LevelContent._read_folder(root.path_join(folder), errors)


## NPCs with a tree, in CREW order, then any with only a side line (Mother
## Umbra, Draft 59).
func npcs() -> PackedStringArray:
	var ids := PackedStringArray()
	for tree: TreeDef in trees:
		ids.append(tree.npc)
	for quest: SideQuestDef in side_quests:
		if not ids.has(quest.npc):
			ids.append(quest.npc)
	return ids


func tree_of(npc: String) -> TreeDef:
	for tree: TreeDef in trees:
		if tree.npc == npc:
			return tree
	return null


## The NPC's side line, in order.
func line_of(npc: String) -> Array[SideQuestDef]:
	var line: Array[SideQuestDef] = []
	for quest: SideQuestDef in side_quests:
		if quest.npc == npc:
			line.append(quest)
	return line


func radiant_of(npc: String) -> RadiantDef:
	for radiant: RadiantDef in radiants:
		if radiant.npc == npc:
			return radiant
	return null


## "tissue sample", "Flesh", "SMG", "spitter": a varied value in words.
func value_name(field: String, value: Variant) -> String:
	return _names.get("%s:%s" % [field, value], str(value).replace("_", " "))


func _read_names(root: String, errors: PackedStringArray) -> void:
	for item: Dictionary in _read(root, "items", errors):
		_names["item:%s" % item.get("id", "")] = str(item.get("name", "")).to_lower()
	for biome: Dictionary in _read(root, "biomes", errors):
		_names["biome:%s" % biome.get("id", "")] = str(biome.get("name", ""))
	for weapon: Dictionary in _read(root, "weapons", errors):
		_names["weapon:%s" % weapon.get("id", "")] = str(weapon.get("display_name", ""))


## Problems across files, as "folder/file: problem" lines.
func check(root: String, catalog: ItemCatalog) -> PackedStringArray:
	var problems := PackedStringArray()
	var wanted: Dictionary[String, bool] = { }
	var ids: Dictionary[String, bool] = { }
	for tree: TreeDef in trees:
		_check_tree(root, tree, catalog, wanted, ids, problems)
	for item: ItemDef in catalog.items.values():
		if item.kind == "component" and not trees.is_empty() and not wanted.has(item.id):
			problems.append("trees: no upgrade costs the component '%s'" % item.id)
	for npc: String in npcs():
		if tree_of(npc) == null:
			_check_lone_line(npc, problems)
	for quest: SideQuestDef in side_quests:
		var where: String = "side_quests/%s.json" % quest.id
		_check_npc(root, quest.npc, where, problems)
		_check_objective(root, quest.objective, catalog, where, problems)
		for id: String in quest.gives_items.keys() + quest.reward_items.keys():
			if catalog.item(id) == null:
				problems.append("%s: gives '%s', which is no item" % [where, id])
		if not quest.gives_upgrade.is_empty() and not ids.has(quest.gives_upgrade):
			problems.append("%s: gives '%s', which is no upgrade" % [where, quest.gives_upgrade])
	for radiant: RadiantDef in radiants:
		_check_radiant(root, radiant, catalog, problems)
	return problems


func _check_tree(
	root: String,
	tree: TreeDef,
	catalog: ItemCatalog,
	wanted: Dictionary[String, bool],
	ids: Dictionary[String, bool],
	problems: PackedStringArray,
) -> void:
	var where: String = "trees/%s.json" % tree.id
	_check_npc(root, tree.npc, where, problems)
	for node: UpgradeNode in tree.nodes:
		if ids.has(node.id):
			problems.append("%s: node id '%s' is used twice" % [where, node.id])
		if catalog.item(node.id) != null:
			problems.append("%s: node id '%s' is an item id" % [where, node.id])
		ids[node.id] = true
		_check_parts(node.parts, catalog, "%s: node '%s'" % [where, node.id], problems)
		for part: String in node.parts:
			wanted[part] = true
	var top: int = tree.nodes[-1].tier if not tree.nodes.is_empty() else 1
	var orders: Array = line_of(tree.npc).map(
		func(quest: SideQuestDef) -> int:
			return quest.order,
	)
	if orders != range(1, top):
		problems.append("%s: tiers 2 to %d need side quests 1 to %d" % [where, top, top - 1])


## A line with no tree runs from 1 with no gaps, and each quest says what it
## opens.
func _check_lone_line(npc: String, problems: PackedStringArray) -> void:
	var line: Array[SideQuestDef] = line_of(npc)
	for k: int in line.size():
		if line[k].order != k + 1:
			problems.append("side_quests: %s's line has a gap at %d" % [npc, k + 1])
		if line[k].opens.is_empty():
			problems.append("side_quests/%s.json: needs 'opens' (no tree)" % line[k].id)


func _check_radiant(
	root: String,
	radiant: RadiantDef,
	catalog: ItemCatalog,
	problems: PackedStringArray,
) -> void:
	var where: String = "radiant/%s.json" % radiant.id
	_check_npc(root, radiant.npc, where, problems)
	for template: Dictionary in radiant.templates:
		_check_parts(template.get("parts", { }), catalog, where, problems)
		for rules: Dictionary in RadiantDef.objectives_of(template):
			_check_objective(root, ObjectiveDef.from_dict(rules), catalog, where, problems)


## Everything an objective names must exist, and story items must fit a new pod.
func _check_objective(
	root: String,
	objective: ObjectiveDef,
	catalog: ItemCatalog,
	where: String,
	problems: PackedStringArray,
) -> void:
	var refs := {
		"biomes": objective.biome,
		"difficulties": objective.min_difficulty,
		"enemies": objective.enemy,
		"weapons": objective.weapon,
		"items": objective.item,
	}
	for folder: String in refs:
		var id: String = refs[folder]
		if id.is_empty() or FileAccess.file_exists("%s/%s/%s.json" % [root, folder, id]):
			continue
		_add_once(problems, "%s: objective names '%s', not in %s/" % [where, id, folder])
	var item: ItemDef = catalog.item(objective.item)
	var story: bool = objective.item_kind == "quest_story"
	if (
		(story or (item != null and item.kind == "quest_story"))
		and objective.count > def.max_story_items
	):
		_add_once(
			problems,
			"%s: asks for %d story items (at most %d)"
			% [where, objective.count, def.max_story_items],
		)


static func _check_parts(
	parts: Dictionary,
	catalog: ItemCatalog,
	where: String,
	problems: PackedStringArray,
) -> void:
	for part: String in parts:
		var item: ItemDef = catalog.item(part)
		if item == null or item.kind != "component":
			_add_once(problems, "%s: '%s' is not a component" % [where, part])


static func _check_npc(
	root: String,
	npc: String,
	where: String,
	problems: PackedStringArray,
) -> void:
	if not FileAccess.file_exists("%s/npcs/%s.json" % [root, npc]):
		problems.append("%s: npc '%s' has no npc file" % [where, npc])


static func _add_once(problems: PackedStringArray, problem: String) -> void:
	if not problems.has(problem):
		problems.append(problem)
