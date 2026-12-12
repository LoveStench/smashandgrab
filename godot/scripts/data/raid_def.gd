class_name RaidDef
extends RefCounted
## Raid rules from data/raid.json: agro, flow-field box, bulkheads, threat
## thermometer and horde angered, oxygen, escape pods. Tuned live (F3).

const SCHEMA := {
	"agro_radius": { "type": TYPE_FLOAT, "min": 32.0, "max": 1600.0 },
	"alarm_agro_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 4.0 },
	"field_box_width": { "type": TYPE_INT, "min": 16.0, "max": 400.0 },
	"field_box_height": { "type": TYPE_INT, "min": 16.0, "max": 400.0 },
	"bulkhead_hp": { "type": TYPE_FLOAT, "min": 1.0, "max": 5000.0 },
	"bulkhead_cost_per_hp": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"bulkhead_reach": { "type": TYPE_FLOAT, "min": 16.0, "max": 256.0 },
	"threat_start": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"threat_angered": { "type": TYPE_FLOAT, "min": 1.0, "max": 100.0 },
	"threat_warning": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"threat_kill_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 10.0 },
	"horde_spawn_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"horde_ramp_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 120.0 },
	"horde_max_rate": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"horde_max_awake": { "type": TYPE_INT, "min": 0.0, "max": 640.0, "optional": true },
	"hunter_quiet_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0, "optional": true },
	"hunter_check_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"hunter_max_distance": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0, "optional": true },
	"hunters_at_zero": { "type": TYPE_INT, "min": 0.0, "max": 64.0, "optional": true },
	"hunters_at_hundred": { "type": TYPE_INT, "min": 0.0, "max": 64.0, "optional": true },
	"threat_quiet_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"threat_drain_per_second": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"threat_angered_drain_per_second": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"wake_chain_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 640.0 },
	"wake_chain_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"oxygen_seconds": { "type": TYPE_FLOAT, "min": 10.0, "max": 3600.0 },
	"oxygen_low_fraction": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"oxygen_per_nest": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"style_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 30.0 },
	"style_c_kills": { "type": TYPE_INT, "min": 1.0, "max": 1000.0 },
	"style_b_kills": { "type": TYPE_INT, "min": 1.0, "max": 1000.0 },
	"style_a_kills": { "type": TYPE_INT, "min": 1.0, "max": 1000.0 },
	"style_s_kills": { "type": TYPE_INT, "min": 1.0, "max": 1000.0 },
	"style_b_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"style_a_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"style_s_scale": { "type": TYPE_FLOAT, "min": 1.0, "max": 10.0 },
	"style_threat_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"alarm_horde_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 4.0 },
	"oxygen_damage_per_second": { "type": TYPE_FLOAT, "min": 0.0, "max": 100.0 },
	"pod_seconds": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"pod_radius": { "type": TYPE_FLOAT, "min": 16.0, "max": 256.0 },
	"alarm_linger": { "type": TYPE_FLOAT, "min": 0.0, "max": 30.0 },
	"pack_creature": { "type": TYPE_STRING },
	"pack_size": { "type": TYPE_INT, "min": 1.0, "max": 24.0 },
	"pack_patrol_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 400.0 },
	"pack_alert_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 3200.0 },
	"vend_reach": { "type": TYPE_FLOAT, "min": 8.0, "max": 256.0 },
	"vend_repeat_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"vend_repeat_interval": { "type": TYPE_FLOAT, "min": 0.05, "max": 3.0 },
}

## Sleeping enemies wake within this distance (pixels); the pod alarm scales it.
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
## Thermometer fill at the start of a raid (0-100; set by the target later).
var threat_start: float = 25.0
## Past this fill the horde is angered.
var threat_angered: float = 90.0
## Crossing this fill plays the warning cue once (the line drawn on the meter is threat_angered).
var threat_warning: float = 75.0
## Every kill's threat weight is multiplied by this (one dial for how fast
## the meter climbs; howler screams are not scaled).
var threat_kill_scale: float = 1.0
## Horde angered spawns per second at first, doubling every ramp seconds, up to the max.
var horde_spawn_rate: float = 2.0
var horde_ramp_seconds: float = 15.0
var horde_max_rate: float = 24.0
## Horde spawns stop while this many enemies are awake, and refill as you
## kill (Draft 29: an absolute swarm, held at the 300 perf budget). 0 = no cap.
var horde_max_awake: int = 0
## Hunters (Draft 29): after this long with no awake enemy within
## hunter_check_radius of the player, the nearest off-screen sleepers within
## hunter_max_distance are sent at the player, hunters_at_zero at 0% threat up
## to hunters_at_hundred at 100%. 0 seconds = off.
var hunter_quiet_seconds: float = 0.0
var hunter_check_radius: float = 640.0
var hunter_max_distance: float = 900.0
var hunters_at_zero: int = 4
var hunters_at_hundred: int = 12
## Draft 28: seconds with no threat added before the meter drains, and the
## drain per second then; an angered horde drains at its own rate whatever
## you kill and calms back at the hulk's base threat. 0 = no draining.
var threat_quiet_seconds: float = 4.0
var threat_drain_per_second: float = 0.0
var threat_angered_drain_per_second: float = 0.0
## Draft 28: an enemy that wakes wakes the sleepers within this radius
## (pixels) after the delay, so a fight spreads to the rooms round it. 0 = off.
var wake_chain_radius: float = 0.0
var wake_chain_delay: float = 0.3
var oxygen_seconds: float = 240.0
## The low line, as a share of a full tank.
var oxygen_low_fraction: float = 0.25
## Draft 37: destroying a nest adds this much air, up to a full tank.
var oxygen_per_nest: float = 20.0
## Draft 37, the style rank (StyleMeter): a kill keeps the chain alive this
## long; kills in the chain to reach each rank, and what B, A and S multiply
## each kill's bits and item chance by (C is x1). Threat takes only
## `style_threat_share` of the bonus (Draft 38: the full bonus was too hard).
var style_seconds: float = 3.0
var style_c_kills: int = 3
var style_b_kills: int = 10
var style_a_kills: int = 25
var style_s_kills: int = 50
var style_b_scale: float = 1.5
var style_a_scale: float = 2.0
var style_s_scale: float = 3.0
var style_threat_share: float = 0.5
## Draft 37: a pod alarm alerts the horde. It pours in at this share of the
## angered rate while the alarm sounds. 0 = off.
var alarm_horde_scale: float = 0.2
var oxygen_damage_per_second: float = 4.0
## Seconds standing in a pod zone to launch, and the zone's radius.
var pod_seconds: float = 10.0
var pod_radius: float = 48.0
## The alarm keeps going this long after you leave a pod zone.
var alarm_linger: float = 4.0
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


static func from_dict(data: Dictionary) -> RaidDef:
	var def := RaidDef.new()
	DataSchema.apply(def, data)
	return def


func field_box() -> Vector2i:
	return Vector2i(field_box_width, field_box_height)


## Field cost of a closed bulkhead with `hp` left.
func bulkhead_cost(hp: float) -> int:
	return clampi(1 + roundi(hp * bulkhead_cost_per_hp), 1, 255)
