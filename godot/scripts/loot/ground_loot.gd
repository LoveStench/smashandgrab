class_name GroundLoot
extends RefCounted
## Loot lying in the raid, as packed arrays (one draw per layer, no node per
## piece). A burst throws pieces outward; after bounce_seconds they rest and
## the magnet may take them: a piece inside the radius is pulled in with
## acceleration and collected at the player. Bits and same-item stacks that
## land near a resting one merge into it. At ground_cap the oldest common
## piece merges into the nearest bits pile so its value is kept. Pieces
## never rest on gaps (they slide as walkers). Collections are reported in
## the collected_* arrays; the caller applies them and clears them.
## Pieces [0, moving) are bouncing or pulled and stepped every tick; pieces
## [moving, count) rest and are only scanned by the magnet, a quarter a tick.
## A fountain burst (waves above 1) holds its later waves in a small pending
## queue and releases one every burst_wave_interval; the queue costs nothing
## while it is empty.

const BITS := "bits"
const PIECE_RADIUS := 4.0
## Resting pieces check the magnet one tick in this many, staggered.
const MAGNET_STAGGER := 4
## Ages are float32; a piece this close to bounce_seconds counts as resting.
const AGE_EPSILON := 0.001

var count: int = 0
var moving: int = 0
var capacity: int = 0
var positions := PackedVector2Array()
var item_ids := PackedStringArray()
var counts := PackedInt32Array()
var tiers := PackedByteArray()
var icons := PackedInt32Array()
var ages := PackedFloat32Array()
var pulled := PackedByteArray()
## 1 where a piece changed since the view last drew it (the view clears it).
var dirty := PackedByteArray()
var collected_ids := PackedStringArray()
var collected_counts := PackedInt32Array()
var collected_tiers := PackedByteArray()
var collected_at := PackedVector2Array()
## Item ids the magnet leaves alone for now (ammo while the pool is full);
## a pulled piece of one drops back to rest where it is.
var refused: Dictionary[String, bool] = { }

var _rules: LootRulesDef
var _catalog: ItemCatalog
var _velocities := PackedVector2Array()
var _rng := RandomNumberGenerator.new()
var _tick: int = 0
## Spawn order per piece (lower = older), for merging the oldest at the cap.
var _born := PackedInt32Array()
var _next_born: int = 0
## Pieces of fountain bursts waiting for their wave, with seconds left.
var _pending_at := PackedVector2Array()
var _pending_ids := PackedStringArray()
var _pending_counts := PackedInt32Array()
var _pending_scales := PackedFloat32Array()
var _pending_delays := PackedFloat32Array()


func _init(catalog: ItemCatalog, rules: LootRulesDef, rng_seed: int) -> void:
	_catalog = catalog
	_rules = rules
	_rng.seed = rng_seed
	capacity = rules.ground_cap
	positions.resize(capacity)
	_velocities.resize(capacity)
	item_ids.resize(capacity)
	counts.resize(capacity)
	tiers.resize(capacity)
	icons.resize(capacity)
	ages.resize(capacity)
	pulled.resize(capacity)
	dirty.resize(capacity)
	_born.resize(capacity)


## Throws a drop out from `at`: bits as a few chips, one piece per item stack.
## With `waves` above 1, piece k comes out in wave k % waves, one wave every
## burst_wave_interval; `speed_scale` flings the pieces further.
func burst(at: Vector2, drop: LootDrop, waves: int = 1, speed_scale: float = 1.0) -> void:
	var ids := PackedStringArray()
	var amounts := PackedInt32Array()
	var chips: int = mini(drop.bits, _rules.bits_chips_max)
	for k: int in chips:
		ids.append(BITS)
		amounts.append(drop.bits / chips + (1 if k < drop.bits % chips else 0))
	ids.append_array(drop.ids)
	amounts.append_array(drop.counts)
	var wave_count: int = maxi(waves, 1)
	for k: int in ids.size():
		var wave: int = k % wave_count
		if wave == 0:
			add_piece(at, ids[k], amounts[k], true, speed_scale)
		else:
			_queue(at, ids[k], amounts[k], speed_scale, wave * _rules.burst_wave_interval)


## Pieces still waiting for their wave.
func pending_count() -> int:
	return _pending_delays.size()


## Adds one piece. With `bounce` it flies outward first (`speed_scale` times
## the usual speed); otherwise it lands at rest. Returns its index, the index
## it merged into, or -1 if dropped.
func add_piece(
	at: Vector2,
	item_id: String,
	amount: int,
	bounce: bool = false,
	speed_scale: float = 1.0,
) -> int:
	if amount <= 0:
		return -1
	if not bounce:
		var into: int = _merge_target(at, item_id)
		if into >= 0:
			counts[into] += amount
			return into
	if count >= capacity and not _make_room():
		return -1
	var i: int = count
	count += 1
	_set_piece(i, at, item_id, amount)
	if bounce:
		var speed: float = _rng.randf_range(_rules.bounce_speed_min, _rules.bounce_speed_max)
		_velocities[i] = Vector2.from_angle(_rng.randf() * TAU) * speed * speed_scale
		_swap(i, moving)
		i = moving
		moving += 1
	else:
		ages[i] = _rules.bounce_seconds
	return i


func clear_collected() -> void:
	collected_ids.clear()
	collected_counts.clear()
	collected_tiers.clear()
	collected_at.clear()


## Moves pieces and runs the magnet (radius `magnet` px round `player_pos`).
func step(delta: float, grid: RoomGrid, player_pos: Vector2, magnet: float) -> void:
	_tick += 1
	if not _pending_delays.is_empty():
		_release_waves(delta)
	var bounce_end: float = _rules.bounce_seconds - AGE_EPSILON
	var i: int = 0
	while i < moving:
		if pulled[i] == 1:
			if not refused.is_empty() and refused.has(item_ids[i]):
				pulled[i] = 0
				_come_to_rest(i)
				continue
			if _pull(i, delta, grid, player_pos):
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


func _queue(at: Vector2, item_id: String, amount: int, speed_scale: float, delay: float) -> void:
	_pending_at.append(at)
	_pending_ids.append(item_id)
	_pending_counts.append(amount)
	_pending_scales.append(speed_scale)
	_pending_delays.append(delay)


## Counts down the pending pieces and bursts out those whose wave is due, in
## the order they were queued (so a seed gives the same pieces).
func _release_waves(delta: float) -> void:
	var k: int = 0
	while k < _pending_delays.size():
		_pending_delays[k] -= delta
		if _pending_delays[k] > 0.0:
			k += 1
			continue
		add_piece(_pending_at[k], _pending_ids[k], _pending_counts[k], true, _pending_scales[k])
		_pending_at.remove_at(k)
		_pending_ids.remove_at(k)
		_pending_counts.remove_at(k)
		_pending_scales.remove_at(k)
		_pending_delays.remove_at(k)


## Resting pieces inside the magnet start being pulled; one in MAGNET_STAGGER
## of them is checked each tick.
func _scan_magnet(player_pos: Vector2, magnet_sq: float) -> void:
	var j: int = moving + _tick % MAGNET_STAGGER
	var any_refused: bool = not refused.is_empty()
	while j < count:
		if any_refused and refused.has(item_ids[j]):
			j += MAGNET_STAGGER
			continue
		if positions[j].distance_squared_to(player_pos) <= magnet_sq:
			_swap(j, moving)
			pulled[moving] = 1
			_velocities[moving] = Vector2.ZERO
			moving += 1
		j += MAGNET_STAGGER


## Moves a bounced-out piece into the resting region, then merges it into a
## resting match nearby if there is one.
func _come_to_rest(i: int) -> void:
	moving -= 1
	_swap(i, moving)
	ages[moving] = _rules.bounce_seconds
	_velocities[moving] = Vector2.ZERO
	var into: int = _merge_target(positions[moving], item_ids[moving], moving)
	if into >= 0:
		counts[into] += counts[moving]
		_swap_remove(moving)


func _set_piece(i: int, at: Vector2, item_id: String, amount: int) -> void:
	var def: ItemDef = _catalog.item(item_id)
	positions[i] = at
	_velocities[i] = Vector2.ZERO
	item_ids[i] = item_id
	counts[i] = amount
	tiers[i] = def.tier if def != null else 0
	icons[i] = LootIcons.frame(def.icon if def != null else BITS)
	ages[i] = 0.0
	pulled[i] = 0
	dirty[i] = 1
	_born[i] = _next_born
	_next_born += 1


func _bounce(i: int, delta: float, grid: RoomGrid) -> void:
	var motion: Vector2 = _velocities[i] * delta
	positions[i] = GridMover.move(grid, positions[i], motion, PIECE_RADIUS, true)
	dirty[i] = 1
	_velocities[i] *= maxf(0.0, 1.0 - _rules.bounce_drag * delta)


## Pulls piece i towards the player; true once it is close enough to collect.
## The piece always heads straight at the player and only its speed builds,
## so it flies in on a line and cannot orbit (Stage 3 playtest).
func _pull(i: int, delta: float, grid: RoomGrid, player_pos: Vector2) -> bool:
	var to_player: Vector2 = player_pos - positions[i]
	if to_player.length() <= _rules.pickup_reach:
		return true
	var speed: float = minf(_velocities[i].length() + _rules.pull_accel * delta, _rules.pull_speed)
	_velocities[i] = to_player.normalized() * speed
	var motion: Vector2 = (
		_velocities[i] * delta
	).limit_length(minf(to_player.length(), RoomGrid.TILE - 1.0))
	positions[i] = GridMover.move(grid, positions[i], motion, PIECE_RADIUS, false)
	dirty[i] = 1
	return positions[i].distance_to(player_pos) <= _rules.pickup_reach


func _collect(i: int) -> void:
	collected_ids.append(item_ids[i])
	collected_counts.append(counts[i])
	collected_tiers.append(tiers[i])
	collected_at.append(positions[i])
	_swap_remove(i)


## A resting piece of the same item within merge_radius that can take more
## (stack limit), or -1. Only bits and stackable items merge.
func _merge_target(at: Vector2, item_id: String, skip: int = -1) -> int:
	var def: ItemDef = _catalog.item(item_id)
	var stack: int = def.stack if def != null else 1
	if item_id != BITS and stack <= 1:
		return -1
	var reach_sq: float = _rules.merge_radius * _rules.merge_radius
	for j: int in range(moving, count):
		if j == skip or item_ids[j] != item_id:
			continue
		if (
			positions[j].distance_squared_to(at) <= reach_sq
			and (item_id == BITS or counts[j] < stack)
		):
			return j
	return -1


## At the cap: merges the oldest common piece (items before bits piles) into
## the nearest bits pile, as its value in bits. Returns false if no slot frees.
func _make_room() -> bool:
	var victim: int = _oldest_common(false)
	if victim < 0:
		victim = _oldest_common(true)
	if victim < 0:
		return false
	var value: int = bits_value(item_ids[victim], counts[victim])
	var pile: int = _nearest_bits(positions[victim], victim)
	if pile < 0:
		_set_piece(victim, positions[victim], BITS, value)
		ages[victim] = _rules.bounce_seconds
		return false
	counts[pile] += value
	_swap_remove(victim)
	return true


## The oldest common piece that is (or with `bits` false, is not) a bits pile.
func _oldest_common(bits: bool) -> int:
	var victim: int = -1
	for j: int in range(moving, count):
		if tiers[j] != Rarity.COMMON or (item_ids[j] == BITS) != bits:
			continue
		if victim < 0 or _born[j] < _born[victim]:
			victim = j
	return victim


func _nearest_bits(at: Vector2, skip: int) -> int:
	var best: int = -1
	var best_sq: float = INF
	for j: int in range(moving, count):
		if j != skip and item_ids[j] == BITS:
			var d: float = positions[j].distance_squared_to(at)
			if d < best_sq:
				best = j
				best_sq = d
	return best


## What `amount` of an item is worth in bits when merged away (at least 1 each).
func bits_value(item_id: String, amount: int) -> int:
	if item_id == BITS:
		return amount
	var def: ItemDef = _catalog.item(item_id)
	return maxi(def.recycle_bits if def != null else 0, 1) * amount


## Removes piece i, keeping the moving region packed at the front.
func _swap_remove(i: int) -> void:
	if i < moving:
		moving -= 1
		_copy(moving, i)
		i = moving
	count -= 1
	_copy(count, i)


## Swaps two pieces' slots (both are redrawn).
func _swap(a: int, b: int) -> void:
	if a == b:
		return
	var at: Vector2 = positions[a]
	var velocity: Vector2 = _velocities[a]
	var item_id: String = item_ids[a]
	var amount: int = counts[a]
	var tier: int = tiers[a]
	var icon: int = icons[a]
	var age: float = ages[a]
	var pull: int = pulled[a]
	var born: int = _born[a]
	_copy(b, a)
	positions[b] = at
	_velocities[b] = velocity
	item_ids[b] = item_id
	counts[b] = amount
	tiers[b] = tier
	icons[b] = icon
	ages[b] = age
	pulled[b] = pull
	_born[b] = born
	dirty[b] = 1


## Copies piece `from` over slot `to`.
func _copy(from: int, to: int) -> void:
	if from == to:
		dirty[to] = 1
		return
	positions[to] = positions[from]
	_velocities[to] = _velocities[from]
	item_ids[to] = item_ids[from]
	counts[to] = counts[from]
	tiers[to] = tiers[from]
	icons[to] = icons[from]
	ages[to] = ages[from]
	pulled[to] = pulled[from]
	_born[to] = _born[from]
	dirty[to] = 1
