class_name MeleeAttack
extends RefCounted
## The always-available melee attack: hits every live enemy in an arc in front
## of the player, damaging and knocking them away. For a moment at the start of
## a swing it also cuts enemy bullets out of the air (Draft 68): a few at most,
## and a swing that meets nothing is slow to come back, so it must be timed.

const QUERY_SLACK := 8.0

var def: MeleeDef
## Gear: every swing deals this much more.
var damage_scale: float = 1.0
## A power-up: every swing cuts for this many seconds longer.
var cut_bonus: float = 0.0
var _cooldown: float = 0.0
var _cut_left: float = 0.0
var _cuts: int = 0
var _facing := Vector2.RIGHT
var _candidates := PackedInt32Array()


func _init(melee_def: MeleeDef) -> void:
	def = melee_def


func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_cut_left = maxf(_cut_left - delta, 0.0)


func is_ready() -> bool:
	return _cooldown <= 0.0


## Swings if ready. Returns the number of enemies hit, or -1 if on cooldown.
func swing(swarm: SwarmSim, origin: Vector2, facing: Vector2) -> int:
	if not is_ready():
		return -1
	_cooldown = maxf(def.cooldown, def.miss_cooldown)
	_cut_left = def.cut_seconds + cut_bonus
	_cuts = def.most_cuts
	_facing = facing
	var hits: PackedInt32Array = targets(swarm, origin, facing)
	for i: int in hits:
		var away: Vector2 = origin.direction_to(swarm.positions[i])
		if away == Vector2.ZERO:
			away = facing
		swarm.damage(i, def.damage * damage_scale, away)
		swarm.knock(i, away * def.knockback)
	if not hits.is_empty():
		landed()
	return hits.size()


## The swing met something solid (an enemy, a crate): the shorter wait.
func landed() -> void:
	_cooldown = minf(_cooldown, def.cooldown)


## Takes the bullets the swing meets out of the air while it still cuts.
## Returns where they were. Call each tick, before the bullets move.
func cut(shots: EnemyShotSim, origin: Vector2) -> PackedVector2Array:
	if _cut_left <= 0.0 or _cuts <= 0 or shots.count == 0:
		return PackedVector2Array()
	var half_arc: float = deg_to_rad(def.arc_degrees) * 0.5
	var gone: PackedVector2Array = shots.cut_arc(origin, _facing, def.reach, half_arc, _cuts)
	if not gone.is_empty():
		_cuts -= gone.size()
		_cooldown = minf(_cooldown, def.cut_cooldown)
	return gone


## Live enemies whose centre is within reach (plus their radius) and inside the arc.
func targets(swarm: SwarmSim, origin: Vector2, facing: Vector2) -> PackedInt32Array:
	var half_arc: float = deg_to_rad(def.arc_degrees) * 0.5
	var hits := PackedInt32Array()
	_candidates.clear()
	swarm.buckets.query(origin, def.reach + swarm.max_radius() + QUERY_SLACK, _candidates)
	for i: int in _candidates:
		if i >= swarm.count or swarm.health[i] <= 0.0:
			continue
		var reach: float = def.reach + swarm.radius_of(i)
		var offset: Vector2 = swarm.positions[i] - origin
		if offset.length_squared() > reach * reach:
			continue
		if offset.length_squared() < 1.0 or absf(facing.angle_to(offset)) <= half_arc:
			hits.append(i)
	return hits
