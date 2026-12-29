class_name BitGrains
extends RefCounted
## Bits on the ground as single pixels, one pixel per bit (DESIGN §9, Draft
## 23). Packed arrays, no node per pixel; BitGrainView draws them in one
## batch. A burst throws pixels outward; after bounce_seconds they rest and
## the magnet may take them, pulling each straight in. Pixels never merge on
## landing. At grain_cap a resting pixel's value folds into a nearby resting
## pixel (which then shows as a 2x2 nugget), so no bit is ever lost. Folds
## take resting pixels round-robin and look only FOLD_WINDOW slots ahead for
## the nearest, so a fold costs the same at any cap. Each pixel has a seeded hue index on the prismatic wheel and a
## twinkle phase. Pixels [0, moving) bounce or are pulled and are stepped every
## tick; pixels [moving, count) rest and only meet the magnet scan, a quarter
## a tick. Collected value is summed per tick in collected_value.

const RADIUS := 1.0
## Resting pixels check the magnet one tick in this many, staggered.
const MAGNET_STAGGER := 4
## Ages are float32; a pixel this close to bounce_seconds counts as resting.
const AGE_EPSILON := 0.001
## Resting slots a fold searches for the nearest pixel to fold into.
const FOLD_WINDOW := 32
## Above this share of the cap a burst throws one pixel per CROWDED_BITS
## bits, worth more each: style ranks triple the bits (Draft 37), and every
## pixel past the cap costs a fold.
const CROWDED := 0.8
const CROWDED_BITS := 3
const CLEAN := 0
const MOVED := 1
const RESLOTTED := 2

var count: int = 0
var moving: int = 0
var capacity: int = 0
var positions := PackedVector2Array()
## Bits each pixel is worth: 1, or more after a fold at the cap.
var values := PackedInt32Array()
## Hue index on the wheel, 0 to grain_hues - 1.
var hues := PackedByteArray()
## Twinkle phase, 0-255.
var phases := PackedByteArray()
var ages := PackedFloat32Array()
var pulled := PackedByteArray()
## Where a pixel changed since the view last drew it (the view clears it):
## MOVED (redraw its place) or RESLOTTED (a different pixel now sits in the
## slot: redraw its place and colour).
var dirty := PackedByteArray()
## Bits collected since clear_collected(), and where the last one arrived.
var collected_value: int = 0
var collected_pixels: int = 0
var collected_at := Vector2.ZERO

var _rules: LootRulesDef
var _velocities := PackedVector2Array()
var _fold_cursor: int = 0
var _rng := RandomNumberGenerator.new()
var _tick: int = 0
## Pixels of fountain bursts waiting for their wave, with seconds left.
var _pending_at := PackedVector2Array()
var _pending_scales := PackedFloat32Array()
var _pending_delays := PackedFloat32Array()


func _init(rules: LootRulesDef, rng_seed: int) -> void:
	_rules = rules
	_rng.seed = rng_seed
	capacity = maxi(rules.grain_cap, 1)
	positions.resize(capacity)
	values.resize(capacity)
	hues.resize(capacity)
	phases.resize(capacity)
	ages.resize(capacity)
	pulled.resize(capacity)
	dirty.resize(capacity)
	_velocities.resize(capacity)


## Throws `bits` pixels out from `at`. With `waves` above 1, pixel k comes out
## in wave k % waves, one wave every burst_wave_interval.
func burst(at: Vector2, bits: int, waves: int = 1, speed_scale: float = 1.0) -> void:
	var wave_count: int = maxi(waves, 1)
	if wave_count == 1 and count >= capacity * CROWDED:
		spill(at, bits, ceili(float(bits) / CROWDED_BITS), speed_scale)
		return
	for k: int in maxi(bits, 0):
		var wave: int = k % wave_count
		if wave == 0:
			_add(at, 1, true, speed_scale)
		else:
			_pending_at.append(at)
			_pending_scales.append(speed_scale)
			_pending_delays.append(wave * _rules.burst_wave_interval)


## Adds `bits` pixels worth 1 each at `at`, flying out if `bounce`.
func add(at: Vector2, bits: int, bounce: bool = false, speed_scale: float = 1.0) -> void:
	for k: int in maxi(bits, 0):
		_add(at, 1, bounce, speed_scale)


## Spills `value` bits as at most `max_pixels` pixels flying out from `at`
## (an item folded into bits); the value is shared out so none is lost.
func spill(at: Vector2, value: int, max_pixels: int, speed_scale: float = 1.0) -> void:
	var pixels: int = clampi(value, 0, maxi(max_pixels, 1))
	for k: int in pixels:
		_add(at, value / pixels + (1 if k < value % pixels else 0), true, speed_scale)


## Pixels still waiting for their wave.
func pending_count() -> int:
	return _pending_delays.size()


## Bits on the ground (pending waves included).
func total_value() -> int:
	var total: int = _pending_delays.size()
	for i: int in count:
		total += values[i]
	return total


func clear_collected() -> void:
	collected_value = 0
	collected_pixels = 0


## Moves pixels and runs the magnet (radius `magnet` px round `player_pos`).
func step(delta: float, grid: RoomGrid, player_pos: Vector2, magnet: float) -> void:
	_tick += 1
	if not _pending_delays.is_empty():
		_release_waves(delta)
	var bounce_end: float = _rules.bounce_seconds - AGE_EPSILON
	var i: int = 0
	while i < moving:
		if pulled[i] == 1:
			if _pull(i, delta, player_pos):
				_collect(i)
				continue
		else:
			ages[i] += delta
			_bounce(i, delta, grid)
			if ages[i] >= bounce_end:
				_come_to_rest(i)
				continue
		i += 1
	_scan_magnet(player_pos, magnet * magnet)


func _add(at: Vector2, value: int, bounce: bool, speed_scale: float) -> void:
	if count >= capacity and not _fold_one():
		_fold_into_nearest(at, value)
		return
	var i: int = count
	count += 1
	positions[i] = at
	values[i] = value
	hues[i] = _rng.randi_range(0, maxi(_rules.grain_hues, 1) - 1)
	phases[i] = _rng.randi_range(0, 255)
	pulled[i] = 0
	dirty[i] = RESLOTTED
	_velocities[i] = Vector2.ZERO
	if not bounce:
		ages[i] = _rules.bounce_seconds
		return
	ages[i] = 0.0
	var speed: float = _rng.randf_range(_rules.bounce_speed_min, _rules.bounce_speed_max)
	_velocities[i] = Vector2.from_angle(_rng.randf() * TAU) * speed * speed_scale
	_swap(i, moving)
	moving += 1


## Counts down the pending pixels and bursts out those whose wave is due, in
## the order they were queued (so a seed gives the same pixels).
func _release_waves(delta: float) -> void:
	var k: int = 0
	while k < _pending_delays.size():
		_pending_delays[k] -= delta
		if _pending_delays[k] > 0.0:
			k += 1
			continue
		_add(_pending_at[k], 1, true, _pending_scales[k])
		_pending_at.remove_at(k)
		_pending_scales.remove_at(k)
		_pending_delays.remove_at(k)


## Resting pixels inside the magnet start being pulled; one in MAGNET_STAGGER
## of them is checked each tick.
func _scan_magnet(player_pos: Vector2, magnet_sq: float) -> void:
	var j: int = moving + _tick % MAGNET_STAGGER
	while j < count:
		if positions[j].distance_squared_to(player_pos) <= magnet_sq:
			_send_in(j)
		j += MAGNET_STAGGER


## Sets every resting pixel within `reach` of `at` flying to the player.
func pull_near(at: Vector2, reach: float) -> void:
	for j: int in range(moving, count):
		if positions[j].distance_squared_to(at) <= reach * reach:
			_send_in(j)


## A pixel worth `value` that flies to the player from `at` at once, however far.
func send(at: Vector2, value: int) -> void:
	if value <= 0:
		return
	_add(at, value, false, 1.0)
	var last: int = count - 1
	if last >= moving and positions[last] == at:
		_send_in(last)


## Resting pixel j starts flying to the player.
func _send_in(j: int) -> void:
	_swap(j, moving)
	pulled[moving] = 1
	_velocities[moving] = Vector2.ZERO
	moving += 1


func _come_to_rest(i: int) -> void:
	moving -= 1
	_swap(i, moving)
	ages[moving] = _rules.bounce_seconds
	_velocities[moving] = Vector2.ZERO


## Flies a bouncing pixel on; in a clear cell (no wall or gap next to it) it
## just moves, as GridMover's own fast path does, without the call.
func _bounce(i: int, delta: float, grid: RoomGrid) -> void:
	var motion: Vector2 = _velocities[i] * delta
	if grid.is_clear(RoomGrid.world_to_cell(positions[i]), true):
		positions[i] += motion
	else:
		positions[i] = GridMover.move(grid, positions[i], motion, RADIUS, true)
	_moved(i)
	_velocities[i] *= maxf(0.0, 1.0 - _rules.bounce_drag * delta)


## Pulls pixel i straight at the player, speeding up; true once close enough.
## A pulled pixel flies over walls (no collision): it is one pixel inside the
## magnet radius for a fraction of a second, and skipping the wall test
## keeps a stream of hundreds cheap (perf probe).
func _pull(i: int, delta: float, player_pos: Vector2) -> bool:
	var to_player: Vector2 = player_pos - positions[i]
	var distance: float = to_player.length()
	if distance <= _rules.pickup_reach:
		return true
	var speed: float = minf(_velocities[i].length() + _rules.pull_accel * delta, _rules.pull_speed)
	_velocities[i] = to_player / distance * speed
	var step: float = minf(speed * delta, distance)
	positions[i] += to_player / distance * step
	_moved(i)
	return distance - step <= _rules.pickup_reach


func _moved(i: int) -> void:
	if dirty[i] == CLEAN:
		dirty[i] = MOVED


func _collect(i: int) -> void:
	collected_value += values[i]
	collected_pixels += 1
	collected_at = positions[i]
	_swap_remove(i)


## At the cap: folds the next resting pixel (round-robin) into the nearest
## of the FOLD_WINDOW resting pixels after it. False if fewer than two rest.
func _fold_one() -> bool:
	var resting: int = count - moving
	if resting < 2:
		return false
	var offset: int = _fold_cursor % resting
	_fold_cursor += 1
	var victim: int = moving + offset
	var target: int = -1
	var best_sq: float = INF
	for k: int in mini(FOLD_WINDOW, resting - 1):
		var j: int = moving + (offset + 1 + k) % resting
		var d: float = positions[j].distance_squared_to(positions[victim])
		if d < best_sq:
			target = j
			best_sq = d
	values[target] += values[victim]
	dirty[target] = RESLOTTED
	_swap_remove(victim)
	return true


## No room and nothing to fold (everything is moving): the new value joins
## the nearest pixel.
func _fold_into_nearest(at: Vector2, value: int) -> void:
	var target: int = 0
	var best_sq: float = INF
	for j: int in count:
		var d: float = positions[j].distance_squared_to(at)
		if d < best_sq:
			target = j
			best_sq = d
	values[target] += value
	dirty[target] = RESLOTTED


## Removes pixel i, keeping the moving region packed at the front.
func _swap_remove(i: int) -> void:
	if i < moving:
		moving -= 1
		_copy(moving, i)
		i = moving
	count -= 1
	_copy(count, i)


func _swap(a: int, b: int) -> void:
	if a == b:
		return
	var at: Vector2 = positions[a]
	var velocity: Vector2 = _velocities[a]
	var value: int = values[a]
	var hue: int = hues[a]
	var phase: int = phases[a]
	var age: float = ages[a]
	var pull: int = pulled[a]
	_copy(b, a)
	positions[b] = at
	_velocities[b] = velocity
	values[b] = value
	hues[b] = hue
	phases[b] = phase
	ages[b] = age
	pulled[b] = pull
	dirty[b] = RESLOTTED


func _copy(from: int, to: int) -> void:
	dirty[to] = RESLOTTED
	if from == to:
		return
	positions[to] = positions[from]
	_velocities[to] = _velocities[from]
	values[to] = values[from]
	hues[to] = hues[from]
	phases[to] = phases[from]
	ages[to] = ages[from]
	pulled[to] = pulled[from]
