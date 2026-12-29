class_name Captain
extends RefCounted
## The leader of a rank S wave (DESIGN §5, Draft 87): the toughest creature its
## hulk already has, bigger, one at a time, so there is always one target worth
## going for. Kill it and every enemy bullet in the air turns into bits that fly
## to you, and three power-ups land. One that bursts on you pays nothing. Pure:
## the raid scene places it, ticks this and pays.

const ID := "captain"

## Its stable swarm id, -1 with none alive.
var id: int = -1
var at := Vector2.ZERO
## Share of its health left.
var left: float = 0.0
## Ring size, for the view.
var radius: float = 0.0
var kills: int = 0

var _index: int = 0


## The captain's creature for a hulk: `base`, with this much health, drawn
## `size` times bigger.
static func def_of(base: EnemyDef, health: float, size: float) -> EnemyDef:
	var def: EnemyDef = base.copy_as(ID)
	def.draw_scale = size
	def.radius = minf(def.radius * size, EnemyDef.SCHEMA["radius"]["max"])
	def.max_health = health
	def.knockback_resist = maxf(def.knockback_resist, 0.8)
	return def


func is_alive() -> bool:
	return id >= 0


## Enemy i of the swarm is the captain now.
func placed(swarm: SwarmSim, i: int) -> void:
	id = swarm.ids[i]
	_index = i
	_look(swarm, i)


## Keeps up with it, after the swarm moved.
func follow(swarm: SwarmSim) -> void:
	if id < 0:
		return
	if _index >= swarm.count or swarm.ids[_index] != id:
		_index = swarm.index_of_id(id)
	if _index < 0:
		id = -1
		_index = 0
		return
	_look(swarm, _index)


## This tick's dead. Returns where the player killed it, else INF.
func fell(swarm: SwarmSim) -> Vector2:
	var k: int = swarm.death_ids.find(id) if id >= 0 else -1
	if k < 0:
		return Vector2.INF
	var burst: bool = swarm.own_bursts.has(id)
	id = -1
	if burst:
		return Vector2.INF
	kills += 1
	return swarm.deaths[k]


func _look(swarm: SwarmSim, i: int) -> void:
	at = swarm.positions[i]
	radius = swarm.radius_of(i)
	left = clampf(swarm.health[i] / swarm.full_health(i), 0.0, 1.0)
