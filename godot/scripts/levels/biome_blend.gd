class_name BiomeBlend
extends RefCounted
## How far each cell's colours fade towards a neighbouring biome (Draft 47:
## a colour fade about a room either side of a border, ragged so it is hard
## to see where one biome ends). Every cell gets a biome (cells outside the
## rooms take the nearest room's); a cell within `radius` tiles of another
## biome fades towards it, half way at the border itself and none at the
## radius, in steps of 1/STEPS. Pure: the raid paints from it.

const STEPS := 8
const MAX_STEP := STEPS / 2
const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var width: int = 0
var height: int = 0
## Biome index per cell (row by row).
var biome := PackedInt32Array()
## The biome it fades towards, or -1.
var other := PackedInt32Array()
## How far, in 1/STEPS: 0 (none) to MAX_STEP (half way, at the border).
var step := PackedInt32Array()


## `ids`: a biome index per cell, -1 where unknown (outside the rooms).
static func build(
	size: Vector2i,
	ids: PackedInt32Array,
	radius: int,
	jitter: float,
	level_seed: int,
) -> BiomeBlend:
	var blend := BiomeBlend.new()
	blend.width = size.x
	blend.height = size.y
	blend.biome = ids.duplicate()
	blend.other = PackedInt32Array()
	blend.other.resize(ids.size())
	blend.other.fill(-1)
	blend.step = PackedInt32Array()
	blend.step.resize(ids.size())
	blend.step.fill(0)
	blend._fill_unknown()
	if radius > 0:
		blend._fade(radius, jitter, level_seed)
	return blend


func biome_at(cell: Vector2i) -> int:
	return biome[_index(cell)] if _inside(cell) else -1


func other_at(cell: Vector2i) -> int:
	return other[_index(cell)] if _inside(cell) else -1


func step_at(cell: Vector2i) -> int:
	return step[_index(cell)] if _inside(cell) else 0


## How much of `id` shows at `cell`, 0 to 1.
func share_of(cell: Vector2i, id: int) -> float:
	if not _inside(cell):
		return 0.0
	var t: float = float(step_at(cell)) / STEPS
	if biome_at(cell) == id:
		return 1.0 - t
	return t if other_at(cell) == id else 0.0


## Unknown cells take the biome of the nearest known cell (breadth first).
func _fill_unknown() -> void:
	var queue := PackedInt32Array()
	for i: int in biome.size():
		if biome[i] >= 0:
			queue.append(i)
	if queue.is_empty():
		biome.fill(0)
		return
	var head: int = 0
	while head < queue.size():
		var i: int = queue[head]
		head += 1
		for n: Vector2i in NEIGHBOURS:
			var cell: Vector2i = _cell(i) + n
			if _inside(cell) and biome[_index(cell)] < 0:
				biome[_index(cell)] = biome[i]
				queue.append(_index(cell))


## Breadth first from every border cell inward, up to `radius` tiles.
func _fade(radius: int, jitter: float, level_seed: int) -> void:
	var dist := PackedInt32Array()
	dist.resize(biome.size())
	dist.fill(-1)
	var queue := PackedInt32Array()
	for i: int in biome.size():
		var across: int = _across(i)
		if across >= 0:
			dist[i] = 0
			other[i] = across
			queue.append(i)
	var head: int = 0
	while head < queue.size():
		var i: int = queue[head]
		head += 1
		if dist[i] >= radius:
			continue
		for n: Vector2i in NEIGHBOURS:
			var cell: Vector2i = _cell(i) + n
			if not _inside(cell):
				continue
			var j: int = _index(cell)
			if dist[j] < 0 and biome[j] == biome[i]:
				dist[j] = dist[i] + 1
				other[j] = other[i]
				queue.append(j)
	_set_steps(dist, radius, jitter, level_seed)


func _set_steps(dist: PackedInt32Array, radius: int, jitter: float, level_seed: int) -> void:
	for i: int in biome.size():
		if dist[i] < 0:
			continue
		var t: float = 0.5 * (1.0 - float(dist[i]) / float(radius + 1))
		t += (HulkTiles.noise(_cell(i), level_seed, 3) - 0.5) * 2.0 * jitter
		step[i] = clampi(roundi(t * STEPS), 0, MAX_STEP)
		if step[i] == 0:
			other[i] = -1


## A different biome on a side of cell i, or -1.
func _across(i: int) -> int:
	for n: Vector2i in NEIGHBOURS:
		var cell: Vector2i = _cell(i) + n
		if _inside(cell) and biome[_index(cell)] != biome[i]:
			return biome[_index(cell)]
	return -1


func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


func _index(cell: Vector2i) -> int:
	return cell.y * width + cell.x


func _cell(i: int) -> Vector2i:
	return Vector2i(i % width, i / width)
