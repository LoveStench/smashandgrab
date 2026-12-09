class_name HowlerBehaviour
extends RefCounted
## The howler: chases like a swarmer, and while it is awake and on screen
## its scream charges (paused off screen). At scream_charge it screams: the
## caller adds scream_threat to the thermometer, wakes nests within
## scream_radius and summons creatures at summon_spots. The charge is shown
## as ripples and force lines (HowlerView); a rising sound starts at
## CHARGE_CUE_AT. Uses SwarmSim's ability_timer (charge seconds) and
## ability_flags.

const CHARGE_CUE_AT := 0.6
const FLAG_CUED := 1
## Summons come from out of sight in a far ring (cells) round the howler;
## if none of those are free, from a near ring, so they always arrive.
const SUMMON_FAR := Vector2i(8, 16)
const SUMMON_NEAR := Vector2i(2, 5)
const SUMMON_TRIES := 24

var screams := PackedVector2Array()
var scream_types := PackedByteArray()
var charges := PackedVector2Array()


func step(swarm: SwarmSim, delta: float, view: Rect2) -> void:
	for i: int in swarm.count:
		var def: EnemyDef = swarm.def_of(i)
		if def.behaviour != "howl" or swarm.awake[i] == 0:
			continue
		if not view.has_point(swarm.positions[i]):
			continue
		swarm.ability_timer[i] += delta
		var fraction: float = swarm.ability_timer[i] / def.scream_charge
		if fraction >= CHARGE_CUE_AT and swarm.ability_flags[i] & FLAG_CUED == 0:
			swarm.ability_flags[i] |= FLAG_CUED
			charges.append(swarm.positions[i])
		if fraction >= 1.0:
			swarm.ability_timer[i] = 0.0
			swarm.ability_flags[i] = 0
			screams.append(swarm.positions[i])
			scream_types.append(swarm.types[i])


## Up to `amount` floor spots for a scream's summons round `at`: off `view`
## (pixels) in the far ring first, then anywhere in the near ring.
static func summon_spots(
	grid: RoomGrid,
	at: Vector2,
	amount: int,
	view: Rect2,
	rng: RandomNumberGenerator,
) -> PackedVector2Array:
	var spots := PackedVector2Array()
	_fill_ring(spots, grid, at, amount, SUMMON_FAR, view, rng)
	_fill_ring(spots, grid, at, amount, SUMMON_NEAR, Rect2(), rng)
	return spots


static func _fill_ring(
	spots: PackedVector2Array,
	grid: RoomGrid,
	at: Vector2,
	amount: int,
	ring: Vector2i,
	avoid: Rect2,
	rng: RandomNumberGenerator,
) -> void:
	var centre: Vector2i = RoomGrid.world_to_cell(at)
	for k: int in SUMMON_TRIES:
		if spots.size() >= amount:
			return
		var reach: float = rng.randf_range(ring.x, ring.y)
		var offset: Vector2 = Vector2.from_angle(rng.randf() * TAU) * reach
		var cell: Vector2i = centre + Vector2i(offset.round())
		var spot: Vector2 = RoomGrid.cell_center(cell)
		if not grid.in_bounds(cell) or grid.blocks(cell, true) or avoid.has_point(spot):
			continue
		spots.append(spot)


## Scream charge of enemy i, 0-1 (0 for non-howlers).
static func charge_of(swarm: SwarmSim, i: int) -> float:
	var def: EnemyDef = swarm.def_of(i)
	if def.behaviour != "howl":
		return 0.0
	return clampf(swarm.ability_timer[i] / def.scream_charge, 0.0, 1.0)


func clear_events() -> void:
	screams.clear()
	scream_types.clear()
	charges.clear()
