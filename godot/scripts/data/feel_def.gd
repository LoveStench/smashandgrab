class_name FeelDef
extends RefCounted
## Game-feel numbers from data/feel.json: screen shake, camera, recoil,
## hitstop and gore. Cosmetic only; no rule reads them. Tuned live in the
## tuning panel (F3).

const SCHEMA := {
	"shake_fire": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"shake_kill": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"shake_melee_hit": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"shake_hurt": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"shake_max_offset": { "type": TYPE_FLOAT, "min": 0.0, "max": 32.0 },
	"shake_decay": { "type": TYPE_FLOAT, "min": 0.1, "max": 20.0 },
	"camera_kick": { "type": TYPE_FLOAT, "min": 0.0, "max": 16.0 },
	"camera_kick_return": { "type": TYPE_FLOAT, "min": 1.0, "max": 60.0 },
	"camera_lead": { "type": TYPE_FLOAT, "min": 0.0, "max": 160.0 },
	"camera_lead_speed": { "type": TYPE_FLOAT, "min": 0.5, "max": 30.0 },
	"recoil_pixels": { "type": TYPE_FLOAT, "min": 0.0, "max": 12.0 },
	"muzzle_flash_size": { "type": TYPE_FLOAT, "min": 0.0, "max": 24.0 },
	"hitstop_kill": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.2 },
	"hitstop_melee": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.3 },
	"hitstop_min_interval": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0 },
	"hitstop_hurt": { "type": TYPE_FLOAT, "min": 0.0, "max": 0.2, "optional": true },
	"hurt_flash_alpha": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"hurt_flash_min": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"hurt_flash_scale": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0, "optional": true },
	"hurt_flash_time": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0, "optional": true },
	"hurt_lag_delay": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0, "optional": true },
	"hurt_lag_drain": { "type": TYPE_FLOAT, "min": 0.0, "max": 5.0, "optional": true },
	"low_health_fraction": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"low_health_beat": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0, "optional": true },
	"low_health_desaturate": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"stim_flash_alpha": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0, "optional": true },
	"stim_flash_time": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0, "optional": true },
	"gore_amount": { "type": TYPE_INT, "min": 0.0, "max": 3.0, "optional": true },
	"gore_droplets": { "type": TYPE_INT, "min": 0.0, "max": 64.0 },
	"gore_tick_droplets": { "type": TYPE_INT, "min": 0.0, "max": 2048.0 },
	"gore_speed": { "type": TYPE_FLOAT, "min": 0.0, "max": 900.0 },
	"gore_cone_degrees": { "type": TYPE_FLOAT, "min": 0.0, "max": 360.0 },
	"gore_back_fraction": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"gore_flight_time": { "type": TYPE_FLOAT, "min": 0.02, "max": 2.0 },
	"gore_drag": { "type": TYPE_FLOAT, "min": 0.0, "max": 20.0 },
	"gore_trail_spacing": { "type": TYPE_FLOAT, "min": 0.0, "max": 128.0 },
	"gore_stain_size": { "type": TYPE_FLOAT, "min": 1.0, "max": 16.0 },
	"gore_burst_size": { "type": TYPE_FLOAT, "min": 0.0, "max": 48.0 },
}

## Trauma (0..1) added per shot, per kill, per melee hit and per hurt.
var shake_fire: float = 0.0
var shake_kill: float = 0.0
var shake_melee_hit: float = 0.0
var shake_hurt: float = 0.0
## Shake offset in pixels at full trauma (offset scales with trauma squared).
var shake_max_offset: float = 0.0
## Trauma lost per second.
var shake_decay: float = 1.0
## Camera pushed back against the aim per shot (pixels), and how fast it returns (per second).
var camera_kick: float = 0.0
var camera_kick_return: float = 10.0
## Camera leads towards the aim by this many pixels, easing at this rate.
var camera_lead: float = 0.0
var camera_lead_speed: float = 5.0
## Player sprite pushed back per shot (pixels).
var recoil_pixels: float = 0.0
var muzzle_flash_size: float = 4.0
## Simulation freeze (seconds) on a kill and on a melee hit, at most once per interval.
var hitstop_kill: float = 0.0
var hitstop_melee: float = 0.0
var hitstop_min_interval: float = 0.0
## Damage feedback (Stage 4 playtest, Draft 29). Freeze on taking a hit (at
## most once per hitstop_min_interval, so a biting swarm cannot stutter it).
var hitstop_hurt: float = 0.0
## Red full-screen hit flash: peak alpha, strength = min + health lost
## (fraction of max) * scale (capped at 1), fading over hurt_flash_time.
var hurt_flash_alpha: float = 0.0
var hurt_flash_min: float = 0.4
var hurt_flash_scale: float = 4.0
var hurt_flash_time: float = 0.2
## The health bar's lost chunk waits this long (s), then drains at this many
## bar-lengths per second.
var hurt_lag_delay: float = 0.4
var hurt_lag_drain: float = 0.8
## Low health: below this fraction a heartbeat plays every low_health_beat
## seconds and the screen pulses grey by up to low_health_desaturate.
var low_health_fraction: float = 0.0
var low_health_beat: float = 0.8
var low_health_desaturate: float = 0.0
## Stim pulse: a blue full-screen flash like the hit flash (peak alpha, fade).
var stim_flash_alpha: float = 0.0
var stim_flash_time: float = 0.35
## How much a kill leaves: 0 no splats, 1 a little, 2 more, 3 extreme
## (GoreSplats.PLANS, GoreSim.GIB_SCALES).
var gore_amount: int = 0
## Blood droplets per death, launch speed (px/s) and cone around the shot direction.
var gore_droplets: int = 0
## New droplets allowed per tick, shared out between that tick's kills
## (GoreSim.droplet_share); 0 = no limit.
var gore_tick_droplets: int = 0
var gore_speed: float = 0.0
var gore_cone_degrees: float = 60.0
## Share of droplets thrown out the back (along the shot); the rest go everywhere.
var gore_back_fraction: float = 0.5
var gore_flight_time: float = 0.3
var gore_drag: float = 0.0
## A droplet leaves a stain every this many pixels of flight (0 = only where it lands).
var gore_trail_spacing: float = 0.0
## Largest droplet stain and the central burst stain, in pixels.
var gore_stain_size: float = 3.0
var gore_burst_size: float = 0.0


static func from_dict(data: Dictionary) -> FeelDef:
	var def := FeelDef.new()
	DataSchema.apply(def, data)
	return def
