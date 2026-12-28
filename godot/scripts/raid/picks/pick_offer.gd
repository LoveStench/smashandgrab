class_name PickOffer
extends RefCounted
## Power-ups lying on the floor to choose from (Draft 68): step on one, the
## others go. They wait until you do, or until the next pick replaces them.
## No pause and no menu. Pure.

## How far from the player they may land, nearest first.
const RINGS: Array[float] = [92.0, 124.0, 156.0, 64.0]
const ANGLES := 16
## Two tokens with their words need this much room: side by side, or one over
## the other.
const APART := Vector2(150.0, 66.0)

var positions := PackedVector2Array()
var picks: Array[PickDef] = []
var age: float = 0.0

var _rules: PickRules


func _init(rules: PickRules) -> void:
	_rules = rules


func is_open() -> bool:
	return not picks.is_empty()


## Lays `offered` out round `centre`, on open floor in sight of it.
func lay(offered: Array[PickDef], centre: Vector2, grid: RoomGrid) -> void:
	clear()
	for pick: PickDef in offered:
		positions.append(_place(centre, grid))
		picks.append(pick)


## Returns the one the player stepped on, or null. The rest are gone then.
func step(delta: float, player: Vector2) -> PickDef:
	if not is_open():
		return null
	age += delta
	if age < _rules.grace_seconds:
		return null
	for k: int in picks.size():
		if positions[k].distance_to(player) <= _rules.take_radius:
			var taken: PickDef = picks[k]
			clear()
			return taken
	return null


func clear() -> void:
	positions.clear()
	picks.clear()
	age = 0.0


## The first spot that is clear of the others; where there is none, the one
## furthest from them.
func _place(centre: Vector2, grid: RoomGrid) -> Vector2:
	var best: Vector2 = centre
	var best_gap: float = -1.0
	for ring: float in RINGS:
		for k: int in ANGLES:
			# Left, right, then between them: a row reads best.
			var turn: float = PI * (k % 2) + TAU * (k / 2) / ANGLES
			var at: Vector2 = centre + Vector2.from_angle(turn) * ring
			if not grid.is_clear(RoomGrid.world_to_cell(at)) or not grid.line_clear(centre, at):
				continue
			var gap: float = _gap(at)
			if gap >= 1.0:
				return at
			if gap > best_gap:
				best = at
				best_gap = gap
	return best


## 1 or more: far enough from every token already down.
func _gap(at: Vector2) -> float:
	var least: float = INF
	for other: Vector2 in positions:
		var off: Vector2 = (at - other).abs() / APART
		least = minf(least, maxf(off.x, off.y))
	return least
