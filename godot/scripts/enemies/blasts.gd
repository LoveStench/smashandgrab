class_name Blasts
extends RefCounted
## Blasts: bloater bursts and frag grenades. A blast hurts the player and
## every enemy within its radius (bloaters included, so blasts chain from
## one tick to the next), and shoves enemies outward.

const SHOVE := 260.0


## Bursts `def`'s blast at `at`. Returns damage to the player.
static func explode(
	swarm: SwarmSim,
	at: Vector2,
	def: EnemyDef,
	player_pos: Vector2,
	player_radius: float,
) -> float:
	return explode_at(
		swarm,
		at,
		def.burst_radius,
		def.burst_enemy_damage,
		def.burst_damage,
		player_pos,
		player_radius,
	)


## A blast of `radius` at `at`: `enemy_damage` to every enemy it reaches.
## Returns `player_damage` if it reaches the player, else 0.
static func explode_at(
	swarm: SwarmSim,
	at: Vector2,
	radius: float,
	enemy_damage: float,
	player_damage: float,
	player_pos: Vector2,
	player_radius: float,
) -> float:
	var found := PackedInt32Array()
	swarm.buckets.query(at, radius + swarm.max_radius(), found)
	for j: int in found:
		if j >= swarm.count or swarm.health[j] <= 0.0:
			continue
		var offset: Vector2 = swarm.positions[j] - at
		if offset.length() > radius + swarm.radius_of(j):
			continue
		var direction: Vector2 = offset.normalized() if offset != Vector2.ZERO else Vector2.RIGHT
		swarm.damage(j, enemy_damage, direction)
		swarm.knock(j, direction * SHOVE)
	if player_pos.distance_to(at) <= radius + player_radius:
		return player_damage
	return 0.0
