class_name LootRulesDef
extends RefCounted
## Ground loot and magnet rules from data/loot_rules.json (DESIGN §9, Draft
## 17). Tuned live (F3). Real levels have tighter rooms than the test level,
## so the magnet is tuned there.

const SCHEMA := {
	"magnet_radius": { "type": TYPE_FLOAT, "min": 1.0, "max": 1000.0 },
	"magnet_radius_min": { "type": TYPE_FLOAT, "min": 1.0, "max": 1000.0 },
	"magnet_radius_max": { "type": TYPE_FLOAT, "min": 1.0, "max": 1000.0 },
	"bounce_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 3.0 },
	"bounce_speed_min": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0 },
	"bounce_speed_max": { "type": TYPE_FLOAT, "min": 0.0, "max": 1000.0 },
	"bounce_drag": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"pull_accel": { "type": TYPE_FLOAT, "min": 1.0, "max": 20000.0 },
	"pull_speed": { "type": TYPE_FLOAT, "min": 1.0, "max": 3000.0 },
	"pickup_reach": { "type": TYPE_FLOAT, "min": 1.0, "max": 64.0 },
	"ground_cap": { "type": TYPE_INT, "min": 8.0, "max": 4096.0 },
	"merge_radius": { "type": TYPE_FLOAT, "min": 0.0, "max": 128.0 },
	"grain_cap": { "type": TYPE_INT, "min": 1.0, "max": 8192.0 },
	"grain_hues": { "type": TYPE_INT, "min": 1.0, "max": 64.0 },
	"grain_size": { "type": TYPE_INT, "min": 1.0, "max": 4.0 },
	"grain_saturation": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"grain_cycle_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 60.0 },
	"grain_twinkle_period": { "type": TYPE_FLOAT, "min": 0.1, "max": 60.0 },
	"grain_twinkle_seconds": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
	"grain_speed_scale": { "type": TYPE_FLOAT, "min": 0.1, "max": 4.0 },
	"grain_fold_pixels": { "type": TYPE_INT, "min": 1.0, "max": 64.0 },
	"burst_wave_interval": { "type": TYPE_FLOAT, "min": 0.0, "max": 2.0 },
	"biome_share": { "type": TYPE_FLOAT, "min": 0.0, "max": 1.0 },
}

## Pickup radius round the player (px), never below the min, never above the max.
var magnet_radius: float = 72.0
var magnet_radius_min: float = 32.0
var magnet_radius_max: float = 192.0
## Pieces fly outward this long after a burst before the magnet can take them.
var bounce_seconds: float = 0.35
var bounce_speed_min: float = 70.0
var bounce_speed_max: float = 150.0
## Bounce slows by this factor per second.
var bounce_drag: float = 6.0
## Pull towards the player: acceleration and top speed (px/s).
var pull_accel: float = 2400.0
var pull_speed: float = 600.0
## A pulled piece is collected within this distance of the player.
var pickup_reach: float = 12.0
## Most item pieces on the ground at once; past it the oldest common piece
## folds into bit pixels worth its recycle value.
var ground_cap: int = 500
## Same-item stacks landing within this distance of a resting one merge.
var merge_radius: float = 16.0
## Bits are pixels, one per bit (BitGrains, Draft 23): most on the ground
## at once (past it the oldest folds into a neighbour, keeping its value).
var grain_cap: int = 1500
## Hues the prismatic wheel is split into, and their saturation (pastel, as
## prismatic items).
var grain_hues: int = 12
## Game pixels square each bit is drawn (1 or 2; nuggets are twice that).
var grain_size: int = 1
var grain_saturation: float = 0.55
## Each pixel cycles the prismatic wheel once every cycle_seconds, out of step
## with the others (0 = fixed hue).
var grain_cycle_seconds: float = 3.0
## Each pixel flashes white for twinkle_seconds once every twinkle_period
## (twinkle_seconds 0 = never).
var grain_twinkle_period: float = 6.0
var grain_twinkle_seconds: float = 0.1
## Pixels fly this much further than item pieces, so piles spread out.
var grain_speed_scale: float = 1.3
## Pixels an item makes when it folds into bits at the item cap.
var grain_fold_pixels: int = 8
## Seconds between the waves of a fountain burst (a table's burst_waves).
var burst_wave_interval: float = 0.2
## Share of a container's parts that come from its biome's family (BiomeParts).
var biome_share: float = 0.7


static func from_dict(data: Dictionary) -> LootRulesDef:
	var def := LootRulesDef.new()
	DataSchema.apply(def, data)
	return def


## The magnet radius after gear and buffs add `bonus`, clamped to the limits.
func magnet(bonus: float = 0.0) -> float:
	return clampf(magnet_radius + bonus, magnet_radius_min, magnet_radius_max)
