class_name Rarity
extends RefCounted
## Loot rarity tiers, lowest first (DESIGN §9, Draft 17). Colours are made
## in-house and keep at least MIN_HUE_GAP degrees of hue from every reserved
## RaidPalette colour (or are near-grey); a test enforces it. Gold is not a
## tier: it is the player's bullet colour. Prismatic shifts hue over time
## and is kept for unique components later.
## QUEST is not a rarity: it is the display tier of story quest items (owner,
## Draft 28), in the gold first planned for a legendary tier. It sits in the
## player-fire family on purpose (exempt from the hue gap): a quest item lies
## still with the tallest beam, so it reads apart from moving shots. It is
## never rolled (loot tables only know NAMES).

const NAMES: Array[String] = ["common", "uncommon", "rare", "epic", "prismatic"]
const COMMON := 0
const UNCOMMON := 1
const RARE := 2
const EPIC := 3
const PRISMATIC := 4
const QUEST := 5
const QUEST_COLOR := Color("ffd23f")
## Tiers from here up get a loot beam; its height grows with the tier.
const BEAM_FROM := RARE
const MIN_HUE_GAP := 25.0
## Below this saturation a colour reads as grey and cannot clash.
const GREY_SATURATION := 0.2
const COLORS: Array[Color] = [
	Color("c9c9c4"),
	Color("5ee05e"),
	Color("5a6bff"),
	Color("a66bff"),
	Color("ffffff"),
]
## Seconds for prismatic to cycle the hue wheel once.
const PRISMATIC_CYCLE := 3.0


## Tier index for a rarity name, or -1 if unknown.
static func index(rarity_name: String) -> int:
	return NAMES.find(rarity_name)


static func color(tier: int, time: float = 0.0) -> Color:
	if tier == QUEST:
		return QUEST_COLOR
	if tier == PRISMATIC:
		return Color.from_hsv(fposmod(time / PRISMATIC_CYCLE, 1.0), 0.55, 1.0)
	return COLORS[clampi(tier, 0, COLORS.size() - 1)]


static func has_beam(tier: int) -> bool:
	return tier >= BEAM_FROM
