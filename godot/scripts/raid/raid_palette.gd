class_name RaidPalette
extends RefCounted
## Reserved gameplay colours (art bible §2). Warm is the player's fire,
## magenta hurts you, teal is a kill, red means leave now. Code that draws
## these reads them from here so they cannot drift apart.

const PLAYER_FIRE := Color("ffcc33")
const PLAYER_FIRE_REVOLVER := Color("ff8a1e")
const ENEMY_FIRE := Color("ff3df2")
const ENEMY_FIRE_CORE := Color("ffffff")
## Fresh blood in flight: bright teal core, near-black rim.
const BLOOD_CORE := Color("1fd6a6")
const BLOOD_RIM := Color("082a24")
## Settled blood on floors and walls (darker than fresh, same family).
const BLOOD_STAINS: Array[Color] = [Color("0f7a60"), Color("138f71"), Color("1aa886")]
const VIGNETTE := Color("e01e2b")
const THREAT_WARNING := Color("ffb04a")
const OXYGEN := Color("7fe0ff")
const BULKHEAD := Color("35d6a9")


## Shortest distance round the hue wheel between two colours, in degrees.
static func hue_distance(a: Color, b: Color) -> float:
	var d: float = absf(a.h - b.h) * 360.0
	return minf(d, 360.0 - d)
