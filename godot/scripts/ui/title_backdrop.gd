class_name TitleBackdrop
extends Control
## Behind the title (Drafts 89 and 90): the altar room. The ritual's ring is a hole
## in the picture with a hulk hanging in the dark behind it. The only rift is in the
## O of the name, which is a hole too. The room, the hulk and the name are made in
## tools/blender/frontend.py; the name is typed there, so a new one is one line.

const ROOM: Texture2D = preload("res://assets/art/ui/title.png")
const HULK: Texture2D = preload("res://assets/art/ui/title_hulk.png")
const HULKS: Texture2D = preload("res://assets/art/ui/hulks_small.png")
const LOGO: Texture2D = preload("res://assets/art/ui/logo.png")
## One small picture of a hulk on HULKS. Not on the title since Draft 90.
const HULK_SIZE := Vector2(128, 64)
## As LOGO_AT and RIFT_O in frontend.py.
const LOGO_AT := Vector2(464, 0)
const O_AT := Vector2(530, 57)
## The square of rift behind the O: small enough that the ring hides its corners.
const O_BOX := 68.0
## The part of a rift frame it shows.
const O_RIFT := Rect2(80, 88, 204, 204)
## Brighter than in the sky: it is the only violet on the screen.
const O_LIGHT := Color(1.6, 1.35, 2.0)
## The middle of the ring, where you fly in.
const RING := Vector2(224, 250)
const RING_BOX := Rect2(44, 70, 360, 360)
const HULK_AT := Vector2(34, 22)
## How far the hulk drifts, and how fast.
const DRIFT := Vector2(12, 5)
const DRIFT_SPEED := Vector2(0.13, 0.31)
## The flames in the picture.
const CANDLES: Array[Vector2] = [
	Vector2(22, 64),
	Vector2(411, 64),
	Vector2(6, 473),
	Vector2(22, 491),
	Vector2(38, 459),
	Vector2(55, 499),
	Vector2(370, 505),
	Vector2(382, 494),
	Vector2(399, 467),
	Vector2(415, 485),
]
const CANDLE_LIGHT := Color("ffae2a")
## How much bigger everything is when you are at the ring.
const PUSH := 3.4

var time: float = 0.0
## How far you have flown in, 0 to 1.
var push: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if is_visible_in_tree():
		time += delta
		queue_redraw()


func _draw() -> void:
	var view: Transform2D = view_at(push)
	draw_set_transform_matrix(view)
	SpacePicture.draw_sky(self, Vector2(time * 12.0, 0.0), RING_BOX)
	draw_texture(HULK, hulk_at(time))
	draw_texture(ROOM, Vector2.ZERO)
	for at: Vector2 in CANDLES:
		flicker(self, at, time)
	draw_texture_rect_region(SpacePicture.RIFT, o_box(), o_region(time), O_LIGHT)
	draw_texture(LOGO, LOGO_AT)


## Where the rift shows behind the O.
static func o_box() -> Rect2:
	return Rect2(O_AT - Vector2.ONE * O_BOX * 0.5, Vector2.ONE * O_BOX)


static func o_region(now: float) -> Rect2:
	var from := Vector2(SpacePicture.rift_frame(now) * SpacePicture.RIFT_SIZE.x, 0.0)
	return Rect2(O_RIFT.position + from, O_RIFT.size)


static func hulk_at(now: float) -> Vector2:
	var way := Vector2(sin(now * DRIFT_SPEED.x), sin(now * DRIFT_SPEED.y))
	return (HULK_AT + way * DRIFT).round()


## The light round a candle's flame, never quite still.
static func flicker(canvas: CanvasItem, flame: Vector2, now: float) -> void:
	var beat: float = sin(now * 9.0 + flame.x) * sin(now * 5.3 + flame.y)
	var light := Color(CANDLE_LIGHT, 0.1 + 0.05 * (1.0 + beat))
	canvas.draw_rect(Rect2(flame - Vector2(9, 12), Vector2(18, 20)), light)
	canvas.draw_rect(Rect2(flame - Vector2(5, 8), Vector2(10, 12)), light)


## The view after flying `share` of the way into the ring.
static func view_at(share: float) -> Transform2D:
	var zoom: float = 1.0 + share * share * (PUSH - 1.0)
	var to: Vector2 = RING.lerp(SpacePicture.SCREEN * 0.5, share * share)
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, to - RING * zoom)


static func hulk_region(frame: int) -> Rect2:
	return Rect2(Vector2(HULK_SIZE.x * frame, 0), HULK_SIZE)
