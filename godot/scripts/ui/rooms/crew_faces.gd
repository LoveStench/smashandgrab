class_name CrewFaces
extends RefCounted
## The five crew as pictures (Draft 94): the close-ups, and where each one sits in
## the mess hall. From tools/blender/crew.py, so the boxes go with those renders.

const PORTRAITS: Texture2D = preload("res://assets/art/ui/portraits.png")
const PORTRAIT := Vector2(224, 256)
## The order of the close-ups in the sheet, and of the shades in mess_who.png.
const ORDER: Array[String] = [
	"bay_boss_gideon",
	"mother_umbra",
	"chief_engineer_lee",
	"mabel_brasswell",
	"the_good_doctor",
]
const SEATS: Dictionary[String, Rect2] = {
	"bay_boss_gideon": Rect2(501, 195, 52, 60),
	"mother_umbra": Rect2(767, 193, 53, 103),
	"chief_engineer_lee": Rect2(201, 188, 52, 102),
	"mabel_brasswell": Rect2(92, 284, 56, 82),
	"the_good_doctor": Rect2(793, 301, 55, 76),
}
## The part of mess.png that holds each one and the light on them; the rest of the
## room is the same in mess_empty.png.
const PLACES: Dictionary[String, Rect2] = {
	"bay_boss_gideon": Rect2(482, 192, 98, 84),
	"mother_umbra": Rect2(704, 176, 226, 122),
	"chief_engineer_lee": Rect2(198, 184, 74, 88),
	"mabel_brasswell": Rect2(88, 252, 88, 120),
	"the_good_doctor": Rect2(788, 298, 64, 90),
}
## For a small box: the whole head, cut under the chin (or the beard) at this row
## of the portrait. What does not fit in the box stands out over its top.
const CHINS: Dictionary[String, float] = {
	"bay_boss_gideon": 168.0,
	"mother_umbra": 168.0,
	"chief_engineer_lee": 196.0,
	"mabel_brasswell": 174.0,
	"the_good_doctor": 162.0,
}
## The part of the portrait's width that is inside the box; horns above it are not cut.
const HEAD_X := 42.0
const HEAD_WIDE := 138.0


static func portrait(npc: String) -> Rect2:
	return Rect2(Vector2(PORTRAIT.x * maxi(ORDER.find(npc), 0), 0), PORTRAIT)


## The part of the head that stands inside a box `tall` high.
static func head_inside(npc: String, tall: float) -> Rect2:
	var top: float = _chin(npc) - tall
	return Rect2(portrait(npc).position + Vector2(HEAD_X, top), Vector2(HEAD_WIDE, tall))


## The rest of it, over the box: the full width, so nothing is cut at the sides.
static func head_above(npc: String, tall: float) -> Rect2:
	return Rect2(portrait(npc).position, Vector2(PORTRAIT.x, _chin(npc) - tall))


static func _chin(npc: String) -> float:
	return CHINS.get(npc, 168.0)


## The shade of `npc` in mess_who.png, 0 to 1.
static func shade(npc: String) -> float:
	return (ORDER.find(npc) + 1) * 40.0 / 255.0


## Umbra speaks from the dark; everyone else from paper.
static func paper(npc: String) -> Color:
	return UiStyle.VAULT if npc == RitualDef.KEEPER else UiStyle.PAPER


static func ink(npc: String) -> Color:
	return UiStyle.PAPER if npc == RitualDef.KEEPER else UiStyle.INK
