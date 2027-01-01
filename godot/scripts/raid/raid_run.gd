class_name RaidRun
extends RefCounted
## One raid's rules, scene-free (DESIGN §5, Draft 40): threat and its ranks,
## the enemies that arrive, the oxygen countdown, life pods and the outcome.
## The raid scene feeds it kills, broken containers and the player's position,
## and reads back damage, spawns, loot quality and events.

## Most of a spawn group that may be tough kinds.
const MAX_TOUGH := 0.6
const NO_CAP := 1000000

var def: RaidDef
var difficulty: DifficultyDef
var threat: ThreatMeter
var oxygen: OxygenTank
var pods: PodSet
var spawner: HordeSpawner
## The share of the stream that still comes in ones and twos (HordeWaves
## lowers it while the rest comes in waves).
var stream_share: float = 1.0
## "" while running, then "extracted" or "died".
var outcome: String = ""
var cause: String = ""
var seconds: float = 0.0
var kills: int = 0
## Nests broken.
var nests: int = 0


func _init(
	raid_def: RaidDef,
	pod_positions: Array[Vector2],
	rng_seed: int,
	hulk_difficulty: DifficultyDef = null,
	pod_facings: Array[Vector2] = [],
	air_seconds: float = 0.0,
) -> void:
	def = raid_def
	difficulty = hulk_difficulty if hulk_difficulty != null else DifficultyDef.new()
	threat = ThreatMeter.new(raid_def)
	## A hulk's own air (the event hulk, Draft 45) or the raid's.
	var air: float = air_seconds if air_seconds > 0.0 else raid_def.oxygen_seconds
	oxygen = OxygenTank.new(
		air,
		air * raid_def.oxygen_low_fraction,
		raid_def.oxygen_damage_per_second,
	)
	pods = PodSet.new(pod_positions, raid_def, pod_facings)
	spawner = HordeSpawner.new(raid_def, rng_seed)


func is_over() -> bool:
	return outcome != ""


## A kill adds its threat, and a nest gives air back. Returns the seconds of
## oxygen gained.
func on_kill(enemy: EnemyDef) -> float:
	kills += 1
	threat.add(enemy.threat * def.threat_kill_scale)
	if enemy.behaviour != "nest":
		return 0.0
	nests += 1
	if is_over():
		return 0.0
	return oxygen.add(def.oxygen_per_nest)


func on_container_broken() -> void:
	threat.add(def.threat_per_container)


## Loot quality now (0-100): the rank's, plus the hulk's difficulty.
func loot_quality() -> float:
	return minf(threat.quality() + difficulty.loot_bonus, ThreatMeter.FULL)


## How much more than a table's plain roll a drop holds: the rank's, times the
## hulk's (Draft 59).
func loot_amount() -> float:
	return threat.amount() * difficulty.loot_amount


## Sets off life pod `i`: threat locks and the horde comes. False if it cannot.
func start_pod(i: int) -> bool:
	if is_over() or not pods.start(i):
		return false
	threat.lock()
	return true


## The horde is pouring in: from the moment a life pod is set off.
func horde_out() -> bool:
	return pods.alarm_active()


## Advances the clock, threat, pods and oxygen. Returns oxygen damage for
## this tick.
func tick(delta: float, player_pos: Vector2) -> float:
	if is_over():
		return 0.0
	seconds += delta
	threat.tick(delta)
	pods.tick(delta, player_pos)
	if pods.launched != PodSet.NONE:
		outcome = "extracted"
		return 0.0
	return oxygen.tick(delta)


## Enemies due from off screen this tick: the stream, or the horde once a pod
## is set off, never taking the awake swarm past its cap.
func spawns_due(delta: float, awake: int) -> int:
	if is_over():
		return 0
	var due: int = 0
	if horde_out():
		due = spawner.horde(delta, difficulty.spawn_scale)
	else:
		due = spawner.stream(delta, threat.value, difficulty.spawn_scale * stream_share)
	return clampi(due, 0, stream_room(awake))


## How many more may wake before the stream (and its waves) must hold off; the
## horde's own cap once a life pod is set off.
func stream_room(awake: int) -> int:
	return maxi(_awake_cap() - awake, 0)


func _awake_cap() -> int:
	if not horde_out():
		return _crowd_cap(spawner.stream_cap(threat.value))
	return _crowd_cap(def.horde_max_awake) if def.horde_max_awake > 0 else NO_CAP


## An awake cap at this difficulty, never past the swarm budget.
func _crowd_cap(base: int) -> int:
	var scaled: int = roundi(base * difficulty.crowd)
	return mini(scaled, def.horde_max_awake) if def.horde_max_awake > 0 else scaled


## Share of those spawns that are tough kinds; it grows while the horde is out.
func tough_share() -> float:
	var grown: float = spawner.elapsed / 60.0 * def.horde_tough_per_minute
	return minf(difficulty.tough + grown, MAX_TOUGH)


## Agro range multiplier: wider while a life pod's alarm sounds.
func agro_scale() -> float:
	return def.alarm_agro_scale if pods.alarm_active() else 1.0


func died(death_cause: String) -> void:
	if not is_over():
		outcome = "died"
		cause = death_cause


## The dev run log row for this raid.
func log_row(loot_value: int = 0, bits_spent: int = 0, loot_lost: int = 0) -> Dictionary:
	return {
		"finished_at": Time.get_datetime_string_from_system(),
		"outcome": outcome,
		"cause": cause,
		"threat_pct": roundi(threat.value),
		"rank": threat.letter(),
		"peak_threat_pct": roundi(threat.peak),
		"pod_started": pods.alarm_active(),
		"pod_waited_s": snappedf(pods.waited, 0.1),
		"oxygen_left_s": roundi(oxygen.seconds_left),
		"loot_value": loot_value,
		"loot_lost": loot_lost,
		"run_s": snappedf(seconds, 0.1),
		"kills": kills,
		"bits_spent": bits_spent,
		"kept_slots": "",
		"recycled_bits": "",
		"level": "test level",
		"level_seed": "",
		"difficulty": difficulty.name,
		# Filled in by Main (Stage 5): blank in tests and the sandbox.
		"kit": "",
		"supplies_bits": "",
		"refund_bits": "",
		"slot": "",
		# Filled in by Main: the launch played or none; the buffs held at the end.
		"entry": "",
		"buffs": "",
		"upgrades": "",
		"power": "",
		"gear": "",
		"mods": "",
		"ritual_level": "",
		"parts": "",
		"nests": nests,
		"hunts": "",
		"picks": "",
		"prize": "",
		"prize_taken": "",
		"infestation": "",
		"machines": "",
		"machine_kills": 0,
		"machine_damage": 0,
		"captains": 0,
		"damage_taken": "",
		"gun_seconds": "",
		"s_at": "",
		"stims_used": 0,
		"grenades_used": 0,
		"debug": false,
	}
