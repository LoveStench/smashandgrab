class_name CannonBarrel
extends RefCounted
## The inside of the launch cannon (art bible art_cannon_barrel): you look out
## through it. Its lamps light from the bottom up both sides as the shot
## charges, so the ticket on the right never hides how far it is.

const SHEET := preload("res://assets/art/entry/barrel.png")
const SIZE := Vector2(960, 540)
## The same picture with every lamp lit, further down the sheet.
const LIT_Y := 544.0
const STEPS := 72


## The part of the screen that is lit, round its middle: from straight down up
## both sides, meeting at the top at a `share` of 1.
static func wedge(share: float) -> PackedVector2Array:
	var reach: float = clampf(share, 0.0, 1.0) * PI
	var half: Vector2 = SIZE * 0.5
	var angles: Array[float] = [PI - reach, PI + reach]
	for corner: Vector2 in [half, Vector2(half.x, -half.y), -half, Vector2(-half.x, half.y)]:
		angles.append(fposmod(corner.angle() + PI * 0.5, TAU))
	for k: int in STEPS:
		angles.append(k * TAU / STEPS)
	angles.sort()
	var points := PackedVector2Array([Vector2.ZERO])
	var last: float = -1.0
	for angle: float in angles:
		if absf(angle - PI) <= reach + 0.0001 and angle - last > 0.0001:
			points.append(_edge(angle))
			last = angle
	return points


static func draw(canvas: CanvasItem, at: Vector2, size_scale: float, charge: float) -> void:
	canvas.draw_set_transform(at, 0.0, Vector2(size_scale, size_scale))
	var place := Rect2(-SIZE * 0.5, SIZE)
	if charge >= 1.0:
		canvas.draw_texture_rect_region(SHEET, place, Rect2(Vector2(0.0, LIT_Y), SIZE))
	else:
		canvas.draw_texture_rect_region(SHEET, place, Rect2(Vector2.ZERO, SIZE))
	if charge > 0.0 and charge < 1.0:
		var points: PackedVector2Array = wedge(charge)
		var uvs := PackedVector2Array()
		for point: Vector2 in points:
			uvs.append((point + SIZE * 0.5 + Vector2(0.0, LIT_Y)) / SHEET.get_size())
		canvas.draw_colored_polygon(points, Color.WHITE, uvs, SHEET)
	canvas.draw_set_transform(Vector2.ZERO)


## Where a line from the middle, `angle` clockwise from straight up, leaves
## the screen.
static func _edge(angle: float) -> Vector2:
	var way := Vector2.from_angle(angle - PI * 0.5)
	var half: Vector2 = SIZE * 0.5
	var across: float = half.x / maxf(absf(way.x), 0.0001)
	var down: float = half.y / maxf(absf(way.y), 0.0001)
	return way * minf(across, down)
