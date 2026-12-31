class_name LevelPlanner
extends RefCounted
## Decides what each room of a grown SlotGraph is for (Stage 4 plan): biome
## zones, quest rooms, life pods spread by distance (each made a dead end
## against the hull),
## the vault behind a bit door (a dead end) and nests, then which
## doorways get bulkheads (every zone border, and some others). Writes into a
## GeneratedLevel. Returns problems (empty if the plan worked).

var _content: LevelContent
var _gen: GenDef
var _rng: RandomNumberGenerator
var _level: GeneratedLevel


func _init(content: LevelContent, rng: RandomNumberGenerator, level: GeneratedLevel) -> void:
	_content = content
	_gen = content.gen
	_rng = rng
	_level = level


func plan() -> PackedStringArray:
	var problems := PackedStringArray()
	_assign_biomes()
	for slot: Vector2i in _level.graph.slots:
		_level.kinds[slot] = GeneratedLevel.ROOM
	_level.kinds[_level.dock] = GeneratedLevel.DOCK
	problems.append_array(_place_quests())
	problems.append_array(_place_pods())
	_place_vault()
	_place_nests()
	_place_bulkheads()
	return problems


func _assign_biomes() -> void:
	var biomes: PackedStringArray = _level.hulk.biomes
	var zone: Dictionary[Vector2i, int] = _level.graph.zones(_level.dock, biomes.size())
	for slot: Vector2i in _level.graph.slots:
		_level.biome_of[slot] = biomes[zone.get(slot, 0)]


## Plain rooms (not yet given a purpose) at least `min_dist` from the dock.
func _free_rooms(min_dist: int) -> Array[Vector2i]:
	var dist: Dictionary[Vector2i, int] = _level.graph.distances([_level.dock])
	var free: Array[Vector2i] = []
	for slot: Vector2i in _level.graph.slots:
		if _level.kinds[slot] == GeneratedLevel.ROOM and dist.get(slot, 0) >= min_dist:
			free.append(slot)
	return free


## A dead end two or more rooms from the dock becomes the vault; its one
## doorway becomes a bit door. No dead end, no vault.
func _place_vault() -> void:
	var ends: Array[Vector2i] = []
	for slot: Vector2i in _free_rooms(2):
		if _level.graph.degree(slot) == 1:
			ends.append(slot)
	if ends.is_empty():
		return
	var vault: Vector2i = ends[_rng.randi_range(0, ends.size() - 1)]
	_level.vault = vault
	_level.kinds[vault] = GeneratedLevel.VAULT
	_level.graph.set_edge(vault, _level.graph.walked_dirs(vault)[0], SlotGraph.BIT)


## Each active quest whose biome this hulk has gets a room of that biome:
## the quietest (fewest doorways), then farthest, at least two rooms in if
## possible.
func _place_quests() -> PackedStringArray:
	var problems := PackedStringArray()
	for quest: QuestDef in _content.active_quests():
		if not _level.hulk.holds_quest(quest.biome):
			continue
		var slot: Vector2i = _quest_room(quest.biome, 2)
		if slot.x < 0:
			slot = _quest_room(quest.biome, 1)
		if slot.x < 0:
			problems.append("no %s room for quest '%s'" % [quest.biome, quest.id])
			continue
		_level.kinds[slot] = GeneratedLevel.QUEST
		_level.quest_rooms[quest.id] = slot
	return problems


func _quest_room(biome: String, min_dist: int) -> Vector2i:
	var dist: Dictionary[Vector2i, int] = _level.graph.distances([_level.dock])
	var best := Vector2i(-1, -1)
	for slot: Vector2i in _free_rooms(min_dist):
		if _level.biome_of[slot] != biome:
			continue
		if best.x < 0 or _quieter(slot, best, dist):
			best = slot
	return best


func _quieter(a: Vector2i, b: Vector2i, dist: Dictionary[Vector2i, int]) -> bool:
	var da: int = _level.graph.degree(a)
	var db: int = _level.graph.degree(b)
	return da < db or (da == db and dist[a] > dist[b])


## Life pods by level size, each the room farthest from the dock and the pods
## so far that is, or can be made, a dead end (Draft 40: one way in, so you
## fire one way) whose pod wall is on the hull: no room behind it (Draft 42).
## Too few such rooms is a problem, so the generator tries the next seed.
func _place_pods() -> PackedStringArray:
	var wanted: int = _gen.pods_for(_level.room_count())
	for k: int in wanted:
		var starts: Array[Vector2i] = [_level.dock]
		starts.append_array(_level.pods)
		var slot: Vector2i = _level.graph.farthest(starts, _ends())
		if slot.x < 0:
			return PackedStringArray(["%d of %d pods fit on the hull" % [k, wanted]])
		_level.pods.append(slot)
		_level.kinds[slot] = GeneratedLevel.POD
		_close_off(slot, _hull_door(slot, _level.graph.distances([_level.dock])))
	return PackedStringArray()


## Free rooms the level does not need to pass through (closing all but one of
## their doorways strands nothing) that have a way in facing a hull wall.
func _ends() -> Array[Vector2i]:
	var ends: Array[Vector2i] = []
	var dist: Dictionary[Vector2i, int] = _level.graph.distances([_level.dock])
	for slot: Vector2i in _free_rooms(1):
		if _hull_door(slot, dist).is_empty():
			continue
		if _level.graph.can_do_without(slot, _level.dock):
			ends.append(slot)
	return ends


## The doorway of `slot` to keep as a pod's way in: one whose opposite wall
## (where the pod sits) has no room behind it, the nearest the dock first
## (`dist`: steps from it); "" if there is none.
func _hull_door(slot: Vector2i, dist: Dictionary[Vector2i, int]) -> String:
	var graph: SlotGraph = _level.graph
	var keep: String = ""
	for dir: String in graph.walked_dirs(slot):
		if graph.has(slot + SlotGraph.DIRS[SlotGraph.OPPOSITE[dir]]):
			continue
		var to: Vector2i = slot + SlotGraph.DIRS[dir]
		if keep.is_empty() or dist[to] < dist[slot + SlotGraph.DIRS[keep]]:
			keep = dir
	return keep


## Leaves `slot` only the doorway towards `keep` and no vents.
func _close_off(slot: Vector2i, keep: String) -> void:
	var graph: SlotGraph = _level.graph
	for dir: String in SlotGraph.DIRS:
		if dir != keep and not graph.edge(slot, dir).is_empty():
			graph.set_edge(slot, dir, "")


## Nests by size and danger in plain rooms far enough from the dock, biomes
## with a higher nest weight first, otherwise in a shuffled order.
func _place_nests() -> void:
	var pool: Array[Vector2i] = _free_rooms(_gen.nest_min_distance)
	_shuffle(pool)
	var weight := func(slot: Vector2i) -> float:
		var biome: BiomeDef = _content.biomes.get(_level.biome_of[slot])
		return biome.nest_weight if biome != null else 1.0
	var order: Array[int] = []
	for k: int in pool.size():
		order.append(k)
	order.sort_custom(
		func(a: int, b: int) -> bool:
			var wa: float = weight.call(pool[a])
			var wb: float = weight.call(pool[b])
			return wa > wb or (wa == wb and a < b),
	)
	var wanted: int = _gen.nests_for(_level.hulk.danger, _level.room_count())
	for k: int in mini(wanted, order.size()):
		_level.nests.append(pool[order[k]])


## Doorways between biome zones always get a bulkhead; others by chance.
## Never a pod's: shutting the horde out would end the raid's last stand.
func _place_bulkheads() -> void:
	for slot: Vector2i in _level.graph.slots:
		for dir: String in ["E", "S"]:
			if _level.graph.edge(slot, dir) != SlotGraph.OPEN:
				continue
			var other: Vector2i = slot + SlotGraph.DIRS[dir]
			if _level.pods.has(slot) or _level.pods.has(other):
				continue
			var border: bool = _level.biome_of[slot] != _level.biome_of[other]
			if border or _rng.randf() < _gen.bulkhead_chance:
				_level.graph.set_edge(slot, dir, SlotGraph.BULKHEAD)


func _shuffle(items: Array[Vector2i]) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var held: Vector2i = items[i]
		items[i] = items[j]
		items[j] = held
