class_name SpotFiller
extends RefCounted
## Turns a stitched level's spots into things (Stage 4 plan D4), from the
## generator budgets at the hulk's danger: one nest per nest room,
## vending machines, containers (every spot in the vault), roaming packs,
## sleepers from the biome's weighted mix (with per-level caps from the
## generator data), horde spawn points and quest items. Spots
## left empty become floor. Nothing goes in the dock but its own marks;
## rooms next to the dock get half the sleepers; the vault gets none.

const VENDING_ORDER: Array[String] = ["H", "G"]
## Where extra sleepers round a spot go, in order.
const AROUND: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(1, -1),
	Vector2i(-1, -1),
]

var _content: LevelContent
var _gen: GenDef
var _rng: RandomNumberGenerator
var _level: GeneratedLevel
## Slot -> mark -> spot tiles in reading order.
var _spots: Dictionary[Vector2i, Dictionary] = { }
var _dist: Dictionary[Vector2i, int] = { }
## Sleepers placed so far per enemy id (for the caps).
var _placed: Dictionary[String, int] = { }
## Prop container id -> footprint, and the ids in a fixed order (Draft 47).
var _prop_sizes: Dictionary[String, Vector2i] = { }
var _prop_ids := PackedStringArray()


func _init(content: LevelContent, rng: RandomNumberGenerator, level: GeneratedLevel) -> void:
	_content = content
	_gen = content.gen
	_rng = rng
	_level = level
	var ids: Array = _gen.prop_weights.keys()
	ids.sort()
	for id: String in ids:
		_prop_ids.append(id)
		_prop_sizes[id] = GameData.container(id).footprint()


func fill() -> void:
	_collect()
	_dist = _level.graph.distances([_level.dock])
	_fill_quests()
	_fill_nests()
	_fill_vending()
	_fill_containers()
	_fill_packs()
	_fill_sleepers()
	_clear_leftovers()


func _collect() -> void:
	for slot: Vector2i in _level.graph.slots:
		_spots[slot] = { }
	var spot: PackedByteArray = _level.marks_table("encmsQ")
	for i: int in _level.cells.size():
		if spot[_level.cells[i]] == 0:
			continue
		var cell := Vector2i(i % _level.width, floori(float(i) / _level.width))
		var ch: String = _level.char_at(cell)
		var slot: Vector2i = GeneratedLevel.slot_of(cell)
		if not _spots[slot].has(ch):
			var list: Array[Vector2i] = []
			_spots[slot][ch] = list
		(_spots[slot][ch] as Array[Vector2i]).append(cell)


## A copy of the spot list (callers may change it).
func _spots_of(slot: Vector2i, mark: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if _spots.has(slot) and _spots[slot].has(mark):
		found.assign(_spots[slot][mark])
	return found


func _fill_quests() -> void:
	for quest_id: String in _level.quest_rooms:
		var spots: Array[Vector2i] = _spots_of(_level.quest_rooms[quest_id], "Q")
		if not spots.is_empty():
			_level.quest_items[spots[0]] = _content.quests[quest_id].item


func _fill_nests() -> void:
	for slot: Vector2i in _level.nests:
		var spots: Array[Vector2i] = _spots_of(slot, "n")
		if not spots.is_empty():
			_level.set_char(spots[_rng.randi_range(0, spots.size() - 1)], "N")


## Vending machines on random spots outside the vault, kinds in turn.
func _fill_vending() -> void:
	var pool: Array[Vector2i] = []
	for slot: Vector2i in _level.graph.slots:
		if slot != _level.vault:
			pool.append_array(_spots_of(slot, "m"))
	_shuffle(pool)
	for k: int in mini(_gen.vending_count, pool.size()):
		var mark: String = VENDING_ORDER[k % VENDING_ORDER.size()]
		_level.set_char(pool[k], mark)


func _fill_containers() -> void:
	for slot: Vector2i in _level.graph.slots:
		var always: bool = slot == _level.vault
		for cell: Vector2i in _spots_of(slot, "c"):
			if not always and _rng.randf() >= _gen.container_fill:
				continue
			if _level.char_at(cell) != "c" or _try_prop(cell):
				continue
			var locker: bool = _rng.randf() < _gen.locker_share and not _locker_near(cell)
			_level.set_char(cell, "L" if locker else "C")


## Sometimes puts a biome prop on a container spot instead (Draft 47), if
## the rolled prop fits there (PropPlacer). Returns true if it did.
func _try_prop(cell: Vector2i) -> bool:
	if _prop_ids.is_empty() or _rng.randf() >= _gen.prop_share:
		return false
	var mix: Dictionary = _prop_mix(cell)
	var weights := PackedFloat32Array()
	for id: String in _prop_ids:
		weights.append(float(mix.get(id, 0.0)))
	var id: String = _prop_ids[HulkTiles.pick(weights, _rng.randf())]
	var at: Vector2i = PropPlacer.spot_near(_level, cell, _prop_sizes[id])
	if at == PropPlacer.NOWHERE:
		return false
	PropPlacer.place(_level, at, _prop_sizes[id], LevelLayout.PROP_CHARS.find_key(id))
	return true


## The biome's own mix of props (Draft 109), else the generator's.
func _prop_mix(cell: Vector2i) -> Dictionary:
	var biome: BiomeDef = _content.biomes.get(_level.biome_at(cell))
	return _gen.prop_weights if biome == null or biome.prop_weights.is_empty() else biome.prop_weights


## True if a locker stands on any of the 8 cells round `cell` (lockers side
## by side or stacked look odd, Draft 28; the spot gets a crate instead).
func _locker_near(cell: Vector2i) -> bool:
	for step: Vector2i in AROUND:
		if _level.char_at(cell + step) == "L":
			return true
	return false


## Each pack sleeps on a spot in a plain room two or more rooms in and
## patrols to a spot in a neighbouring room.
func _fill_packs() -> void:
	var starts: Array[Vector2i] = []
	for slot: Vector2i in _level.graph.slots:
		if _sleeps(slot) and _dist.get(slot, 0) >= 2 and not _free_spots(slot).is_empty():
			starts.append(slot)
	_shuffle(starts)
	var placed: int = 0
	for slot: Vector2i in starts:
		if placed >= _gen.packs_for(_level.hulk.danger):
			return
		if _free_spots(slot).is_empty():
			continue
		var start: Vector2i = _take_spot(slot)
		var turn: Vector2i = _patrol_turn(slot)
		if turn.x < 0:
			_level.set_char(start, "e")
			continue
		_level.set_char(start, "K")
		_level.set_char(turn, "k")
		placed += 1


## A free sleeper spot in a walked neighbour of `slot`, or (-1, -1).
func _patrol_turn(slot: Vector2i) -> Vector2i:
	for dir: String in _level.graph.walked_dirs(slot):
		var other: Vector2i = slot + SlotGraph.DIRS[dir]
		if other != _level.vault and not _free_spots(other).is_empty():
			return _take_spot(other)
	return Vector2i(-1, -1)


func _free_spots(slot: Vector2i) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	for cell: Vector2i in _spots_of(slot, "e"):
		if _level.char_at(cell) == "e":
			free.append(cell)
	return free


func _take_spot(slot: Vector2i) -> Vector2i:
	var free: Array[Vector2i] = _free_spots(slot)
	var cell: Vector2i = free[_rng.randi_range(0, free.size() - 1)]
	_level.set_char(cell, ".")
	return cell


func _sleeps(slot: Vector2i) -> bool:
	var kind: String = _level.kinds[slot]
	return kind != GeneratedLevel.DOCK and kind != GeneratedLevel.VAULT


## The budget per room, shared over its free spots in turn; extras stand on
## the floor round their spot. Past sleepers_max in all, every room's share
## shrinks by the same factor.
func _fill_sleepers() -> void:
	var budget: int = _gen.sleepers_for(_level.hulk.danger)
	var planned: int = 0
	for slot: Vector2i in _level.graph.slots:
		if _sleeps(slot) and not _free_spots(slot).is_empty():
			planned += _room_sleepers(slot, budget)
	var scale: float = minf(1.0, float(_gen.sleepers_max) / maxf(planned, 1.0))
	for slot: Vector2i in _level.graph.slots:
		var spots: Array[Vector2i] = _free_spots(slot)
		if not _sleeps(slot) or spots.is_empty():
			continue
		var count: int = floori(_room_sleepers(slot, budget) * scale)
		var biome: BiomeDef = _content.biomes[_level.biome_of[slot]]
		for k: int in count:
			_place_sleeper(spots[k % spots.size()], floori(float(k) / spots.size()), biome)


## A room's share: the full budget two or more rooms in, half next to the dock.
func _room_sleepers(slot: Vector2i, budget: int) -> int:
	return budget if _dist.get(slot, 0) >= 2 else floori(budget / 2.0)


func _place_sleeper(spot: Vector2i, ring: int, biome: BiomeDef) -> void:
	var cell: Vector2i = spot
	if ring > 0:
		if ring > AROUND.size():
			return
		cell = spot + AROUND[ring - 1]
		if _level.char_at(cell) != ".":
			return
	var id: String = _roll_sleeper(biome)
	var mark: String = SpotFiller.enemy_mark(id)
	if not mark.is_empty():
		_level.set_char(cell, mark)


## An infested hulk's creature, as often as its share says (no level cap), or
## a pick from the biome's mix.
func _roll_sleeper(biome: BiomeDef) -> String:
	var kind: InfestationDef = _content.infestations.kinds.get(_level.hulk.infestation)
	if kind != null and _rng.randf() < kind.sleepers:
		return kind.creature
	return _roll_native(biome)


## A weighted pick from the biome's mix; a kind this difficulty does not
## hold, or a pick past its level cap, becomes the biome's filler. Counts what it returns.
func _roll_native(biome: BiomeDef) -> String:
	var id: String = biome.roll_sleeper(_rng.randi_range(0, maxi(biome.sleeper_total() - 1, 0)))
	if not _level.hulk.difficulty.may_sleep(id):
		id = biome.filler()
	var cap: int = _level.hulk.difficulty.sleeper_cap(_gen.sleeper_cap(id))
	if cap >= 0 and _placed.get(id, 0) >= cap:
		id = biome.filler()
	_placed[id] = _placed.get(id, 0) + 1
	return id


## The layout character for an enemy id ("" if it has none).
static func enemy_mark(id: String) -> String:
	for mark: String in LevelLayout.ENEMY_CHARS:
		if LevelLayout.ENEMY_CHARS[mark] == id:
			return mark
	return ""


func _clear_leftovers() -> void:
	for slot: Vector2i in _level.graph.slots:
		for mark: String in _spots[slot]:
			for cell: Vector2i in _spots[slot][mark]:
				var ch: String = _level.char_at(cell)
				if ch == "s":
					_level.set_char(cell, "S")
				elif "encmQ".contains(ch):
					_level.set_char(cell, ".")


func _shuffle(items: Array[Vector2i]) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var held: Vector2i = items[i]
		items[i] = items[j]
		items[j] = held
