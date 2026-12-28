class_name CreatureDirector
extends RefCounted
## Runs every creature behaviour around the shared swarm in a fixed order and
## applies their rule effects: howler screams add threat, wake nests and
## summon creatures, alerted packs wake nests, bloaters burst. Turns their events into cues.
## The raid scene calls before_swarm, think, then on_deaths each tick.

var ranged := RangedBehaviour.new()
var lasso := LassoBehaviour.new()
var howler := HowlerBehaviour.new()
var stalker: StalkBehaviour
var nests: NestBehaviour
var packs := PackSet.new()
var footfalls := Footfalls.new()
var idle: IdleBehaviour
## Bloater bursts and nests destroyed this tick (caller-visible; cleared by emit_cues).
var bursts := PackedVector2Array()
## Radius and container damage of each burst (parallel to bursts).
var burst_radii := PackedFloat32Array()
var burst_damage := PackedFloat32Array()
var nests_destroyed := PackedVector2Array()
## Where each scream's summons arrived (first spot), for the cue.
var summons := PackedVector2Array()
## A scream summons no one past this many awake (0: no cap).
var awake_cap: int = 0
## Bodies of a wave still on their way; they count towards the cap.
var coming: int = 0

var _swarm: SwarmSim
var _grid: RoomGrid
var _raid_def: RaidDef
var _type_of: Dictionary[String, int]
var _rng := RandomNumberGenerator.new()


func _init(
	swarm: SwarmSim,
	grid: RoomGrid,
	raid_def: RaidDef,
	type_of: Dictionary[String, int],
	rng_seed: int,
) -> void:
	_swarm = swarm
	_grid = grid
	_raid_def = raid_def
	_type_of = type_of
	awake_cap = raid_def.horde_max_awake
	nests = NestBehaviour.new(rng_seed)
	idle = IdleBehaviour.new(rng_seed)
	stalker = StalkBehaviour.new(rng_seed)
	_rng.seed = rng_seed


## Sleepers mill about, packs patrol (and alert nests), nests spawn.
func before_swarm(delta: float, player_pos: Vector2, threat: ThreatMeter) -> void:
	var idle_reach: float = _raid_def.field_box_width * RoomGrid.TILE * 0.5
	idle.step(_swarm, _grid, delta, player_pos, idle_reach)
	var first_new: int = packs.alerts.size()
	packs.step(_swarm, _grid, delta, _raid_def.pack_patrol_speed)
	for k: int in range(first_new, packs.alerts.size()):
		var at: Vector2 = packs.alerts[k]
		NestBehaviour.wake_within(_swarm, at, _raid_def.pack_alert_radius)
	nests.step(_swarm, delta, player_pos, _raid_def.agro_radius, threat.value, _type_of, _grid)


## Ranged, lasso, howler and stalker behaviour. Returns the lasso's pull on the player.
func think(
	delta: float,
	player_pos: Vector2,
	player_radius: float,
	player_dashing: bool,
	shots: EnemyShotSim,
	view: Rect2,
	threat: ThreatMeter,
) -> Vector2:
	ranged.step(_swarm, _grid, delta, player_pos, shots)
	var pull: Vector2 = lasso.step(_swarm, _grid, delta, player_pos, player_radius, player_dashing)
	stalker.step(_swarm, _grid, delta, player_pos)
	var first_new: int = howler.screams.size()
	howler.step(_swarm, delta, view)
	for k: int in range(first_new, howler.screams.size()):
		var def: EnemyDef = _swarm.def_of_type(howler.scream_types[k])
		threat.add(def.scream_threat)
		NestBehaviour.wake_within(_swarm, howler.screams[k], def.scream_radius)
		_summon(def, howler.screams[k], view)
	return pull


## Spawns a scream's summons, awake, out of sight round the howler: as many as
## the awake cap has room for.
func _summon(def: EnemyDef, at: Vector2, view: Rect2) -> void:
	if def.scream_summon_count <= 0 or not _type_of.has(def.scream_summon):
		return
	var amount: int = def.scream_summon_count
	if awake_cap > 0:
		amount = mini(amount, awake_cap - _swarm.awake_count() - coming)
	if amount <= 0:
		return
	var spots: PackedVector2Array = HowlerBehaviour.summon_spots(_grid, at, amount, view, _rng)
	for spot: Vector2 in spots:
		_swarm.spawn(spot, _type_of[def.scream_summon], true)
	if not spots.is_empty():
		summons.append(spots[0])
		_swarm.reindex()


## Bloater blasts and destroyed nests for this tick's deaths (call before
## the deaths are cleared). Returns blast damage to the player.
func on_deaths(player_pos: Vector2, player_radius: float) -> float:
	var dealt: float = 0.0
	for k: int in _swarm.deaths.size():
		var def: EnemyDef = _swarm.def_of_type(_swarm.death_types[k])
		if def.bursts():
			bursts.append(_swarm.deaths[k])
			burst_radii.append(def.burst_radius)
			burst_damage.append(def.burst_enemy_damage)
			dealt += Blasts.explode(_swarm, _swarm.deaths[k], def, player_pos, player_radius)
		elif def.is_anchored():
			nests_destroyed.append(_swarm.deaths[k])
	return dealt


func emit_cues(delta: float, view: Rect2) -> void:
	_play(&"spitter_windup", ranged.windups)
	_play(&"spitter_shot", ranged.shots)
	_play(&"lasso_throw", lasso.throws)
	_play(&"lasso_grab", lasso.grabs)
	_play(&"lasso_break", lasso.breaks)
	_play(&"howler_charge", howler.charges)
	_play(&"howler_scream", howler.screams)
	_play(&"follower_mark", stalker.marks)
	_play(&"follower_blink", stalker.arrivals)
	_play(&"nest_wake", nests.activations)
	_play(&"nest_spawn", nests.spawn_rounds)
	_play(&"pack_alert", packs.alerts)
	_play(&"pack_alert", summons)
	_play(&"bloater_burst", bursts)
	_play(&"nest_destroyed", nests_destroyed)
	if _type_of.has("brute"):
		_play(&"brute_footfall", footfalls.tick(delta, _swarm, _type_of["brute"], view))
	ranged.clear_events()
	lasso.clear_events()
	howler.clear_events()
	stalker.clear_events()
	nests.clear_events()
	packs.alerts.clear()
	bursts.clear()
	burst_radii.clear()
	burst_damage.clear()
	nests_destroyed.clear()
	summons.clear()


static func _play(id: StringName, positions: PackedVector2Array) -> void:
	for at: Vector2 in positions:
		CueBus.play(id, at)
