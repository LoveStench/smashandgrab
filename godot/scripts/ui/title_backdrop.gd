class_name TitleBackdrop
extends Control
## Behind the title: your ship hanging in front of the rift, hulks drifting out of
## it, and the game's name on a lit shop sign. All of it is modelled in
## tools/blender/frontend.py; the name is typed there, so a new one is one line.

const SHIP: Texture2D = preload("res://assets/art/ui/mothership.png")
const SIGN: Texture2D = preload("res://assets/art/ui/logo.png")
const HULKS: Texture2D = preload("res://assets/art/ui/hulks_small.png")
## One small picture of a hulk.
const HULK := Vector2(128, 64)
const SHIP_SIZE := Vector2(640, 288)
const SHIP_AT := Vector2(300, 104)
## Where on the ship you fly in: its lit side.
const SHIP_DOOR := Vector2(300, 144)
const SHIP_FPS := 8.0
const SHIP_SWAY := 3.0
const SIGN_SIZE := Vector2(512, 224)
const SIGN_AT := Vector2(10, -8)
const SIGN_FPS := 2.0
const RIFT_AT := Vector2(812, 220)
## The small hulks that drift: frame, where, how far and how fast.
const DRIFTERS: Array[Array] = [
	[5, Vector2(650, 60), 20.0, 0.08],
	[2, Vector2(820, 350), 16.0, 0.06],
]
## How much bigger everything is when you are at the ship's side.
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
	SpacePicture.draw_sky(self, Vector2(time * 12.0, 0.0))
	var view: Transform2D = view_at(push)
	draw_set_transform_matrix(view)
	SpacePicture.draw_rift(self, RIFT_AT, 1.0, time, view)
	for each: Array in DRIFTERS:
		var at: Vector2 = each[1] + Vector2(sin(time * float(each[3])) * float(each[2]), 0.0)
		draw_texture_rect_region(HULKS, Rect2(at.round(), HULK), hulk_region(each[0]))
	var sway := Vector2(0, roundf(sin(time * 0.6) * SHIP_SWAY))
	draw_texture_rect_region(
		SHIP,
		Rect2(SHIP_AT + sway, SHIP_SIZE),
		Rect2(Vector2(0, (int(time * SHIP_FPS) % 2) * SHIP_SIZE.y), SHIP_SIZE),
	)
	draw_texture_rect_region(
		SIGN,
		Rect2(SIGN_AT, SIGN_SIZE),
		Rect2(Vector2(0, (int(time * SIGN_FPS) % 2) * SIGN_SIZE.y), SIGN_SIZE),
	)


## The view after flying `share` of the way to the ship's side.
static func view_at(share: float) -> Transform2D:
	var zoom: float = 1.0 + share * share * (PUSH - 1.0)
	var door: Vector2 = SHIP_AT + SHIP_DOOR
	var to: Vector2 = door.lerp(SpacePicture.SCREEN * 0.5, share * share)
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, to - door * zoom)


static func hulk_region(frame: int) -> Rect2:
	return Rect2(Vector2(HULK.x * frame, 0), HULK)
