class_name SlotGraph
extends RefCounted
## The room graph of a level on a grid of slots (Stage 4 plan D2): grown from
## the dock slot by slot, so every room is connected by construction, then
## given a few loops and vents. Edges are typed: OPEN doorways (the generator
## later turns some into BULKHEAD or BIT doors) and VENT links the swarm uses.
## Pure and seeded: iteration is in insertion order, never hash order.

const OPEN := "open"
const BULKHEAD := "bulkhead"
const BIT := "bit"
const VENT := "vent"
## Edge types the player walks through (a bit door once paid for).
const WALKED: Array[String] = [OPEN, BULKHEAD, BIT]
const DIRS: Dictionary[String, Vector2i] = {
	"N": Vector2i(0, -1),
	"E": Vector2i(1, 0),
	"S": Vector2i(0, 1),
	"W": Vector2i(-1, 0),
}
const OPPOSITE: Dictionary[String, String] = { "N": "S", "S": "N", "E": "W", "W": "E" }

var size := Vector2i.ZERO
## Slots in the order they were added (the dock first).
var slots: Array[Vector2i] = []
var _edges: Dictionary[Vector2i, Dictionary] = { }
## What walked_dirs and walked_to found, until an edge of the slot changes: the
## searches ask for them many times over. Not to be changed by callers.
var _dirs: Dictionary[Vector2i, PackedStringArray] = { }
var _next: Dictionary[Vector2i, Array] = { }


func _init(grid_size: Vector2i = Vector2i.ZERO) -> void:
	size = grid_size


func has(slot: Vector2i) -> bool:
	return _edges.has(slot)


func in_grid(slot: Vector2i) -> bool:
	return slot.x >= 0 and slot.y >= 0 and slot.x < size.x and slot.y < size.y


func add(slot: Vector2i) -> void:
	if not has(slot):
		slots.append(slot)
		_edges[slot] = { }


## The edge type from `slot` towards `dir`, or "" if none.
func edge(slot: Vector2i, dir: String) -> String:
	return str(_edges.get(slot, { }).get(dir, ""))


## Sets the edge both ways (an empty type removes it).
func set_edge(slot: Vector2i, dir: String, type: String) -> void:
	var other: Vector2i = slot + DIRS[dir]
	if not has(slot) or not has(other):
		return
	for changed: Vector2i in [slot, other]:
		_dirs.erase(changed)
		_next.erase(changed)
	if type.is_empty():
		_edges[slot].erase(dir)
		_edges[other].erase(OPPOSITE[dir])
	else:
		_edges[slot][dir] = type
		_edges[other][OPPOSITE[dir]] = type


## Directions with an edge the player walks through, in N E S W order.
func walked_dirs(slot: Vector2i) -> PackedStringArray:
	if _dirs.has(slot):
		return _dirs[slot]
	var dirs := PackedStringArray()
	for dir: String in DIRS:
		if WALKED.has(edge(slot, dir)):
			dirs.append(dir)
	_dirs[slot] = dirs
	return dirs


## The rooms those directions lead to, in the same order.
func walked_to(slot: Vector2i) -> Array:
	if _next.has(slot):
		return _next[slot]
	var rooms: Array[Vector2i] = []
	for dir: String in walked_dirs(slot):
		rooms.append(slot + DIRS[dir])
	_next[slot] = rooms
	return rooms


func degree(slot: Vector2i) -> int:
	return walked_dirs(slot).size()


## Grows from `start` to `target` slots, picking a random open neighbour of
## the rooms so far each step.
func grow(rng: RandomNumberGenerator, start: Vector2i, target: int) -> void:
	add(start)
	var frontier: Array[Array] = []
	_push_frontier(start, frontier)
	while slots.size() < target and not frontier.is_empty():
		var pick: Array = frontier.pop_at(rng.randi_range(0, frontier.size() - 1))
		var to: Vector2i = pick[0] + DIRS[pick[1]]
		if has(to):
			continue
		add(to)
		set_edge(pick[0], pick[1], OPEN)
		_push_frontier(to, frontier)


func _push_frontier(slot: Vector2i, frontier: Array[Array]) -> void:
	for dir: String in DIRS:
		var to: Vector2i = slot + DIRS[dir]
		if in_grid(to) and not has(to):
			frontier.append([slot, dir])


## Neighbouring rooms not yet linked get a doorway (`loop_chance`) or else
## a vent (`vent_chance`). East and south pairs, in slot order.
func add_loops(rng: RandomNumberGenerator, loop_chance: float, vent_chance: float) -> void:
	for slot: Vector2i in slots:
		for dir: String in ["E", "S"]:
			if not has(slot + DIRS[dir]) or not edge(slot, dir).is_empty():
				continue
			if rng.randf() < loop_chance:
				set_edge(slot, dir, OPEN)
			elif rng.randf() < vent_chance:
				set_edge(slot, dir, VENT)


## Rooms walked from any of `starts` (bit doors count as open), by steps.
func distances(starts: Array[Vector2i]) -> Dictionary[Vector2i, int]:
	var dist: Dictionary[Vector2i, int] = { }
	var queue: Array[Vector2i] = []
	for start: Vector2i in starts:
		dist[start] = 0
		queue.append(start)
	var head: int = 0
	while head < queue.size():
		var slot: Vector2i = queue[head]
		head += 1
		for to: Vector2i in walked_to(slot):
			if not dist.has(to):
				dist[to] = dist[slot] + 1
				queue.append(to)
	return dist


## True if every other room is still walked to from `start` without `slot`.
func can_do_without(slot: Vector2i, start: Vector2i) -> bool:
	var seen: Dictionary[Vector2i, bool] = { start: true }
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var at: Vector2i = stack.pop_back()
		for to: Vector2i in walked_to(at):
			if to != slot and not seen.has(to):
				seen[to] = true
				stack.append(to)
	return seen.size() == slots.size() - 1


## The room farthest from `starts` among `pool` (first in slot order on a
## tie), or (-1, -1) if the pool is empty.
func farthest(starts: Array[Vector2i], pool: Array[Vector2i]) -> Vector2i:
	var dist: Dictionary[Vector2i, int] = distances(starts)
	var best := Vector2i(-1, -1)
	var best_dist: int = -1
	for slot: Vector2i in pool:
		if dist.get(slot, -1) > best_dist:
			best = slot
			best_dist = dist[slot]
	return best


## Splits the rooms into `count` zones: the first grows from `start`, each
## next from the room farthest from the zones so far; zones then grow along
## walked edges, nearest first. Returns each room's zone index.
func zones(start: Vector2i, count: int) -> Dictionary[Vector2i, int]:
	var seeds: Array[Vector2i] = [start]
	while seeds.size() < mini(count, slots.size()):
		seeds.append(farthest(seeds, slots))
	var zone: Dictionary[Vector2i, int] = { }
	var queue: Array[Vector2i] = []
	for k: int in seeds.size():
		zone[seeds[k]] = k
		queue.append(seeds[k])
	var head: int = 0
	while head < queue.size():
		var slot: Vector2i = queue[head]
		head += 1
		for to: Vector2i in walked_to(slot):
			if not zone.has(to):
				zone[to] = zone[slot]
				queue.append(to)
	return zone
