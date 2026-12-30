class_name RaidPalette
extends RefCounted
## Reserved gameplay colours (art bible §2). Warm is the player's fire,
## magenta hurts you, dark red with a black border is a kill, bright red
## at the screen edge means leave now. Code that draws
## these reads them from here so they cannot drift apart.

const PLAYER_FIRE := Color("ffcc33")
const PLAYER_FIRE_REVOLVER := Color("ff8a1e")
const ENEMY_FIRE := Color("ff3df2")
const ENEMY_FIRE_CORE := Color("ffffff")
## Fresh blood in flight: deep red core, near-black border. Kept clearly
## darker than the angered vignette's red; the border makes it read on
## light floors and on the red Flesh biome.
const BLOOD_CORE := Color("a8121e")
const BLOOD_RIM := Color("1c0305")
## Settled blood on floors and walls (darker than fresh, same family).
const BLOOD_STAINS: Array[Color] = [Color("6e0b14"), Color("84101a"), Color("99141f")]
## The bloater's milk (Draft 80): in flight, and settled.
const MILK_CORE := Color("b0c044")
const MILK_STAINS: Array[Color] = [Color("7c8f2c"), Color("b0c044")]
## Every colour a stain can have, in the order of GoreSim.stain_shades.
const STAINS: Array[Color] = [
	BLOOD_STAINS[0],
	BLOOD_STAINS[1],
	BLOOD_STAINS[2],
	MILK_STAINS[0],
	MILK_STAINS[1],
]
const VIGNETTE := Color("e01e2b")
## Damage feedback (Draft 29): the full-screen hit flash and the health bar
## fill; the lost chunk lingers in HEALTH_LAG.
const HURT_FLASH := Color("ff2020")
## The stim pulse (Draft 29): blue, so healing never reads as being hit.
const STIM_FLASH := Color("3aa0ff")
const HEALTH := Color("d83a3a")
const HEALTH_LAG := Color("ffffff")
## The horde's fire at ranks C, B, A and S, cool to hot (Draft 98): the bar and the
## flames, the words beside them, the darkest and the brightest of each.
const RANKS: Array[Color] = [Color("3f86d8"), Color("3fb861"), Color("f0701a"), Color("ee2230")]
const RANK_TEXT: Array[Color] = [Color("9fd4ff"), Color("a4ee8e"), Color("ffb648"), Color("ff6a3a")]
const RANK_DARK: Array[Color] = [Color("23488c"), Color("1c6b3c"), Color("a03410"), Color("9a0a1c")]
const RANK_LIGHT: Array[Color] = [
	Color("eaf8ff"),
	Color("f2ffe0"),
	Color("fff0b8"),
	Color("ffe9b0"),
]
## Where the next wave comes from; between blinks it is dark, never gone.
const WAVE := Color("ff3b30")
const WAVE_DARK := Color("8f2622")
## Amber: the howler's scream.
const WARNING := Color("ffb04a")
const OXYGEN := Color("7fe0ff")
## Cream, not teal: teal is only ever a quest (Draft 63).
const BULKHEAD := UiStyle.PAPER


## Shortest distance round the hue wheel between two colours, in degrees.
static func hue_distance(a: Color, b: Color) -> float:
	var d: float = absf(a.h - b.h) * 360.0
	return minf(d, 360.0 - d)
