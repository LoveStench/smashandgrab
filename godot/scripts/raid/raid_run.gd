class_name RaidRun
extends RefCounted
## One raid's rules, scene-free: the threat thermometer, horde angered, the
## oxygen countdown, escape pods and the outcome. The raid scene feeds it
## kills, damage sources and the player's position, and reads back damage,
## horde spawns and events.

var def: RaidDef
var threat: ThreatMeter
var oxygen: OxygenTank
var pods: PodSet
var horde: HordeSpawner
var style: StyleMeter
## "" while running, then "extracted" or "died".
var outcome: String = ""
var cause: String = ""
var seconds: float = 0.0
var kills: int = 0


func _init(raid_def: RaidDef, pod_positions: Array[Vector2], rng_seed: int) -> void:
	def = raid_def
	threat = ThreatMeter.new(
		raid_def.threat_start,
		raid_def.threat_angered,
		raid_def.threat_warning,
	)
	oxygen = OxygenTank.new(
		raid_def.oxygen_seconds,
		raid_def.oxygen_seconds * raid_def.oxygen_low_fraction,
		raid_def.oxygen_damage_per_second,
	)
	pods = PodSet.new(pod_positions, raid_def)
	horde = HordeSpawner.new(raid_def, rng_seed)
	style = StyleMeter.new(raid_def)
	_apply_horde_rules()


func is_over() -> bool:
	return outcome != ""


## A kill: it extends the style chain, counts towards beating an angered
## horde or else adds its threat (never for an enemy the horde brought), and
## a nest gives air back. Returns the seconds of oxygen gained.
func on_kill(enemy: EnemyDef, horde_born: bool = false) -> float:
	kills += 1
	style.on_kill()
	if threat.is_angered():
		if threat.horde_kill():
			horde.reset()
	elif not horde_born:
		threat.add(enemy.threat * def.threat_kill_scale)
	if is_over() or enemy.behaviour != "nest":
		return 0.0
	return oxygen.add(def.oxygen_per_nest)


## The horde is pouring in: angered by threat, or alerted by a pod alarm.
func horde_out() -> bool:
	return threat.is_angered() or (pods.alarm_active() and def.alarm_horde_scale > 0.0)


## Advances the clock, threat, pods and oxygen. Returns oxygen damage for
## this tick. A horde that stops starts its ramp again next time.
func tick(delta: float, player_pos: Vector2) -> float:
	if is_over():
		return 0.0
	seconds += delta
	# Copied each tick so F3 edits to the raid data apply at once.
	threat.quiet_seconds = def.threat_quiet_seconds
	threat.drain_rate = def.threat_drain_per_second
	_apply_horde_rules()
	var was_out: bool = horde_out()
	threat.tick(delta)
	style.tick(delta)
	pods.tick(delta, player_pos)
	if was_out and not horde_out():
		horde.reset()
	if pods.launched >= 0:
		outcome = "extracted"
		return 0.0
	return oxygen.tick(delta)


## Horde spawns due this tick (zero until the horde is angered or a pod alarm
## alerts it, which pours at alarm_horde_scale of the rate), never taking the
## awake swarm past horde_max_awake. The angered wave stops at horde_size.
func horde_due(delta: float, awake: int = 0) -> int:
	if is_over() or not horde_out():
		return 0
	var wave_left: int = def.horde_size - horde.sent if threat.is_angered() else 0
	if wave_left <= 0 and not pods.alarm_active():
		return 0
	var due: int = horde.tick(delta, 1.0 if wave_left > 0 else def.alarm_horde_scale)
	if wave_left > 0:
		due = mini(due, wave_left)
	if def.horde_max_awake > 0:
		due = clampi(due, 0, maxi(def.horde_max_awake - awake, 0))
	return due


## The scene placed `amount` of the horde due (a spot is not always found).
func horde_sent(amount: int) -> void:
	if threat.is_angered():
		horde.sent += amount


func _apply_horde_rules() -> void:
	threat.horde_size = def.horde_size
	threat.cool_seconds = def.horde_cool_seconds


## Agro range multiplier: wider while a pod alarm sounds.
func agro_scale() -> float:
	return def.alarm_agro_scale if pods.alarm_active() else 1.0


func died(death_cause: String) -> void:
	if not is_over():
		outcome = "died"
		cause = death_cause


## The dev run log row for this raid; ammo columns come from `armament`
## (zeros without one).
func log_row(
	loot_value: int = 0,
	armament: Armament = null,
	bits_spent: int = 0,
	loot_lost: int = 0,
) -> Dictionary:
	return {
		"finished_at": Time.get_datetime_string_from_system(),
		"outcome": outcome,
		"cause": cause,
		"threat_pct": roundi(threat.value),
		"peak_threat_pct": roundi(threat.peak),
		"hordes_beaten": threat.beaten,
		"oxygen_left_s": roundi(oxygen.seconds_left),
		"loot_value": loot_value,
		"loot_lost": loot_lost,
		"run_s": snappedf(seconds, 0.1),
		"kills": kills,
		"best_chain": style.best,
		"ammo_spent": armament.ammo_spent if armament != null else 0,
		"ammo_found": armament.ammo_found if armament != null else 0,
		"ammo_left": armament.ammo if armament != null else 0,
		"bits_spent": bits_spent,
		"kept_slots": "",
		"recycled_bits": "",
		"level": "test level",
		"level_seed": "",
		"base_threat": roundi(def.threat_start),
		# Filled in by Main (Stage 5): blank in tests and the sandbox.
		"kit": "",
		"supplies_bits": "",
		"refund_bits": "",
		"slot": "",
		# Filled in by Main (Stage 6): played, skipped or none; the buffs held.
		"entry": "",
		"buffs": "",
	}
