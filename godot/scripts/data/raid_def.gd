class_name RaidDef
extends RefCounted
## Raid rules from data/raid.json: agro, flow-field box, bulkheads, threat
## and its ranks, the enemy stream, the horde, oxygen, life pods. Tuned live (F3).

const SCHEMA := {
	"agro_radius": { "type": TYPE_FLOAT, "min": 32.0, "max": 1600.0 },
	"alarm_agro_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 4.0 },
	"field_box_width": { "type": TYPE_INT, "min": 16.0, "max": 400.0 },
	"field_box_height": { "type": TYPE_INT, "min": 16.0, "max": 400.0 },
	"bulkhead_hp": { "type": TYPE_FLOAT, "min": 1.0, "max": 5000.0 },
	"bulkhead_cost_per_hp": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bulkhead_reach": { "type": TYPE_FLOAT, "min": 16.0, "max": 256.0 },
	"threat_kill_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"threat_per_container": { "type": TYPE_FLOAT, "min": 0.0, "max": 50.0 },
	"threat_grace_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"threat_fall_per_second": { "type": TYPE_FLOAT, "min": 0.0, "max": 50.0 },
	"rank_b_at": { "type": TYPE_FLOAT, "min": 1.0, "max": 100.0 },
	"rank_a_at": { "type": TYPE_FLOAT, "min": 1.0, "max": 100.0 },
	"rank_s_at": { "type": TYPE_FLOAT, "min": 1.0, "max": 100.0 },
	"rank_b_amount": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"rank_a_amount": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"rank_s_amount": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"rank_b_quality": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"rank_a_quality": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"rank_s_quality": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"stream_at_zero": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"stream_at_hundred": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"stream_awake_at_zero": { "type": TYPE_INT, "min": 0.0, "max": 640.0 },
	"stream_awake_at_hundred": { "type": TYPE_INT, "min": 0.0, "max": 640.0 },
	"horde_spawn_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"horde_ramp_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 120.0 },
	"horde_max_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"horde_max_awake": { "type": TYPE_INT, "min": 0.0, "max": 640.0, "optional": true },
	"horde_tough_per_minute": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"elite_health": { "type": TYPE_FLOAT, "min": 1.0, "max": 20.0 },
	"elite_damage": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"elite_speed": { "type": TYPE_FLOAT, "min": 0.5, "max": 3.0 },
	"elite_size": { "type": TYPE_FLOAT, "min": 1.0, "max": 2.0 },
	"elite_threat": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"stalker_after_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 600.0 },
	"hunter_quiet_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0, "optional": true },
	"hunter_check_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"hunter_max_distance": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"hunters_at_zero": { "type": TYPE_INT, "min": 0.0, "max": 64.0, "optional": true },
	"hunters_at_hundred": { "type": TYPE_INT, "min": 0.0, "max": 64.0, "optional": true },
	"wake_chain_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 640.0 },
	"wake_chain_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"oxygen_seconds": { "type": TYPE_FLOAT, "min": 10.0, "max": 3600.0 },
	"oxygen_low_fraction": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"oxygen_per_nest": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"oxygen_damage_per_second": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"pod_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"pod_radius": { "type": TYPE_FLOAT, "min": 16.0, "max": 256.0 },
	"pod_board_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"pod_reach": { "type": TYPE_FLOAT, "min": 16.0, "max": 256.0 },
	"pod_no_spawn_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 2048.0 },
	"pack_creature": { "type": TYPE_STRING },
	"pack_size": { "type": TYPE_INT, "min": 1.0, "max": 24.0 },
	"pack_patrol_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 400.0 },
	"pack_alert_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0 },
	"vend_reach": { "type": TYPE_FLOAT, "min": 8.0, "max": 256.0 },
	"vend_repeat_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"vend_repeat_interval": { "type": TYPE_FLOAT, "min": 0.05, "max": 3.0 },
	"buff_slots": { "type": TYPE_INT, "min": 1.0, "max": 9.0 },
	"buff_max_stacks": { "type": TYPE_INT, "min": 1.0, "max": 9.0 },
	"buff_elite_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"buff_nest_chance": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"power_up_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"power_up_speed": { "type": TYPE_FLOAT, "min": 10.0, "max": 2000.0 },
	"power_up_radius": { "type": TYPE_FLOAT, "min": 4.0, "max": 96.0 },
}

## Sleeping enemies wake within this distance (pixels); a life pod's alarm scales it.
var agro_radius: float = 480.0
var alarm_agro_scale: float = 1.5
## Flow fields search a box this many cells wide and high round the player.
var field_box_width: int = 60
var field_box_height: int = 40
var bulkhead_hp: float = 300.0
## A closed bulkhead costs the flow fields 1 + hp * this many cells of detour.
var bulkhead_cost_per_hp: float = 0.04
## F reaches bulkheads within this many pixels.
var bulkhead_reach: float = 64.0
## Every kill's threat weight is multiplied by this (one dial for how fast
## the meter climbs; howler screams are not scaled).
var threat_kill_scale: float = 1.4
## A container broken adds this much threat.
var threat_per_container: float = 1.0
## Threat holds this long after the last kill or container, then falls.
var threat_grace_seconds: float = 2.0
var threat_fall_per_second: float = 1.5
## The ranks (ThreatMeter) are bands of the meter: where B, A and S start (C
## from 0), what each multiplies the bits and item chance of a drop by, and
## its loot quality (0-100 between a table's rarity_low and rarity_high).
var rank_b_at: float = 30.0
var rank_a_at: float = 60.0
var rank_s_at: float = 85.0
var rank_b_amount: float = 1.5
var rank_a_amount: float = 2.0
var rank_s_amount: float = 3.0
var rank_b_quality: float = 25.0
var rank_a_quality: float = 50.0
var rank_s_quality: float = 75.0
## The stream: awake enemies arriving per second, and how many may be awake
## before it holds off, at 0 and at 100 threat.
var stream_at_zero: float = 0.6
var stream_at_hundred: float = 5.0
var stream_awake_at_zero: int = 40
var stream_awake_at_hundred: int = 180
## The horde a life pod angers: spawns per second at first, doubling every
## ramp seconds, up to the max. It never stops.
var horde_spawn_rate: float = 2.0
var horde_ramp_seconds: float = 15.0
var horde_max_rate: float = 24.0
## Horde spawns hold while this many enemies are awake, and refill as you
## kill (Draft 29: an absolute swarm, held at the 300 perf budget). 0 = no cap.
var horde_max_awake: int = 0
## The share of tougher creatures in the horde grows by this much a minute.
var horde_tough_per_minute: float = 0.2
## An elite is its base creature times these (Good Luck! hulks, Draft 41);
## read when the raid starts.
var elite_health: float = 3.0
var elite_damage: float = 1.5
var elite_speed: float = 1.1
var elite_size: float = 1.3
var elite_threat: float = 2.0
## When a hulk's stalker comes (Draft 59).
var stalker_after_seconds: float = 45.0
## Hunters (Draft 29): after this long with no awake enemy within
## hunter_check_radius of the player, the nearest off-screen sleepers within
## hunter_max_distance are sent at the player, hunters_at_zero at 0% threat up
## to hunters_at_hundred at 100%. 0 seconds = off.
var hunter_quiet_seconds: float = 0.0
var hunter_check_radius: float = 640.0
var hunter_max_distance: float = 900.0
var hunters_at_zero: int = 4
var hunters_at_hundred: int = 12
## Draft 28: an enemy that wakes wakes the sleepers within this radius
## (pixels) after the delay, so a fight spreads to the rooms round it. 0 = off.
var wake_chain_radius: float = 0.0
var wake_chain_delay: float = 0.3
var oxygen_seconds: float = 240.0
## The low line, as a share of a full tank.
var oxygen_low_fraction: float = 0.25
## Draft 37: destroying a nest adds this much air, up to a full tank.
var oxygen_per_nest: float = 20.0
var oxygen_damage_per_second: float = 4.0
## Life pods: seconds from the button to READY, the boarding zone's radius (a
## half circle out from the wall), how long you stand in it to board, and how
## close F reaches the button.
var pod_seconds: float = 30.0
var pod_radius: float = 96.0
var pod_board_seconds: float = 1.0
var pod_reach: float = 64.0
## Draft 42: nothing arrives (stream or horde) within this distance of a pod,
## so the dead-end corridor behind you stays empty when you push out.
var pod_no_spawn_radius: float = 480.0
## Roaming packs: what they are made of, how fast they patrol, and how far an
## alerted pack wakes nests.
var pack_creature: String = "swarmer"
var pack_size: int = 6
var pack_patrol_speed: float = 45.0
var pack_alert_radius: float = 640.0
## E buys from a vending machine within this distance of its edge (pixels).
var vend_reach: float = 40.0
## Holding E buys again after this pause, then every interval (seconds).
var vend_repeat_delay: float = 0.4
var vend_repeat_interval: float = 0.3
## Raid buffs (Draft 50): `buff_slots` kinds at once, each stacking up to
## `buff_max_stacks`. They drop from kills: an elite by chance, a destroyed
## nest by its chance (always, at 1). A power-up pops out, waits
## `power_up_delay`, then flies to the player and is taken within
## `power_up_radius`, so it never slows you down.
var buff_slots: int = 3
var buff_max_stacks: int = 3
var buff_elite_chance: float = 0.25
var buff_nest_chance: float = 1.0
var power_up_delay: float = 0.35
var power_up_speed: float = 360.0
var power_up_radius: float = 18.0


static func from_dict(data: Dictionary) -> RaidDef:
	var def := RaidDef.new()
	DataSchema.apply(def, data)
	return def


func field_box() -> Vector2i:
	return Vector2i(field_box_width, field_box_height)


## Field cost of a closed bulkhead with `hp` left.
func bulkhead_cost(hp: float) -> int:
	return clampi(1 + roundi(hp * bulkhead_cost_per_hp), 1, 255)
