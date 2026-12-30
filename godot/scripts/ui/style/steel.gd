class_name Steel
extends RefCounted
## The worn plate a screen's name stands on (Draft 89): four bands of steel, a lit
## top edge, scratches and rivets, always in the same places. It is quiet on
## purpose: yellow is for the main button and for what is picked.

const BANDS: Array[Color] = [UiStyle.STEEL, Color("565b63"), Color("50555d"), Color("494e56")]
const SHINE := Color("8a909a")
const RIVET := Color("2a2d33")
const SCRATCH_LIGHT := Color("666c75")
const SCRATCH_DARK := Color("444950")
## A scratch for this many square pixels of plate.
const SCRATCH_EVERY := 180.0
const RIVET_SIDE := 3.0


## Fills `box`, its left side leaning in at the top by `left` and its right side
## leaning in at the foot by `right`.
static func plate(on: CanvasItem, box: Rect2, left: float, right: float) -> void:
	for k: int in BANDS.size():
		var from: float = roundf(box.size.y * k / BANDS.size())
		var to: float = roundf(box.size.y * (k + 1) / BANDS.size())
		on.draw_colored_polygon(_strip(box, left, right, from, to), BANDS[k])
	_scratch(on, box, left, right)
	on.draw_colored_polygon(_strip(box, left, right, 0.0, 2.0), SHINE)
	var inset: float = maxf(left, right) + 5.0
	for x: float in [box.position.x + inset, box.end.x - inset - RIVET_SIDE]:
		for y: float in [box.position.y + 5.0, box.end.y - 5.0 - RIVET_SIDE]:
			on.draw_rect(Rect2(x, y, RIVET_SIDE, RIVET_SIDE), RIVET)


## The part of the leaning plate between two heights.
static func _strip(
	box: Rect2,
	left: float,
	right: float,
	from: float,
	to: float,
) -> PackedVector2Array:
	var a: float = from / box.size.y
	var b: float = to / box.size.y
	var top: float = box.position.y + from
	var foot: float = box.position.y + to
	return PackedVector2Array(
		[
			Vector2(box.position.x + left * (1.0 - a), top),
			Vector2(box.end.x - right * a, top),
			Vector2(box.end.x - right * b, foot),
			Vector2(box.position.x + left * (1.0 - b), foot),
		]
	)


static func _scratch(on: CanvasItem, box: Rect2, left: float, right: float) -> void:
	var room: float = box.size.x - left - right - 14.0
	for k: int in int(box.get_area() / SCRATCH_EVERY):
		var at := Vector2(fposmod(k * 61.8, room), fposmod(k * 17.3, box.size.y - 4.0) + 2.0)
		var long: float = 3.0 + k * 7 % 10
		var colour: Color = SCRATCH_LIGHT if k % 2 == 0 else SCRATCH_DARK
		on.draw_rect(
			Rect2((box.position + at).round() + Vector2(left, 0), Vector2(long, 1)),
			colour,
		)
