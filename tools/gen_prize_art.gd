extends SceneTree
## Generates the prizes a hulk holds (Draft 68; status: placeholder in the
## manifest). prizes.png: 64x64 frames, a row each for the reactor core (lit,
## brighter, gone), the specimen vault (shut, shut with the bubbles moved,
## open; each cell is a 16 px strip) and the Heart (slack, tight, dead, and
## the flesh over a way out in the top-left 32x32). heart.png: the Heart as a
## creature, three variants, laid out like nest.png. Made in-house because
## they must be known at a glance. Deterministic. Run from the project root:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_prize_art.gd

const PRIZES := "res://assets/art/raid/prizes.png"
const HEART := "res://assets/art/raid/heart.png"
const SIZE := 64
const INK := Color("14120f")
const STEEL := Color("4a5058")
const STEEL_LIGHT := Color("7d868f")
const STEEL_DARK := Color("2a2e33")
const HAZARD := Color("ffd60a")
const CORE := Color("ff8a1f")
const CORE_HOT := Color("fff0b0")
const GLASS := Color("7fd4c8")
const GLASS_DARK := Color("1f4a48")
const GLASS_LIGHT := Color("d8fff6")
const THING := Color("2c1d2e")
const MEAT := Color("a81f33")
const MEAT_LIGHT := Color("e2505a")
const MEAT_DARK := Color("4e0c1a")
const FAT := Color("e8c09a")

var _sheet: Image


func _initialize() -> void:
	_sheet = Image.create(SIZE * 4, SIZE * 3, false, Image.FORMAT_RGBA8)
	for k: int in 3:
		_core(Vector2i(k * SIZE, 0), k)
		_vault(Vector2i(k * SIZE, SIZE), k)
	_heart(_sheet, Vector2i(0, SIZE * 2), 0.0, 0)
	_heart(_sheet, Vector2i(SIZE, SIZE * 2), 1.0, 0)
	_dead_heart(Vector2i(SIZE * 2, SIZE * 2))
	_gate(Vector2i(SIZE * 3, SIZE * 2))
	var creature: Image = Image.create(SIZE * 3, SIZE, false, Image.FORMAT_RGBA8)
	for k: int in 3:
		_heart(creature, Vector2i(k * SIZE, 0), 0.6, k)
	var error: Error = _sheet.save_png(ProjectSettings.globalize_path(PRIZES))
	if error == OK:
		error = creature.save_png(ProjectSettings.globalize_path(HEART))
	print("Wrote %s and %s (%s)" % [PRIZES, HEART, error_string(error)])
	quit(0 if error == OK else 1)


func _box(at: Vector2i, x: int, y: int, w: int, h: int, colour: Color) -> void:
	_sheet.fill_rect(Rect2i(at + Vector2i(x, y), Vector2i(w, h)), colour)


## A shaded ball: dark rim, light from the top left.
func _ball(
	image: Image,
	at: Vector2i,
	middle: Vector2,
	radius: Vector2,
	colours: Array[Color],
) -> void:
	for y: int in SIZE:
		for x: int in SIZE:
			var off: Vector2 = (Vector2(x, y) - middle) / radius
			var d: float = off.length()
			if d > 1.0:
				continue
			var light: float = (off + Vector2(0.35, 0.4)).length()
			var colour: Color = colours[1]
			if d > 1.0 - 1.6 / minf(radius.x, radius.y):
				colour = colours[0]
			elif light < 0.45:
				colour = colours[2]
			image.set_pixelv(at + Vector2i(x, y), colour)


## A reactor seen from the front: a caged column of light on a hazard base.
func _core(at: Vector2i, state: int) -> void:
	_box(at, 8, 46, 48, 16, INK)
	_box(at, 9, 47, 46, 14, STEEL_DARK)
	_box(at, 9, 47, 46, 3, STEEL_LIGHT)
	for x: int in range(10, 54):
		for y: int in range(52, 58):
			var stripe: bool = posmod(x + y, 10) < 5
			_sheet.set_pixelv(at + Vector2i(x, y), HAZARD if stripe else INK)
	_box(at, 14, 2, 36, 8, INK)
	_box(at, 15, 3, 34, 6, STEEL)
	_box(at, 15, 3, 34, 2, STEEL_LIGHT)
	if state < 2:
		_column(at, state)
	else:
		_box(at, 22, 40, 20, 6, INK)
		_box(at, 24, 41, 16, 3, STEEL_DARK)
		for k: int in 3:
			_box(at, 26 + k * 6, 10, 1, 5 + k * 3, INK)
	for x: int in [15, 45]:
		_box(at, x, 9, 4, 38, INK)
		_box(at, x + 1, 9, 2, 38, STEEL_LIGHT if x == 15 else STEEL)
	for y: int in [18, 34]:
		_box(at, 15, y, 34, 3, INK)
		_box(at, 16, y + 1, 32, 1, STEEL)


func _column(at: Vector2i, state: int) -> void:
	for y: int in range(10, 46):
		for x: int in range(21, 43):
			var off: float = absf(x - 31.5) / 11.0
			var wave: float = 0.12 * sin(y * 0.7 + state * 2.4)
			var heat: float = 1.0 - off + wave + state * 0.15
			var colour: Color = CORE_HOT if heat > 0.62 else CORE
			if heat < 0.28:
				colour = Color("9c3a08")
			_sheet.set_pixelv(at + Vector2i(x, y), INK if off > 0.92 else colour)


## Four glass tubes in one steel frame; each 16 px strip can be shown open.
func _vault(at: Vector2i, state: int) -> void:
	_box(at, 0, 2, 64, 60, INK)
	_box(at, 0, 3, 64, 58, STEEL_DARK)
	_box(at, 0, 3, 64, 6, STEEL)
	_box(at, 0, 3, 64, 2, STEEL_LIGHT)
	_box(at, 0, 52, 64, 9, STEEL)
	for k: int in 4:
		var x: int = k * 16
		_box(at, x + 2, 9, 12, 43, INK)
		if state == 2:
			_box(at, x + 3, 40, 10, 11, GLASS_DARK)
			_box(at, x + 3, 48, 10, 3, GLASS)
			for shard: int in 3:
				_box(at, x + 3 + shard * 4, 44 - shard % 2 * 4, 2, 6, GLASS_LIGHT)
			_box(at, x + 6, 55, 4, 3, Color("e01e2b"))
			continue
		_box(at, x + 3, 10, 10, 41, GLASS_DARK)
		_box(at, x + 3, 10, 10, 41, GLASS.lerp(GLASS_DARK, 0.45))
		_specimen(at + Vector2i(x, 0), k)
		_box(at, x + 4, 11, 1, 36, GLASS_LIGHT)
		for b: int in 3:
			var up: int = posmod(13 + b * 13 - state * 5 + k * 7, 36)
			_box(at, x + 10 - b, 11 + up, 1, 2, GLASS_LIGHT)
		_box(at, x + 6, 55, 4, 3, GLASS)


## What floats in tube `k`: a curled body, bigger from left to right.
func _specimen(at: Vector2i, k: int) -> void:
	var tall: int = 12 + k * 5
	var top: int = 44 - tall
	_box(at, 6, top, 5, tall, THING)
	_box(at, 5, top + 3, 7, maxi(tall - 8, 3), THING)
	_box(at, 7, top + 2, 1, 1, Color("ffb0b8"))
	_box(at, 9, top + 2, 1, 1, Color("ffb0b8"))
	for leg: int in 2:
		_box(at, 5 + leg * 5, top + tall - 4, 2, 5, THING)


## Two lobes and their pipes; `tight` 0-1 is how far into the beat it is.
func _heart(image: Image, at: Vector2i, tight: float, variant: int) -> void:
	var meat: Array[Color] = [MEAT_DARK, MEAT, MEAT_LIGHT]
	var pipe: Array[Color] = [MEAT_DARK, Color("7a2440"), Color("b8486a")]
	var give: float = 1.0 - tight * 0.08
	for k: int in 3:
		var side: float = [-13.0, 2.0, 15.0][(k + variant) % 3]
		_ball(image, at, Vector2(31.5 + side, 12.0 + k * 2.0), Vector2(6, 10), pipe)
	_ball(image, at, Vector2(23.0, 33.0), Vector2(19, 21) * give, meat)
	_ball(image, at, Vector2(41.0, 32.0), Vector2(18, 19) * give, meat)
	_ball(image, at, Vector2(32.0, 41.0), Vector2(17, 19) * give, meat)
	for k: int in 26:
		var a := Vector2(31 + sin(k * 0.42 + variant) * 6.0, 18 + k * 1.4)
		var b := Vector2(14 + k * 1.4, 34 + sin(k * 0.5 + variant * 2.0) * 5.0)
		for dot: Vector2 in [a, b]:
			var cell: Vector2i = at + Vector2i(dot)
			if image.get_pixelv(cell).a > 0.0:
				image.set_pixelv(cell, MEAT_DARK if k % 3 > 0 else FAT)
	for spot: Vector2 in [Vector2(18, 24), Vector2(47, 40), Vector2(29, 50)]:
		image.fill_rect(Rect2i(at + Vector2i(spot), Vector2i(3, 2)), FAT)


func _dead_heart(at: Vector2i) -> void:
	var dead: Array[Color] = [Color("1c070c"), Color("4a1420"), Color("6b2430")]
	_ball(_sheet, at, Vector2(31.5, 48.0), Vector2(27, 11), dead)
	_ball(_sheet, at, Vector2(25.0, 43.0), Vector2(15, 9), dead)
	_ball(_sheet, at, Vector2(40.0, 47.0), Vector2(13, 8), dead)


## Flesh grown over a way out: 32x32 of taut strands.
func _gate(at: Vector2i) -> void:
	for y: int in 32:
		for x: int in 32:
			var strand: float = sin(x * 0.55 + sin(y * 0.3) * 1.6) + 0.5 * sin(y * 0.8 + x * 0.2)
			var colour: Color = MEAT_DARK if strand < -0.3 else MEAT
			if strand > 0.95:
				colour = MEAT_LIGHT
			_sheet.set_pixelv(at + Vector2i(x, y), colour)
