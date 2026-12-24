class_name StalkBehaviour
extends RefCounted
## The follower (Draft 59, the Sixth Deepening): walks at you like a brute,
## and every blink_interval, while you are out of its reach, it picks open
## floor near you that you can see, stands still for blink_windup while that
## spot is marked, then is there. Killing it, or walking off the spot, are both
## answers. Uses SwarmSim's ability_timer and holding.

const SPOT_TRIES := 12
## It only blinks from further off than this many times its blink_reach.
const FAR := 1.5

## Spots marked this tick, and where one arrived (the caller clears both).
var marks := PackedVector2Array()
var arrivals := PackedVector2Array()

## Swarm id -> the spot it is about to be at.
var _going: Dictionary[int, Vector2] = { }
var _rng := RandomNumberGenerator.new()


func _init(rng_seed: int) -> void:
	_rng.seed = rng_seed


func step(swarm: SwarmSim, grid: RoomGrid, delta: float, player_pos: Vector2) -> void:
	for i: int in swarm.members("stalk"):
		if swarm.awake[i] == 0:
			continue
		var def: EnemyDef = swarm.def_of(i)
		swarm.ability_timer[i] += delta
		if _going.has(swarm.ids[i]):
			if swarm.ability_timer[i] >= def.blink_windup:
				_arrive(swarm, i)
		elif swarm.ability_timer[i] >= def.blink_interval:
			_mark(swarm, grid, i, def, player_pos)


func _mark(swarm: SwarmSim, grid: RoomGrid, i: int, def: EnemyDef, player_pos: Vector2) -> void:
	if swarm.positions[i].distance_to(player_pos) <= def.blink_reach * FAR:
		return
	var spot: Vector2 = _spot(grid, player_pos, def.blink_reach)
	if spot == Vector2.INF:
		return
	_going[swarm.ids[i]] = spot
	swarm.ability_timer[i] = 0.0
	swarm.holding[i] = 1
	marks.append(spot)


func _arrive(swarm: SwarmSim, i: int) -> void:
	swarm.positions[i] = _going[swarm.ids[i]]
	_going.erase(swarm.ids[i])
	swarm.ability_timer[i] = 0.0
	swarm.holding[i] = 0
	arrivals.append(swarm.positions[i])


## Open floor `reach` from the player, with room for a big body and a clear
## line to them, or INF.
func _spot(grid: RoomGrid, player_pos: Vector2, reach: float) -> Vector2:
	var roomy: PackedByteArray = grid.clear_mask(true)
	for k: int in SPOT_TRIES:
		var at: Vector2 = player_pos + Vector2.from_angle(_rng.randf() * TAU) * reach
		var cell: Vector2i = RoomGrid.world_to_cell(at)
		if not grid.in_bounds(cell) or roomy[cell.y * grid.width + cell.x] == 0:
			continue
		var spot: Vector2 = RoomGrid.cell_center(cell)
		if grid.line_clear(spot, player_pos):
			return spot
	return Vector2.INF


func clear_events() -> void:
	marks.clear()
	arrivals.clear()
