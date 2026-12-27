class_name UiStyle
extends RefCounted
## The values of the UI design system (docs/ui-style.md, Draft 62): colours,
## type sizes, spacing and times. tools/gen_ui_theme.gd builds the theme from
## them. Rarity colours stay in Rarity, fight colours in RaidPalette.

## The company: actions, prices and big events.
const BRAND := Color("ffd60a")
const BRAND_HOVER := Color("fff07a")
const BRAND_LEDGE := Color("c79a00")
const INK := Color("14120f")
## Facts: tickets and receipts, and the main text on dark.
const PAPER := Color("f1e8d2")
const PAPER_MUTE := Color("4a453a")
const TAPE := Color("cdbd92")
const HULL := Color("1b1e21")
const PLATE := Color("262a2e")
const PLATE_HOVER := Color("3a4045")
## A plain button, a step up from the plate it may stand on.
const BUTTON := Color("343a3f")
const BUTTON_HOVER := Color("4a5258")
const WELL := Color("17191c")
const SEAM := Color("3d4449")
const SHADOW := Color("0c0d0f")
const MUTE := Color("a9a59b")
const BLOCKED := Color("2f3336")
const BLOCKED_TEXT := Color("8f8b82")
## A reason or a loss, as text. DANGER itself is too dark for small text.
const WARN_TEXT := Color("ff8f8f")
const DANGER := Color("e01e2b")
const QUEST := Color("35d6a9")
const BITS := Color("c9a7ff")
## A loss written on paper, where WARN_TEXT is too pale.
const PAPER_WARN := Color("a3121c")

## The altar only: stone, wax and dried blood.
const VAULT := Color("0f0d0e")
const STONE := Color("221e1d")
const STONE_EDGE := Color("4a413c")
const WAX := Color("b9a58f")
const BLOOD := Color("5a1218")
const BLOOD_TEXT := Color("e0897f")

## Department accents, by NPC id. The altar has none on purpose.
const DEPARTMENTS := {
	"chief_engineer_lee": Color("7fa3b5"),
	"mabel_brasswell": Color("b9804f"),
	"the_good_doctor": Color("e2a59b"),
	"bay_boss_gideon": Color("97a562"),
}

## Text: SMALL and LARGE are the pixel fonts' own sizes, so use no others.
const SMALL := 16
const LARGE := 27
const TITLE_S := 14
const TITLE_M := 20
const TITLE_L := 28
const TITLE_XL := 40
const NOTE := 16
const ALTAR := 43

const GAP_S := 4
const GAP_M := 8
const GAP_L := 16
const EDGE := 12
## How far a button stands out, and drops when pressed.
const LEDGE := 4

## Seconds. Menus never take longer than SLAP.
const TICK := 0.08
const SLAP := 0.12
const RECEIPT_LINE := 0.05
const CALLOUT := 0.9


## What the sign and tape over each department say (docs/ui-style.md §6).
const SIGNS := {
	"chief_engineer_lee": [1, "HARDWARE", "Lee. knock first."],
	"mabel_brasswell": [2, "HOME & GARDEN", "guns"],
	"the_good_doctor": [3, "MEAT COUNTER", "the Doctor is IN"],
	"bay_boss_gideon": [4, "TROLLEY RETURN", "mind the trolley"],
}


## The font of a theme type, for things drawn in the world, which have no theme
## of their own.
static func font(kind: StringName = &"Label") -> Font:
	return ThemeDB.get_project_theme().get_font(&"font", kind)


static func department(npc_id: String) -> Color:
	return DEPARTMENTS.get(npc_id, PLATE_HOVER)


## WCAG contrast ratio, 1 to 21.
static func contrast(a: Color, b: Color) -> float:
	var la: float = a.srgb_to_linear().get_luminance()
	var lb: float = b.srgb_to_linear().get_luminance()
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)
