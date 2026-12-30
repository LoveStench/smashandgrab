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
## The face alone, for a small box.
const FACE := Vector2(118, 112)
const FACE_AT := Vector2(53, 18)
const UMBRA_FACE_AT := Vector2(53, 62)


static func portrait(npc: String) -> Rect2:
	return Rect2(Vector2(PORTRAIT.x * maxi(ORDER.find(npc), 0), 0), PORTRAIT)


static func face(npc: String) -> Rect2:
	var from: Vector2 = UMBRA_FACE_AT if npc == RitualDef.KEEPER else FACE_AT
	return Rect2(portrait(npc).position + from, FACE)


## The shade of `npc` in mess_who.png, 0 to 1.
static func shade(npc: String) -> float:
	return (ORDER.find(npc) + 1) * 40.0 / 255.0


## Umbra speaks from the dark; everyone else from paper.
static func paper(npc: String) -> Color:
	return UiStyle.VAULT if npc == RitualDef.KEEPER else UiStyle.PAPER


static func ink(npc: String) -> Color:
	return UiStyle.PAPER if npc == RitualDef.KEEPER else UiStyle.INK
