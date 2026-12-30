extends SceneTree
## Generates the burning alien skull on the horde's bar (art_horde_skull; status:
## placeholder in the manifest): a flat icon with a black edge. Eight frames of
## fire across; a row for each mood of each rank (HordeSkull). Deterministic.
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_horde_art.gd

const OUT := "res://assets/art/ui/horde_skull.png"
const CELL := HordeSkull.CELL
const FRAMES := HordeSkull.FRAMES
const BONE := Color("f1e8d2")
const HOLE := Color("100d11")
## Half the width at each height, from the middle of the head.
const HEAD: Array[Vector2] = [
	Vector2(-22, 7),
	Vector2(-20, 12),
	Vector2(-16, 17),
	Vector2(-10, 19),
	Vector2(-3, 18),
	Vector2(2, 15),
	Vector2(6, 10),
	Vector2(8, 8),
	Vector2(12, 8),
]
const JAW: Array[Vector2] = [Vector2(13, 8), Vector2(16, 7), Vector2(19, 4)]
const TONGUES: Array[float] = [0.75, 0.8, 0.95, 1.15, 0.95, 0.8, 0.75]
## Per rank, C to S.
const FIRE_HIGH: Array[float] = [7.0, 13.0, 20.0, 29.0]
const FIRE_WIDE: Array[float] = [4.0, 5.0, 6.0, 7.0]
const FIRE_SWAY: Array[float] = [1.0, 1.5, 2.5, 3.5]
const FIRE_ROUND: Array[float] = [2.0, 3.0, 4.0, 5.0]
const JAW_OPEN: Array[int] = [0, 0, 3, 7]
const HORNS: Array[int] = [0, 0, 8, 13]
const EYE_TILT: Array[float] = [0.42, 0.45, 0.58, 0.68]
const EYE_TALL: Array[float] = [1.1, 3.6, 5.0, 6.0]
const EYE_LID: Array[float] = [9.0, 9.0, 2.2, 2.6]

var _image: Image
var _cell := Vector2i.ZERO
var _rank: int = 0
var _mood: int = 0
## Two tones of fire (1 and 2) in the cell being drawn.
var _fire := PackedByteArray()
## The skull in the cell being drawn.
var _bone: Dictionary[Vector2i, Color] = { }


func _init() -> void:
	var moods: int = HordeSkull.Mood.size()
	var rows: int = ThreatMeter.RANKS.size() * moods
	_image = Image.create_empty(CELL * FRAMES, CELL * rows, false, Image.FORMAT_RGBA8)
	for row: int in rows:
		_rank = row / moods
		_mood = row % moods
		for frame: int in FRAMES:
			_cell = Vector2i(frame, row) * CELL
			_draw_cell(TAU * frame / FRAMES)
	var failed: int = _image.save_png(OUT)
	print("Wrote %s (%s)" % [OUT, error_string(failed)])
	quit(failed)


func _draw_cell(turn: float) -> void:
	_fire.resize(CELL * CELL)
	_fire.fill(0)
	_bone.clear()
	_ring_of_fire(turn)
	for tone: int in [1, 2]:
		_tongues(tone, turn)
	_paint_fire()
	_skull()
	_paint_skull()


func _dot(at: Vector2i, colour: Color) -> void:
	if Rect2i(0, 0, CELL, CELL).has_point(at):
		_image.set_pixelv(_cell + at, colour)


## Half the width of `shape` at height `y`, or -1 outside it.
func _half(shape: Array[Vector2], y: float) -> float:
	for k: int in range(1, shape.size()):
		if y <= shape[k].x:
			return remap(y, shape[k - 1].x, shape[k].x, shape[k - 1].y, shape[k].y)
	return -1.0


func _burn(at: Vector2i, tone: int) -> void:
	if Rect2i(0, 0, CELL, CELL).has_point(at):
		_fire[at.y * CELL + at.x] = tone


## The glow that hugs the head.
func _ring_of_fire(turn: float) -> void:
	for y: int in range(-23, 12):
		var grow: float = FIRE_ROUND[_rank] * minf(1.0, (12.0 - y) / 9.0)
		var wide: float = _half(HEAD, maxf(y, -22.0)) + grow + sin(y * 0.7 + turn * 2.0) * 0.7
		for x: int in range(-roundi(wide), roundi(wide) + 1):
			_burn(HordeSkull.HEAD + Vector2i(x, y), 1)


func _tongues(tone: int, turn: float) -> void:
	var high: float = FIRE_HIGH[_rank]
	if _mood == HordeSkull.Mood.HELD:
		high *= 0.55
	elif _mood == HordeSkull.Mood.FLARE:
		high = high * 1.2 + 2.0
	for k: int in TONGUES.size():
		var side: float = (k - 3) / 3.0
		var edge: bool = absf(side) > 0.9
		if tone == 2 and (edge or _rank == 0):
			continue
		var x: float = side * (19.0 if edge else 18.0)
		var tall: float = high * TONGUES[k] * (0.76 + 0.24 * sin(turn + k * 2.3))
		tall += 10.0 if edge else 9.0
		var sway: float = sin(turn + k * 1.7) * FIRE_SWAY[_rank]
		sway += signf(side) * 1.5 if edge else 0.0
		var foot: float = -4.0 if edge else _crown(x) + 8.0
		_tongue(Vector2(x, foot), tall, sway, tone)


## The top of the head at `x`.
func _crown(x: float) -> float:
	var y: float = -22.0
	while y < 4.0 and _half(HEAD, y) < absf(x):
		y += 1.0
	return y


func _tongue(foot: Vector2, tall: float, sway: float, tone: int) -> void:
	var share: float = 1.0 if tone == 1 else 0.6
	var reach: float = tall * share
	for j: int in ceili(reach):
		var taper: float = pow(1.0 - j / reach, 0.7) * minf(1.0, (j + 2) / 5.0)
		var wide: int = roundi(FIRE_WIDE[_rank] * (0.4 + 0.6 * share) * taper)
		var middle: float = foot.x + sway * pow(j / tall, 1.5)
		for i: int in range(-wide, wide + 1):
			_burn(HordeSkull.HEAD + Vector2i(roundi(middle + i), roundi(foot.y - j)), tone)


func _paint_fire() -> void:
	var tones: Array[Color] = [RaidPalette.RANKS[_rank], RaidPalette.RANK_TEXT[_rank]]
	for y: int in range(1, CELL - 1):
		for x: int in range(1, CELL - 1):
			var i: int = y * CELL + x
			if _fire[i] > 0:
				_dot(Vector2i(x, y), tones[_fire[i] - 1])
			elif _fire[i - 1] + _fire[i + 1] + _fire[i - CELL] + _fire[i + CELL] > 0:
				_dot(Vector2i(x, y), UiStyle.INK)


func _put(x: float, y: float, colour: Color) -> void:
	_bone[HordeSkull.HEAD + Vector2i(roundi(x), roundi(y))] = colour


func _rows(shape: Array[Vector2], from: int, to: int, drop: int) -> void:
	for y: int in range(from, to + 1):
		var wide: int = roundi(_half(shape, y))
		for x: int in range(-wide, wide + 1):
			_put(x, y + drop, BONE)


func _skull() -> void:
	var open: int = JAW_OPEN[_rank]
	if _mood == HordeSkull.Mood.FLARE and _rank > 0:
		open += 2
	_horns()
	if open > 0:
		var throat: Color = RaidPalette.RANK_DARK[_rank] if _rank == 3 else HOLE
		for y: int in range(12, 14 + open):
			for x: int in range(-7, 8):
				_put(x, y, throat)
	_rows(JAW, 13, 19, open)
	_rows(HEAD, -22, 12, 0)
	_teeth(open)
	for side: int in [-1, 1]:
		_put(side * 1.6, 5, HOLE)
		_put(side * 1.6, 4, HOLE)
		_eye(side)


func _horns() -> void:
	var long: int = HORNS[_rank]
	for i: int in long:
		for j: int in roundi((1.0 - float(i) / long) * 3.0) + 1:
			for side: int in [-1, 1]:
				_put(side * (13.0 + i * 0.45 + j), -13.0 - i + j * 0.6, BONE)
				_put(side * (13.0 + i * 0.45 + j), -12.0 - i + j * 0.6, BONE)


func _teeth(open: int) -> void:
	for x: int in [-5, -2, 2, 5]:
		for y: int in range(8, 13):
			_put(x, y, HOLE)
		if open > 0:
			for y: int in range(13, 16):
				_put(x, y + open, HOLE)
	if open == 0:
		for x: int in range(-8, 9):
			_put(x, 13, HOLE)


## A slanted almond, cut flat on top once it is angry, lit from inside.
func _eye(side: int) -> void:
	var tall: float = EYE_TALL[_rank]
	if _mood == HordeSkull.Mood.HELD:
		tall = minf(tall, 1.7)
	for y: int in range(-15, 8):
		for x: int in range(1, 19):
			var at: Vector2 = Vector2(x - 9, y + 3).rotated(EYE_TILT[_rank])
			if at.y < -EYE_LID[_rank] or Vector2(at.x / 7.8, at.y / tall).length() >= 1.0:
				continue
			var inner: float = Vector2(at.x / 5.9, at.y / maxf(0.1, tall - 1.7)).length()
			var lit: bool = _rank > 0 and inner < 1.0 and at.y > 1.2 - EYE_LID[_rank]
			_put(side * x, y, RaidPalette.RANK_TEXT[_rank] if lit else HOLE)


## The skull over the fire, with a two pixel black edge.
func _paint_skull() -> void:
	for at: Vector2i in _bone:
		for v: int in range(-2, 3):
			for u: int in range(-2, 3):
				if absi(u) + absi(v) < 3 and not _bone.has(at + Vector2i(u, v)):
					_dot(at + Vector2i(u, v), UiStyle.INK)
	for at: Vector2i in _bone:
		_dot(at, _bone[at])
