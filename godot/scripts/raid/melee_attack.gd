class_name MeleeAttack
extends RefCounted
## The always-available melee attack: hits every live enemy in an arc in front
## of the player, damaging and knocking them away. Short cooldown, so it is a
## spacing tool rather than the main attack.

const QUERY_SLACK := 8.0

var def: MeleeDef
## Gear: every swing deals this much more.
var damage_scale: float = 1.0
var _cooldown: float = 0.0
var _candidates := PackedInt32Array()


func _init(melee_def: MeleeDef) -> void:
	def = melee_def


func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func is_ready() -> bool:
	return _cooldown <= 0.0


## Swings if ready. Returns the number of enemies hit, or -1 if on cooldown.
func swing(swarm: SwarmSim, origin: Vector2, facing: Vector2) -> int:
	if not is_ready():
		return -1
	_cooldown = def.cooldown
	var hits: PackedInt32Array = targets(swarm, origin, facing)
	for i: int in hits:
		var away: Vector2 = origin.direction_to(swarm.positions[i])
		if away == Vector2.ZERO:
			away = facing
		swarm.damage(i, def.damage * damage_scale, away)
		swarm.knock(i, away * def.knockback)
	return hits.size()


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
