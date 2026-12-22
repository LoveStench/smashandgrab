class_name GunFx
extends RefCounted
## Short-lived pictures of what guns just did (Draft 53): lines, rings and
## arcs, drawn by GunView. Capped, so a busy fight drops the oldest.

enum Kind {
	LINE,
	RING,
	ARC,
}

const MAX := 96

var kinds := PackedByteArray()
## A line's points, or one point for a ring or an arc.
var points: Array[PackedVector2Array] = []
var sizes := PackedFloat32Array() ## Line width, ring or arc radius.
## Arcs only: the way they face and half their width (radians).
var angles := PackedFloat32Array()
var halves := PackedFloat32Array()
var colours := PackedColorArray()
var ages := PackedFloat32Array()
var lives := PackedFloat32Array()


func count() -> int:
	return kinds.size()


func line(path: PackedVector2Array, width: float, colour: Color, life: float) -> void:
	_add(Kind.LINE, path, width, 0.0, 0.0, colour, life)


func ring(at: Vector2, radius: float, colour: Color, life: float = 0.28) -> void:
	_add(Kind.RING, PackedVector2Array([at]), radius, 0.0, 0.0, colour, life)


func arc(at: Vector2, radius: float, facing: float, half: float, colour: Color) -> void:
	_add(Kind.ARC, PackedVector2Array([at]), radius, facing, half, colour, 0.2)


func step(delta: float) -> void:
	for k: int in range(count() - 1, -1, -1):
		ages[k] += delta
		if ages[k] >= lives[k]:
			_remove(k)


func clear() -> void:
	while count() > 0:
		_remove(count() - 1)


func _add(
	kind: Kind,
	path: PackedVector2Array,
	size: float,
	angle: float,
	half: float,
	colour: Color,
	life: float,
) -> void:
	if count() >= MAX:
		_remove(0)
	kinds.append(kind)
	points.append(path)
	sizes.append(size)
	angles.append(angle)
	halves.append(half)
	colours.append(colour)
	ages.append(0.0)
	lives.append(life)


func _remove(k: int) -> void:
	kinds.remove_at(k)
	points.remove_at(k)
	sizes.remove_at(k)
	angles.remove_at(k)
	halves.remove_at(k)
	colours.remove_at(k)
	ages.remove_at(k)
	lives.remove_at(k)
