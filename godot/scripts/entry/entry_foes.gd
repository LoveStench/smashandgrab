class_name EntryFoes
extends RefCounted
## The creatures alive in the shmup, in packed arrays ([0, count) live; a
## removed one is swapped with the last). Each moves on its spawn's path
## (dive, sweep or hover, see EntryWaves), fires its pattern while on
## screen, and is removed once it leaves the bottom of the field.

enum Path {
	DIVE,
	SWEEP,
	HOVER,
}

const SWEEP_FREQ := 1.6 ## Radians a second of the sweep's weave.
const LEAVE_SPEED_SCALE := 1.6 ## A hoverer leaves faster than it came.
const FIRE_ABOVE := 0.8 ## Foes only fire above this share of the height.
const HIT_FLASH := 0.08

var defs: Array[EntryFoeDef] = []
var capacity: int = 0
var count: int = 0
var kinds := PackedInt32Array()
var positions := PackedVector2Array()
var health := PackedFloat32Array()
var ages := PackedFloat32Array()
var carriers := PackedByteArray()
## Seconds left of the white hit flash (the view reads it).
var flashes := PackedFloat32Array()
## Foes refused because the pool was full.
var refused: int = 0
var field_size := Vector2(405, 540)

var _paths := PackedInt32Array()
var _x0 := PackedFloat32Array()
var _amp := PackedFloat32Array()
var _stop_y := PackedFloat32Array()
var _hold := PackedFloat32Array()
var _fire_in := PackedFloat32Array()


func _init(foe_defs: Array[EntryFoeDef], cap: int, size: Vector2) -> void:
	defs = foe_defs
	capacity = maxi(cap, 1)
	field_size = size
	kinds.resize(capacity)
	positions.resize(capacity)
	health.resize(capacity)
	ages.resize(capacity)
	carriers.resize(capacity)
	flashes.resize(capacity)
	_paths.resize(capacity)
	_x0.resize(capacity)
	_amp.resize(capacity)
	_stop_y.resize(capacity)
	_hold.resize(capacity)
	_fire_in.resize(capacity)


## The index of foe kind `id` in `defs`, or -1.
func kind_of(id: String) -> int:
	for k: int in defs.size():
		if defs[k].id == id:
			return k
	return -1


## Enters one foe at the top of the field; false if full or unknown.
func add(spawn: EntrySpawn) -> bool:
	var kind: int = kind_of(spawn.foe)
	if kind < 0:
		return false
	if count >= capacity:
		refused += 1
		return false
	var def: EntryFoeDef = defs[kind]
	var x: float = spawn.x * field_size.x
	kinds[count] = kind
	positions[count] = Vector2(x, -def.radius)
	health[count] = def.health
	ages[count] = 0.0
	carriers[count] = 1 if spawn.carrier else 0
	flashes[count] = 0.0
	_paths[count] = maxi(EntryWaves.PATHS.find(spawn.path), 0)
	_x0[count] = x
	_amp[count] = spawn.amp
	_stop_y[count] = spawn.stop_y * field_size.y
	_hold[count] = spawn.hold
	_fire_in[count] = def.first_shot
	count += 1
	return true


## Moves every foe, fires the patterns that are due at `target` into
## `bullets`, and removes foes that left the field. Returns volleys fired.
## `speed_scale` is for bullet speed, `fire_scale` for how often they fire.
func step(
	delta: float,
	bullets: BulletField,
	target: Vector2,
	speed_scale: float,
	fire_scale: float = 1.0,
) -> int:
	var volleys: int = 0
	var i: int = 0
	while i < count:
		ages[i] += delta
		flashes[i] = maxf(flashes[i] - delta, 0.0)
		_move(i, delta)
		if positions[i].y > field_size.y + defs[kinds[i]].radius + 8.0:
			remove(i)
			continue
		if _fire_due(i, delta * fire_scale):
			BulletPatterns.fire(bullets, defs[kinds[i]], positions[i], target, ages[i], speed_scale)
			volleys += 1
		i += 1
	return volleys


## Damages foe `i`; true if that killed it (the caller removes it).
func damage(i: int, amount: float) -> bool:
	health[i] -= amount
	flashes[i] = HIT_FLASH
	return health[i] <= 0.0


## The first foe whose body is within `radius` of `at`, or -1.
func first_touching(at: Vector2, radius: float) -> int:
	for i: int in count:
		var reach: float = defs[kinds[i]].radius + radius
		if positions[i].distance_squared_to(at) <= reach * reach:
			return i
	return -1


## The lowest foe (nearest the ship) above `below_y` overlapping the column
## `x` +- `half_width`, or -1: what the laser hits.
func laser_target(x: float, half_width: float, below_y: float) -> int:
	var best: int = -1
	for i: int in count:
		var at: Vector2 = positions[i]
		if at.y >= below_y or at.y < -defs[kinds[i]].radius:
			continue
		if absf(at.x - x) > half_width + defs[kinds[i]].radius:
			continue
		if best < 0 or at.y > positions[best].y:
			best = i
	return best


func remove(i: int) -> void:
	count -= 1
	var last: int = count
	kinds[i] = kinds[last]
	positions[i] = positions[last]
	health[i] = health[last]
	ages[i] = ages[last]
	carriers[i] = carriers[last]
	flashes[i] = flashes[last]
	_paths[i] = _paths[last]
	_x0[i] = _x0[last]
	_amp[i] = _amp[last]
	_stop_y[i] = _stop_y[last]
	_hold[i] = _hold[last]
	_fire_in[i] = _fire_in[last]


func _move(i: int, delta: float) -> void:
	var def: EntryFoeDef = defs[kinds[i]]
	var at: Vector2 = positions[i]
	match _paths[i]:
		Path.SWEEP:
			at.y += def.speed * delta
			at.x = _x0[i] + _amp[i] * sin(ages[i] * SWEEP_FREQ)
		Path.HOVER:
			if at.y < _stop_y[i] and _hold[i] > 0.0:
				at.y = minf(at.y + def.speed * delta, _stop_y[i])
			elif _hold[i] > 0.0:
				_hold[i] -= delta
			else:
				at.y += def.speed * LEAVE_SPEED_SCALE * delta
		_:
			at.y += def.speed * delta
	positions[i] = at


func _fire_due(i: int, delta: float) -> bool:
	var def: EntryFoeDef = defs[kinds[i]]
	if def.pattern == "none" or positions[i].y < 0.0:
		return false
	if positions[i].y > field_size.y * FIRE_ABOVE:
		return false
	_fire_in[i] -= delta
	if _fire_in[i] > 0.0:
		return false
	_fire_in[i] += def.fire_every
	return true
