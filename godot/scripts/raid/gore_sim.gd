class_name GoreSim
extends RefCounted
## Back-splatter gore from enemy deaths, as packed arrays (cosmetic, no rule
## reads it). A burst throws droplets mostly out of the back of the enemy
## (along the killing shot) with the rest sprayed all round. Droplets slow
## down, paint a streak behind them as they fly and land as a blob. A droplet
## that hits a wall coats the wall: a big blob on the wall plus smears along
## its face. Each stain is a blob (end == position) or a streak from position
## to end. New stains go in a ring buffer that the stain view stamps onto a
## permanent canvas each frame. The big splats of a kill are GoreSplats' work.
## Creatures with `milk` bleed the bloater's milk too. Gibs (chunks of the creature) fly out along
## the shot, spin, and settle; each landing is reported for the canvas to
## stamp (gib_landed_*). Numbers come from a FeelDef, read live so the tuning
## panel applies at once.

## Colours a stain can have (RaidPalette.STAINS): blood, then milk.
const SHADES := 3
const MILK_SHADES := 2
## Share of a milk creature's droplets that are milk.
const MILK_SHARE := 0.6
## A droplet this big that hits a wall facing us may run down it.
const DRIP_FROM := 3.0
const DRIP_CHANCE := 0.3
## A droplet that hits a wall leaves a blob this much bigger on the wall.
const WALL_SPLASH := 1.6
## How far into the wall the coat is painted, in pixels.
const WALL_DEPTH := 3.0
## Distinct chunks cut from a container's sprite (see gib_region()).
const GIB_REGIONS := 4
## Pieces a creature comes apart into (a row of art_gore_pieces).
const PIECES := 6
## A flying piece drips every this many pixels.
const GIB_DRIP := 14.0
const GIB_SPEED_SCALE := Vector2(0.25, 0.6)
const GIB_SPIN := 14.0
## Pieces a creature throws, by gore_amount, as a multiple of its own number.
const GIB_SCALES: Array[float] = [1.0, 1.0, 1.7, 2.6]
## However many kills share a tick's droplet budget, each still gets this many.
const MIN_SHARE := 6

var feel: FeelDef
var splats: GoreSplats
## Walls that stop a splat from being thrown through them (null: none do).
var grid: RoomGrid
## By gib source: how big it bleeds, and whether it is full of milk.
var source_sizes := PackedFloat32Array()
var source_milk := PackedByteArray()
var droplet_count: int = 0
var droplet_capacity: int = 0
var drop_positions := PackedVector2Array()
var drop_velocities := PackedVector2Array()
var drop_sizes := PackedFloat32Array()
var drop_milk := PackedByteArray()
var stain_capacity: int = 0
## Stains ever written; stain k lives at index k % stain_capacity.
var stains_written: int = 0
var stain_positions := PackedVector2Array()
var stain_ends := PackedVector2Array()
var stain_sizes := PackedFloat32Array()
var stain_shades := PackedByteArray()
## Where the first droplet of each burst landed (for the spatter cue). The caller clears it.
var landings := PackedVector2Array()

var gib_count: int = 0
var gib_capacity: int = 0
var gib_positions := PackedVector2Array()
var gib_velocities := PackedVector2Array()
var gib_angles := PackedFloat32Array()
var gib_sources := PackedByteArray() ## Which creature's sprite (caller-defined).
var gib_regions := PackedByteArray() ## Which chunk of it (0..PIECES-1, or 0..GIB_REGIONS-1 of a container).
## Gibs that settled since the caller last cleared these.
var gib_landed_positions := PackedVector2Array()
var gib_landed_angles := PackedFloat32Array()
var gib_landed_sources := PackedByteArray()
var gib_landed_regions := PackedByteArray()

var _life := PackedFloat32Array()
var _gib_life := PackedFloat32Array()
var _gib_spin := PackedFloat32Array()
var _gib_moved := PackedFloat32Array()
var _gib_bleeds := PackedByteArray() ## 0 debris, 1 blood, 2 milk.
var _trail := PackedFloat32Array()
var _trail_from := PackedVector2Array()
var _loud := PackedByteArray()
var _rng := RandomNumberGenerator.new()


func _init(
	feel_def: FeelDef,
	max_droplets: int,
	max_stains: int,
	rng_seed: int = 0,
	max_gibs: int = 128,
) -> void:
	feel = feel_def
	droplet_capacity = max_droplets
	stain_capacity = max_stains
	gib_capacity = max_gibs
	gib_positions.resize(max_gibs)
	gib_velocities.resize(max_gibs)
	gib_angles.resize(max_gibs)
	gib_sources.resize(max_gibs)
	gib_regions.resize(max_gibs)
	_gib_life.resize(max_gibs)
	_gib_spin.resize(max_gibs)
	_gib_moved.resize(max_gibs)
	_gib_bleeds.resize(max_gibs)
	_rng.seed = rng_seed
	splats = GoreSplats.new(_rng)
	drop_positions.resize(max_droplets)
	drop_velocities.resize(max_droplets)
	drop_sizes.resize(max_droplets)
	drop_milk.resize(max_droplets)
	_life.resize(max_droplets)
	_trail.resize(max_droplets)
	_trail_from.resize(max_droplets)
	_loud.resize(max_droplets)
	stain_positions.resize(max_stains)
	stain_ends.resize(max_stains)
	stain_sizes.resize(max_stains)
	stain_shades.resize(max_stains)


func clear() -> void:
	droplet_count = 0
	stains_written = 0
	gib_count = 0
	landings.clear()
	splats.clear()
	clear_gib_landings()


func clear_gib_landings() -> void:
	gib_landed_positions.clear()
	gib_landed_angles.clear()
	gib_landed_sources.clear()
	gib_landed_regions.clear()


## Live stains (up to the capacity).
func stain_count() -> int:
	return mini(stains_written, stain_capacity)


## The chunk of a creature sprite of `size` pixels that gib region `region` shows.
static func gib_region(size: Vector2, region: int) -> Rect2:
	var chunk: Vector2 = (size * 0.3).round()
	var corner := Vector2(0.3 + 0.15 * (region % 2), 0.3 + 0.15 * (region / 2 % 2))
	return Rect2((size * corner).round(), chunk)


## Droplets each of `kills` bursts in one tick may throw: the full
## gore_droplets until gore_tick_droplets would be passed, then an equal share
## of it, never under MIN_SHARE (or gore_droplets, if that is smaller).
static func droplet_share(feel_def: FeelDef, kills: int) -> int:
	var full: int = feel_def.gore_droplets
	if kills <= 0 or feel_def.gore_tick_droplets <= 0:
		return full
	return clampi(feel_def.gore_tick_droplets / kills, mini(MIN_SHARE, full), full)


## A death at `at`; `direction` is the killing hit's direction (zero = none).
## Throws `gibs` pieces of creature `source` as well as the blood: `droplets`
## of it (capped at gore_droplets; -1 = gore_droplets, see droplet_share), and
## the splats that go with `how` it died.
func burst(
	at: Vector2,
	direction: Vector2,
	gibs: int = 0,
	source: int = 0,
	droplets: int = -1,
	how: GoreSplats.How = GoreSplats.How.SHOT,
) -> void:
	var milk: bool = source < source_milk.size() and source_milk[source] == 1
	var size: float = source_sizes[source] if source < source_sizes.size() else 1.0
	splats.splash(at, direction, how, size, milk, feel.gore_amount, grid)
	_burst_stains(at, direction)
	var first: int = _rng.randi() % PIECES
	for k: int in roundi(gibs * GIB_SCALES[feel.gore_amount]):
		_add_gib(at, direction, source, (first + k) % PIECES, 2 if milk else 1)
	var total: int = feel.gore_droplets if droplets < 0 else mini(droplets, feel.gore_droplets)
	var dir: Vector2 = direction.normalized()
	var back: int = roundi(total * feel.gore_back_fraction) if dir != Vector2.ZERO else 0
	var half_cone: float = deg_to_rad(feel.gore_cone_degrees) * 0.5
	for k: int in total:
		var velocity: Vector2
		if k < back:
			var angle: float = dir.angle() + _rng.randf_range(-half_cone, half_cone)
			velocity = Vector2.from_angle(angle) * feel.gore_speed * _rng.randf_range(0.4, 1.0)
		else:
			velocity = Vector2.from_angle(_rng.randf() * TAU) * feel.gore_speed * _rng.randf_range(
				0.15,
				0.5,
			)
		_add_droplet(at, velocity, k == 0, milk and _rng.randf() < MILK_SHARE)


## Container debris: `chunks` pieces of source `source`'s sprite thrown
## along `direction`, with no blood (no stains, no droplets).
func debris(at: Vector2, direction: Vector2, chunks: int, source: int) -> void:
	for k: int in chunks:
		_add_gib(at, direction, source, k % GIB_REGIONS, 0)


## Moves droplets and gibs; ones that hit a wall or run out of flight time land.
func step(delta: float, walls: RoomGrid) -> void:
	splats.next_tick()
	var slow: float = maxf(0.0, 1.0 - feel.gore_drag * delta)
	_step_gibs(delta, slow, walls)
	var i: int = 0
	while i < droplet_count:
		if _advance(i, delta, slow, walls):
			i += 1
		else:
			_land(i)
			_swap_remove(i)


func _add_gib(at: Vector2, direction: Vector2, source: int, region: int, bleeds: int) -> void:
	if gib_count >= gib_capacity:
		return
	var dir: Vector2 = direction.normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.from_angle(_rng.randf() * TAU)
	var angle: float = dir.angle() + _rng.randf_range(-0.7, 0.7)
	var speed: float = feel.gore_speed * _rng.randf_range(GIB_SPEED_SCALE.x, GIB_SPEED_SCALE.y)
	var i: int = gib_count
	gib_positions[i] = at
	gib_velocities[i] = Vector2.from_angle(angle) * speed
	gib_angles[i] = _rng.randf() * TAU
	_gib_spin[i] = _rng.randf_range(-GIB_SPIN, GIB_SPIN)
	gib_sources[i] = source
	gib_regions[i] = region
	_gib_moved[i] = 0.0
	_gib_bleeds[i] = bleeds
	_gib_life[i] = feel.gore_flight_time * _rng.randf_range(0.9, 1.4)
	gib_count += 1


func _step_gibs(delta: float, slow: float, walls: RoomGrid) -> void:
	var i: int = 0
	while i < gib_count:
		gib_velocities[i] *= slow
		var next: Vector2 = gib_positions[i] + gib_velocities[i] * delta
		var hit_wall: bool = walls != null and walls.is_solid_at(next)
		if not hit_wall:
			_drip_from_gib(i, gib_positions[i].distance_to(next))
			gib_positions[i] = next
		gib_angles[i] += _gib_spin[i] * delta
		_gib_life[i] -= delta
		if hit_wall or _gib_life[i] <= 0.0:
			_land_gib(i)
		else:
			i += 1


## A piece in the air leaves a trail of drops; debris is dry.
func _drip_from_gib(i: int, moved: float) -> void:
	if _gib_bleeds[i] == 0:
		return
	_gib_moved[i] += moved
	if _gib_moved[i] >= GIB_DRIP:
		_gib_moved[i] = 0.0
		_add_stain(gib_positions[i], _rng.randf_range(1.5, 4.0), Vector2.INF, _gib_bleeds[i] == 2)


func _land_gib(i: int) -> void:
	gib_landed_positions.append(gib_positions[i])
	gib_landed_angles.append(gib_angles[i])
	gib_landed_sources.append(gib_sources[i])
	gib_landed_regions.append(gib_regions[i])
	var last: int = gib_count - 1
	gib_positions[i] = gib_positions[last]
	gib_velocities[i] = gib_velocities[last]
	gib_angles[i] = gib_angles[last]
	_gib_spin[i] = _gib_spin[last]
	gib_sources[i] = gib_sources[last]
	gib_regions[i] = gib_regions[last]
	_gib_life[i] = _gib_life[last]
	_gib_moved[i] = _gib_moved[last]
	_gib_bleeds[i] = _gib_bleeds[last]
	gib_count -= 1


func _burst_stains(at: Vector2, direction: Vector2) -> void:
	var size: float = feel.gore_burst_size
	if size <= 0.0:
		return
	_add_stain(at, size)
	var dir: Vector2 = direction.normalized()
	for k: int in 3:
		var jitter := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * size * 0.4
		_add_stain(at + dir * size * (0.5 + 0.4 * k) + jitter, size * _rng.randf_range(0.35, 0.7))


func _add_droplet(at: Vector2, velocity: Vector2, loud: bool, milk: bool) -> void:
	if droplet_count >= droplet_capacity:
		return
	var i: int = droplet_count
	drop_positions[i] = at
	drop_velocities[i] = velocity
	drop_sizes[i] = _rng.randf_range(1.0, maxf(feel.gore_stain_size, 1.0))
	drop_milk[i] = 1 if milk else 0
	_life[i] = feel.gore_flight_time * _rng.randf_range(0.5, 1.0)
	_trail[i] = 0.0
	_trail_from[i] = at
	_loud[i] = 1 if loud else 0
	droplet_count += 1


## Returns false when droplet i has landed.
func _advance(i: int, delta: float, slow: float, walls: RoomGrid) -> bool:
	drop_velocities[i] *= slow
	var motion: Vector2 = drop_velocities[i] * delta
	var from: Vector2 = drop_positions[i]
	var next: Vector2 = from + motion
	if walls != null and walls.is_solid_at(next):
		_coat_wall(i, from, next, walls)
		return false
	drop_positions[i] = next
	_paint_trail(i, motion.length())
	_life[i] -= delta
	return _life[i] > 0.0


## Every gore_trail_spacing pixels of flight, a streak from the last trail point.
func _paint_trail(i: int, moved: float) -> void:
	var spacing: float = feel.gore_trail_spacing
	if spacing <= 0.0:
		return
	_trail[i] += moved
	if _trail[i] < spacing:
		return
	_trail[i] = fmod(_trail[i], spacing)
	_add_stain(drop_positions[i], maxf(drop_sizes[i] * 0.6, 1.0), _trail_from[i], drop_milk[i] == 1)
	_trail_from[i] = drop_positions[i]


## A blob just inside the wall where the droplet struck, and a smear running
## each way along the wall's face. On a wall that faces us some of it runs down.
func _coat_wall(i: int, from: Vector2, next: Vector2, walls: RoomGrid) -> void:
	var hit_x_face: bool = walls.is_solid_at(Vector2(next.x, from.y))
	var inward := (
		Vector2(signf(next.x - from.x), 0.0)
		if hit_x_face
		else Vector2(0.0, signf(next.y - from.y))
	)
	var along := Vector2(0.0, 1.0) if hit_x_face else Vector2(1.0, 0.0)
	var size: float = drop_sizes[i]
	var on_wall: Vector2 = next + inward * WALL_DEPTH
	var milk: bool = drop_milk[i] == 1
	_add_stain(on_wall, size * WALL_SPLASH, Vector2.INF, milk)
	if inward.y < 0.0 and size >= DRIP_FROM and feel.gore_amount > 0:
		if _rng.randf() < DRIP_CHANCE:
			var top: float = floorf(next.y / RoomGrid.TILE) * RoomGrid.TILE
			splats.drip(Vector2(next.x, top), milk)
	for side: float in [-1.0, 1.0]:
		var reach: float = size * _rng.randf_range(1.5, 4.0)
		_add_stain(on_wall, maxf(size * 0.7, 1.0), on_wall + along * side * reach, milk)
	drop_sizes[i] = size * WALL_SPLASH


func _land(i: int) -> void:
	_add_stain(drop_positions[i], drop_sizes[i], Vector2.INF, drop_milk[i] == 1)
	if _loud[i] == 1:
		landings.append(drop_positions[i])


## A blob at `at`, or a streak from `at` to `end` when end is given.
func _add_stain(at: Vector2, size: float, end: Vector2 = Vector2.INF, milk: bool = false) -> void:
	var slot: int = stains_written % stain_capacity
	stain_positions[slot] = at
	stain_ends[slot] = at if end == Vector2.INF else end
	stain_sizes[slot] = size
	stain_shades[slot] = (
		SHADES + _rng.randi_range(0, MILK_SHADES - 1)
		if milk
		else _rng.randi_range(0, SHADES - 1)
	)
	stains_written += 1


func _swap_remove(i: int) -> void:
	var last: int = droplet_count - 1
	drop_positions[i] = drop_positions[last]
	drop_velocities[i] = drop_velocities[last]
	drop_sizes[i] = drop_sizes[last]
	drop_milk[i] = drop_milk[last]
	_life[i] = _life[last]
	_trail[i] = _trail[last]
	_trail_from[i] = _trail_from[last]
	_loud[i] = _loud[last]
	droplet_count -= 1
