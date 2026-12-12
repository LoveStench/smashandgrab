class_name EntryDef
extends RefCounted
## The bullet-hell entry's numbers from data/entry.json (DESIGN §3, Draft 34).
## The playfield is a 3:4 column (field_width x field_height) in the middle of
## the 960x540 screen. Timings: the launch flash and fast flight, the shmup
## itself, then the insertion (warning, the hull rushing up, the impact).
## Base threat scales the entry two ways. Bullet speed rises gently (at threat
## 70 it is threat_boost_at_70 higher, linear). Density (foe count, how often
## they fire, power-up chance) runs from density_at_zero through
## density_at_median to density_at_full (Draft 36: 27% and 69% felt the same).

const SCHEMA := {
	"field_width": { "type": TYPE_FLOAT, "min": 200.0, "max": 960.0 },
	"field_height": { "type": TYPE_FLOAT, "min": 200.0, "max": 540.0 },
	"flash_seconds": { "type": TYPE_FLOAT, "min": 0.05, "max": 3.0 },
	"flight_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 10.0 },
	"shmup_seconds": { "type": TYPE_FLOAT, "min": 5.0, "max": 120.0 },
	"warning_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"rush_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"impact_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"ship_speed": { "type": TYPE_FLOAT, "min": 10.0, "max": 1000.0 },
	"laser_speed_scale": { "type": TYPE_FLOAT, "min": 0.1, "max": 1.0 },
	"ship_margin": { "type": TYPE_FLOAT, "min": 0.0, "max": 64.0 },
	"core_radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 16.0 },
	"pickup_radius": { "type": TYPE_FLOAT, "min": 4.0, "max": 96.0 },
	"bullet_radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 16.0 },
	"spread_fire_rate": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"spread_shots": { "type": TYPE_INT, "min": 1.0, "max": 15.0 },
	"spread_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 120.0 },
	"spread_damage": { "type": TYPE_FLOAT, "min": 0.1, "max": 1000.0 },
	"shot_speed": { "type": TYPE_FLOAT, "min": 50.0, "max": 3000.0 },
	"laser_dps": { "type": TYPE_FLOAT, "min": 1.0, "max": 10000.0 },
	"laser_width": { "type": TYPE_FLOAT, "min": 1.0, "max": 64.0 },
	"pulses": { "type": TYPE_INT, "min": 0.0, "max": 9.0 },
	"pulse_guard_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"lose_buff_guard_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0 },
	"buff_slots": { "type": TYPE_INT, "min": 1.0, "max": 9.0 },
	"buff_max_stacks": { "type": TYPE_INT, "min": 1.0, "max": 9.0 },
	"power_up_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"power_up_speed": { "type": TYPE_FLOAT, "min": 10.0, "max": 2000.0 },
	"threat_boost_at_70": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"density_median_threat": { "type": TYPE_FLOAT, "min": 1.0, "max": 99.0 },
	"density_at_zero": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"density_at_median": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"density_at_full": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"skip_hold_seconds": { "type": TYPE_FLOAT, "min": 0.1, "max": 5.0 },
	"bullet_cap": { "type": TYPE_INT, "min": 16.0, "max": 20000.0 },
	"shot_cap": { "type": TYPE_INT, "min": 16.0, "max": 4096.0 },
	"foe_cap": { "type": TYPE_INT, "min": 1.0, "max": 512.0 },
}

var field_width: float = 405.0
var field_height: float = 540.0
var flash_seconds: float = 0.1
var flight_seconds: float = 0.6
var shmup_seconds: float = 30.0
var warning_seconds: float = 0.5
var rush_seconds: float = 0.25
var impact_seconds: float = 0.2
var ship_speed: float = 230.0
## Holding the laser multiplies ship speed by this (D9: half speed).
var laser_speed_scale: float = 0.5
var ship_margin: float = 12.0
## The ship's hitbox: a small always-visible core (DoDonPachi style).
var core_radius: float = 3.0
var pickup_radius: float = 18.0
var bullet_radius: float = 4.0
var spread_fire_rate: float = 12.0
var spread_shots: int = 5
var spread_degrees: float = 30.0
var spread_damage: float = 6.0
var shot_speed: float = 720.0
var laser_dps: float = 90.0
var laser_width: float = 10.0
## Defence pulses (were "bombs"): each one goes off on its own when the ship is
## hit, clears every enemy bullet and guards the ship for a moment.
var pulses: int = 3
var pulse_guard_seconds: float = 1.5
## Hit with no pulses left: the newest buff is lost (D5) and this guard starts.
var lose_buff_guard_seconds: float = 1.5
var buff_slots: int = 3
var buff_max_stacks: int = 3
## A power-up pops out of its foe, then flies to the ship after this delay.
var power_up_delay: float = 0.2
var power_up_speed: float = 480.0
var threat_boost_at_70: float = 0.5
var density_median_threat: float = 45.0
var density_at_zero: float = 0.7
var density_at_median: float = 1.32
var density_at_full: float = 2.2
## Hold the skip key this long to skip a repeat entry (D7, no buffs).
var skip_hold_seconds: float = 1.0
var bullet_cap: int = 1500
var shot_cap: int = 256
var foe_cap: int = 64


static func from_dict(data: Dictionary) -> EntryDef:
	var def := EntryDef.new()
	DataSchema.apply(def, data)
	return def


## The bullet speed scale-up for a hulk of `base_threat` (0-100): 0 at threat 0,
## threat_boost_at_70 at threat 70.
func threat_boost(base_threat: int) -> float:
	return threat_boost_at_70 * maxf(float(base_threat), 0.0) / 70.0


## How busy the entry is at `base_threat` (0-100): multiplies the foes in each
## wave and the power-up chance.
func density(base_threat: int) -> float:
	var threat: float = clampf(float(base_threat), 0.0, 100.0)
	if threat <= density_median_threat:
		return lerpf(density_at_zero, density_at_median, threat / density_median_threat)
	var above: float = (threat - density_median_threat) / (100.0 - density_median_threat)
	return lerpf(density_at_median, density_at_full, above)


## How often foes fire at `base_threat`: their data's rate at the median.
func fire_scale(base_threat: int) -> float:
	return density(base_threat) / density_at_median


## When the shmup starts, counted from the launch.
func shmup_start() -> float:
	return flash_seconds + flight_seconds


## The insertion's length: the warning, the hull rushing up and the impact.
func insertion_seconds() -> float:
	return warning_seconds + rush_seconds + impact_seconds
