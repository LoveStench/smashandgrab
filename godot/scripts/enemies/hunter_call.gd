class_name HunterCall
extends RefCounted
## Hunters (Draft 29, owner pick after the Stage 4 playtest: "after a fight it
## can be a bit quiet until you find the next chain"). When no awake enemy has
## been near the player for `def.hunter_quiet_seconds`, the hulk sends the
## nearest few sleepers from off screen at the player: `hunters_at_zero` at
## 0% threat up to `hunters_at_hundred` at 100%. They do not start wake
## chains, so a call stays the size it should be. Nests and anything that
## cannot move are never sent. Not once a life pod has angered the
## horde, nor in the breath between two waves.

## How often the quiet check runs (seconds; perf: one bucket query each).
const CHECK_EVERY := 0.25

var def: RaidDef
## Where the last call started (for the cue), until the caller clears it.
var called_from := PackedVector2Array()

var _quiet: float = 0.0
var _check_wait: float = 0.0
var _near := PackedInt32Array()


func _init(raid_def: RaidDef) -> void:
	def = raid_def


## Advances the quiet clock and calls hunters when it runs out. `screen` is
## the visible rect in pixels. Returns how many were sent.
func tick(
	delta: float,
	swarm: SwarmSim,
	player_pos: Vector2,
	screen: Rect2,
	threat: ThreatMeter,
	field: FlowField = null,
) -> int:
	if def.hunter_quiet_seconds <= 0.0 or threat.locked or threat.held:
		_quiet = 0.0
		return 0
	_check_wait -= delta
	if _check_wait > 0.0:
		_quiet += delta
		return 0
	_check_wait = CHECK_EVERY
	if _awake_near(swarm, player_pos):
		_quiet = 0.0
		return 0
	_quiet += delta
	if _quiet < def.hunter_quiet_seconds:
		return 0
	_quiet = 0.0
	return _send(swarm, player_pos, screen, group_size(threat.value), field)


## Hunters per call at this threat (0-100).
func group_size(threat_value: float) -> int:
	var t: float = clampf(threat_value / ThreatMeter.FULL, 0.0, 1.0)
	return roundi(lerpf(def.hunters_at_zero, def.hunters_at_hundred, t))


func quiet_seconds() -> float:
	return _quiet


func _awake_near(swarm: SwarmSim, player_pos: Vector2) -> bool:
	var radius: float = def.hunter_check_radius
	_near.clear()
	swarm.buckets.query(player_pos, radius, _near)
	for j: int in _near:
		if j < swarm.count and swarm.awake[j] == 1:
			if swarm.positions[j].distance_squared_to(player_pos) <= radius * radius:
				return true
	return false


## Wakes the `amount` nearest movable sleepers that are off screen and within
## hunter_max_distance of the player, walking (by `field`, so never one
## walled off; straight distance without a built field). Returns how many woke.
func _send(
	swarm: SwarmSim,
	player_pos: Vector2,
	screen: Rect2,
	amount: int,
	field: FlowField,
) -> int:
	var picks: Array[Vector2] = []
	var max_sq: float = def.hunter_max_distance * def.hunter_max_distance
	for i: int in swarm.count:
		if swarm.awake[i] == 1 or screen.has_point(swarm.positions[i]):
			continue
		var d: EnemyDef = swarm.def_of(i)
		if d.move_speed <= 0.0 or d.behaviour == "nest":
			continue
		var dist: float = swarm.positions[i].distance_squared_to(player_pos)
		if dist > max_sq:
			continue
		if field != null and field.target_cell.x >= 0:
			var walk: float = field.path_pixels(swarm.positions[i])
			if walk > def.hunter_max_distance:
				continue
			dist = walk * walk
		picks.append(Vector2(dist, i))
	picks.sort()
	var sent: int = mini(amount, picks.size())
	for k: int in sent:
		swarm.wake_alone(int(picks[k].y))
	if sent > 0:
		called_from.append(swarm.positions[int(picks[0].y)])
	return sent
