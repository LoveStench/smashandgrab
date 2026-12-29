class_name SpacePicture
extends RefCounted
## What the hulks hang in (DESIGN §2), for the cannon and the launch: the sky,
## and the rift they come through with torn-off hull drifting out of it.

const SKY := preload("res://assets/art/entry/sky.png")
const RIFT := preload("res://assets/art/entry/rift.png")
const CHUNKS := preload("res://assets/art/entry/chunks.png")
const SCREEN := Vector2(960, 540)
const RIFT_SIZE := Vector2(384, 544)
const RIFT_FRAMES := 6
const RIFT_FPS := 9.0
const CHUNK := 64.0
const CHUNK_KINDS := 6
## Where the rift stands with the aim in the middle, and how far it moves with
## the aim: far behind the hulks, so it stays in view from all of them.
const RIFT_AT := Vector2(-70, 0)
const RIFT_DRIFT := 0.2
const SKY_DRIFT := 0.18
const SKY_FROM := Vector2(200, 60)
const WRECKAGE := 14


## `box` is the part of the screen to fill.
static func draw_sky(canvas: CanvasItem, aim: Vector2, box := Rect2(Vector2.ZERO, SCREEN)) -> void:
	var size: Vector2 = SKY.get_size()
	var first: Vector2 = -(aim * SKY_DRIFT + SKY_FROM).posmodv(size).round()
	var x: float = first.x
	while x < SCREEN.x:
		var y: float = first.y
		while y < SCREEN.y:
			var part: Rect2 = Rect2(Vector2(x, y), size).intersection(box)
			if part.has_area():
				var from := Rect2(part.position - Vector2(x, y), part.size)
				canvas.draw_texture_rect_region(SKY, part, from)
			y += size.y
		x += size.x


## Where the rift is from the middle of the view when the cannon aims at `aim`.
static func rift_from(aim: Vector2) -> Vector2:
	return RIFT_AT - aim * RIFT_DRIFT


static func rift_frame(time: float) -> int:
	return int(time * RIFT_FPS) % RIFT_FRAMES


## Leaves the canvas on `base`, which must be the transform already set.
static func draw_rift(
	canvas: CanvasItem,
	at: Vector2,
	size_scale: float,
	time: float,
	base := Transform2D.IDENTITY,
) -> void:
	var size: Vector2 = RIFT_SIZE * size_scale
	var from := Rect2(Vector2(rift_frame(time) * RIFT_SIZE.x, 0.0), RIFT_SIZE)
	canvas.draw_texture_rect_region(RIFT, Rect2((at - size * 0.5).round(), size.round()), from)
	for i: int in WRECKAGE:
		var life: float = fposmod(time * 0.035 * (1.0 + i % 3 * 0.4) + i / float(WRECKAGE), 1.0)
		var reach: float = 20.0 + life * 250.0
		var way := Vector2(cos(i * 2.4), sin(i * 2.4) * 0.8)
		var side: float = (10.0 + i % 4 * 7.0) * (0.5 + life) * size_scale
		var light: float = clampf(life * 6.0, 0.0, 1.0) * clampf((1.0 - life) * 5.0, 0.0, 1.0)
		var turn: float = i + time * (0.2 + i % 3 * 0.15)
		draw_chunk(canvas, i, at + way * reach * size_scale, side, turn, light, base)
	canvas.draw_set_transform_matrix(base)


## One piece of torn hull, `side` px across. Leaves its own transform set.
static func draw_chunk(
	canvas: CanvasItem,
	kind: int,
	at: Vector2,
	side: float,
	turn: float,
	light: float,
	base := Transform2D.IDENTITY,
) -> void:
	canvas.draw_set_transform_matrix(base * Transform2D(turn, at.round()))
	canvas.draw_texture_rect_region(
		CHUNKS,
		Rect2(-side * 0.5, -side * 0.5, side, side),
		Rect2(kind % CHUNK_KINDS * CHUNK, 0.0, CHUNK, CHUNK),
		Color(1.0, 1.0, 1.0, light),
	)
