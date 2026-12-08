class_name Blasts
extends RefCounted
## Bloater bursts. A blast hurts the player and every enemy within its
## radius (bloaters included, so blasts chain from one tick to the next),
## and shoves enemies outward.

const SHOVE := 260.0


## Bursts `def`'s blast at `at`. Returns damage to the player.
static func explode(
	swarm: SwarmSim,
	at: Vector2,
	def: EnemyDef,
	player_pos: Vector2,
	player_radius: float,
) -> float:
	var found := PackedInt32Array()
	swarm.buckets.query(at, def.burst_radius + swarm.max_radius(), found)
	for j: int in found:
		if j >= swarm.count or swarm.health[j] <= 0.0:
			continue
		var offset: Vector2 = swarm.positions[j] - at
		if offset.length() > def.burst_radius + swarm.radius_of(j):
			continue
		var direction: Vector2 = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
		swarm.damage(j, def.burst_enemy_damage, direction)
		swarm.knock(j, direction * SHOVE)
	if player_pos.distance_to(at) <= def.burst_radius + player_radius:
		return def.burst_damage
	return 0.0
