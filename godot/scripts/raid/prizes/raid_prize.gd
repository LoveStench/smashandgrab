class_name RaidPrize
extends RefCounted
## The hulk's prize in the raid (DESIGN §5, Draft 68), scene-free. F takes it:
## - the reactor core pays at once; then it is dark, air leaks and threat
##   never falls;
## - the specimen vault has four cells, and each pays and lets out an elite;
## - the Heart wakes and shuts the ways out for you (creatures still come in)
##   until it dies, and pays then;
## - the First seed pays at once, and vines close every doorway on the hulk.

const NONE := -1
const HEART_ID := "the_heart"
## Its sheet's loop, a frame for each quarter of a beat.
const HEART_FPS := 5.6
const GONE := Vector2i(-1, -1)
## Loot from a machine lands in front of it, not in it.
const FRONT := Vector2(0, 40)
## Where each cell's creature climbs out, round the vault.
const OUT: Array[Vector2] = [Vector2(-34, 34), Vector2(-12, 38), Vector2(12, 38), Vector2(34, 34)]

var def: PrizeDef
var reach: float = 44.0
var at := Vector2.ZERO
## The floor tiles that shut while the Heart lives.
var gates: Array[Vector2i] = []
## How many times it has been taken.
var used: int = 0
## The Heart's id in the swarm while it lives, and its health (0-1).
var heart: int = NONE
var heart_health: float = 1.0
var is_shut: bool = false
## The First seed's; null for any other prize.
var vines: RaidVines
var cues: Array[StringName] = []
var cue_at := PackedVector2Array()

var _shut_left: float = 0.0


func _init(prize: PrizeDef, how_close: float, cell: Vector2i, ways_out: Array[Vector2i]) -> void:
	def = prize
	reach = how_close
	at = RoomGrid.cell_center(cell)
	gates = ways_out
	if def.id == PrizeDef.SEED:
		vines = RaidVines.new(gates, def.cuts, def.cut_damage)


func is_taken() -> bool:
	return used >= def.uses


func in_reach(player: Vector2) -> bool:
	return not is_taken() and player.distance_to(at) <= reach


## The machines stand in the way; the Heart's place must stay open for it.
func block(grid: RoomGrid) -> void:
	if def.id != PrizeDef.HEART:
		grid.set_solid(RoomGrid.world_to_cell(at), true)


## The creatures it needs besides the hulk's own: the Heart, or the vault's
## elites. `known` are the ids there are already.
func extra_creatures(raid: RaidDef, known: Array) -> Array[EnemyDef]:
	var made: Array[EnemyDef] = []
	for creature: String in def.creatures:
		var kind: EnemyDef = GameData.enemy(creature)
		var extra: EnemyDef = _heart_of(kind)
		if def.id != PrizeDef.HEART:
			extra = EnemyDef.elite_of(kind, raid)
		if not known.has(extra.id):
			made.append(extra)
	return made


func _heart_of(kind: EnemyDef) -> EnemyDef:
	var big: EnemyDef = kind.copy_as(HEART_ID)
	big.radius = EnemyDef.SCHEMA["radius"]["max"]
	big.loop_fps = HEART_FPS
	big.max_health *= def.health
	big.nest_spawn_interval *= 0.75
	big.nest_spawn_budget *= 2
	return big


## F at it. `type_of` maps creature ids to swarm types. False if nothing
## happened.
func take(run: RaidRun, swarm: SwarmSim, type_of: Dictionary, loot: RaidLoot) -> bool:
	if is_taken():
		return false
	used += 1
	run.threat.add(def.threat)
	match def.id:
		PrizeDef.CORE:
			run.oxygen.rate = def.air_rate
			run.threat.steady = def.holds_threat
			_pay(run, loot)
			_cue(&"prize_core", at)
		PrizeDef.VAULT:
			_let_out(swarm, type_of)
			_pay(run, loot)
			_cue(&"prize_cell", at)
		PrizeDef.HEART:
			_wake_heart(swarm, type_of)
		PrizeDef.SEED:
			_pay(run, loot)
			_cue(&"prize_seed", at)
	return true


## The next cell's elite, awake.
func _let_out(swarm: SwarmSim, type_of: Dictionary) -> void:
	var id: String = EnemyDef.elite_id(def.creatures[(used - 1) % def.creatures.size()])
	if type_of.has(id):
		swarm.spawn(at + OUT[(used - 1) % OUT.size()], type_of[id], true)
		swarm.reindex()


func _wake_heart(swarm: SwarmSim, type_of: Dictionary) -> void:
	var i: int = swarm.spawn(at, type_of.get(HEART_ID, 0), true)
	swarm.reindex()
	heart = swarm.ids[i] if i >= 0 else NONE
	_shut_left = def.shut_seconds
	_cue(&"prize_heart", at)


## Shuts the ways out after F, follows the Heart, pays when it dies and opens
## the ways out then (or once the time is up).
func step(delta: float, run: RaidRun, swarm: SwarmSim, grid: RoomGrid, loot: RaidLoot) -> void:
	if vines != null and is_taken() and not vines.closed:
		vines.close(grid)
	if heart != NONE:
		if not is_shut and _shut_left > 0.0:
			_set_gates(grid, true)
		var i: int = swarm.index_of_id(heart)
		if i >= 0:
			heart_health = clampf(swarm.health[i] / swarm.full_health(i), 0.0, 1.0)
		else:
			heart = NONE
			heart_health = 0.0
			_pay(run, loot)
			_cue(&"prize_heart_dead", at)
	if not is_shut:
		return
	_shut_left -= delta
	if heart == NONE or _shut_left <= 0.0:
		_shut_left = 0.0
		_set_gates(grid, false)
		_cue(&"prize_gates_open", at)


func _set_gates(grid: RoomGrid, shut: bool) -> void:
	is_shut = shut
	for cell: Vector2i in gates:
		grid.set_vent(cell, shut)


func seconds_shut() -> int:
	return ceili(_shut_left) if is_shut else 0


func _pay(run: RaidRun, loot: RaidLoot) -> void:
	var quality: float = minf(run.loot_quality() + def.quality, ThreatMeter.FULL)
	var spot: Vector2 = at if def.id == PrizeDef.HEART else at + FRONT
	for k: int in def.rolls:
		loot.drop_from(def.table, spot, quality, run.loot_amount())


func clear_cues() -> void:
	cues.clear()
	cue_at.clear()


func _cue(id: StringName, where: Vector2) -> void:
	cues.append(id)
	cue_at.append(where)
